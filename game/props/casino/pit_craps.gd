class_name CasinoPitCraps
extends Prop
## The craps table. The player lays bets on the west end of the layout, picks up two dice and
## throws them down the table. The dice are real bodies and what they show is what counts.

enum State { BET, AIM, ROLLING, SHOWING }

const TOP := 0.722
const HALF := Vector2(1.6, 0.56) # Of the cloth inside the tub.
const WALL := 0.29
const LAYER := 1 << 9
const HAND := Vector3(-1.32, 1.02, 0.1)
const REST := Vector3(-1.46, TOP + CasinoPitDice.SIZE / 2.0, 0.47)
const OFF := Vector3(-1.42, TOP + 0.004, -0.4)
const FALL := 9.8
const CHIPS: Array[int] = [5, 25, 100]
const SWING := 1.1 # Seconds of holding from the weakest throw to the hardest.
const PATIENCE := 5 # Rolls with loaded dice before Lena wants them back.
const VIEWS: Dictionary[int, Array] = {
	State.BET: [Vector3(-0.62, 1.86, 0.74), Vector3(-0.62, TOP, -0.06)],
	State.AIM: [Vector3(-2.12, 1.66, 0.12), Vector3(0.7, TOP, 0.0)],
	State.ROLLING: [Vector3(0.35, 1.5, 0.5), Vector3(1.0, TOP, 0.0)],
}

var state := State.BET
var book := CasinoPitCrapsBook.new()
var chip := 0
var spot := "pass"
var last: Array[int] = [] # What the dice showed.
var kind := "red"
var rolls := 0

var dice: Array[RigidBody3D] = []

var _station: PropStation
var _lena: CasinoPitHouse
var _cells: Dictionary[String, Rect2] = {}
var _stacks: Dictionary[String, HotelChipStack] = {}
var _pile: HotelChipStack
var _frame: CasinoPitFrame
var _mark: MeshInstance3D
var _meter: Label3D
var _puck: Node3D
var _puck_words: Label3D
var _eye := Vector3.ZERO
var _focus := Vector3.ZERO
var _aim := 0.0 # From -1, left, to 1.
var _held := -1.0 # Seconds the arm has been back, or -1.
var _time := 0.0
var _still := 0.0
var _nudges := 0
var _fine := false
var _knock_at := 0
var _warm := 0 # Rolls with the loaded pair.


func _ready() -> void:
	remember()
	var cells: Dictionary = CasinoPitHouse.layout("craps").cells
	for id: String in cells:
		var r: Array = cells[id]
		_cells[id] = Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
	part(CasinoPitHouse.cloth("craps", HALF * 2.0), Vector3(0, TOP, 0))
	_frame = CasinoPitFrame.new()
	_frame.position.y = TOP
	_frame.hide()
	add_child(_frame)
	_mark = part(Shapes.tube(_circle(0.055), 0.004, Blocks.material("#ffe09a g1.8")), Vector3.ZERO)
	_mark.visibility_range_end = 0.0
	_mark.hide()
	_pile = HotelChipStack.new()
	_pile.position = Vector3(-1.2, TOP + WALL + 0.012, 0.655)
	add_child(_pile)
	_build_puck()
	_build_walls()
	_build_points()
	for i: int in 2:
		dice.append(_die())
	_put_dice_back(true)
	_lena = CasinoPitHouse.at(self, Vector3(0, 1.1, -0.7))
	_station = station("Play craps", "", Vector3(3.5, 0.34, 0.5), Vector3(-0.3, 0.98, 0.52), VIEWS[State.BET][0], VIEWS[State.BET][1])
	_station.wants_mouse = true
	_station.field_of_view = 52.0
	_eye = VIEWS[State.BET][0]
	_focus = VIEWS[State.BET][1]
	_meter = words("", 0.075, Vector3(0, 0.12, -0.8), Color("ffd27a"), "sign", _station.view)
	_meter.no_depth_test = true
	_meter.outline_size = 14
	_station.began.connect(_come_up)
	_station.finished.connect(_step_back)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	set_physics_process(false)
	FloorManager.when_complete(_join)


func _join() -> void:
	var house := Casino.of(self)
	if house != null:
		house.changed.connect(_show_pile)
		house.restored.connect(show_dice)
	show_dice()
	_show_bets()


func _exit_tree() -> void:
	_coarse()


func capture() -> Variant:
	return {"book": book.to_save(), "warm": _warm, "chip": chip}


func restore(saved: Variant) -> void:
	var from := saved as Dictionary
	book.from_save(from.get("book", {}))
	_warm = int(from.get("warm", 0))
	chip = clampi(int(from.get("chip", 0)), 0, CHIPS.size() - 1)
	_show_bets()


## Shows the pair in play, which the pit boss's drawer may have changed.
func show_dice() -> void:
	kind = String(CasinoPitHouse.book(self).get("dice", "red"))
	for i: int in 2:
		(dice[i].get_child(0) as MeshInstance3D).mesh = CasinoPitDice.mesh(kind)
		# Lead under the one and the two, so that they like to show six and five.
		dice[i].center_of_mass = CasinoPitDice.FACES[i] * CasinoPitDice.SIZE * 0.3 if kind == CasinoPitDice.LOADED else Vector3.ZERO


## Puts a pair from the drawer into play.
func use_dice(new_kind: String) -> void:
	CasinoPitHouse.book(self)["dice"] = new_kind
	_warm = 0
	show_dice()


# Betting

func amount_for(id: String) -> int:
	var amount := CHIPS[chip]
	return amount * 6 / 5 if id in ["place6", "place8"] else amount # They pay in sixes.


func free_chips() -> int:
	return Casino.chips(self) - book.staked()


## Puts a chip down. Says why not, if it can't.
func bet(id: String) -> bool:
	if state != State.BET:
		return false
	var amount := amount_for(id)
	if id == "odds" and book.line() > 0:
		amount = mini(amount, book.line() * 2 - book.bets.get("odds", 0)) if book.line() * 2 > book.bets.get("odds", 0) else amount
	var no := book.refusal(id, amount)
	if no.is_empty() and free_chips() < amount:
		no = "Not enough chips for that."
	if not no.is_empty():
		Captions.say(self, no, 3.0)
		return false
	book.add(id, amount)
	sound("hotel_chips", _middle(id), -10.0, randf_range(0.92, 1.08))
	_show_bets()
	_say_bets()
	return true


func take(id: String) -> void:
	if state != State.BET:
		return
	var had := id
	if not book.bets.has(id) and CasinoPitCrapsBook.number_of(id) > 0 and book.bets.has("dont_come%d" % CasinoPitCrapsBook.number_of(id)):
		had = "dont_come%d" % CasinoPitCrapsBook.number_of(id)
	if not book.bets.has(had):
		return
	if book.take(had) == 0:
		Captions.say(self, "That bet stays on the table until it is decided.", 3.0)
		return
	sound("hotel_chips", _middle(id), -14.0, 0.85)
	_show_bets()
	_say_bets()


func _come_up() -> void:
	if state == State.AIM:
		state = State.BET
	var held := Hands.carried(self)
	if held != null and String(held.id).begins_with("casino_pit_dice:") and state == State.BET:
		var before := kind
		use_dice(String(held.id).get_slice(":", 1))
		Hands.of(_station.player).discard()
		Captions.say(self, "The table now uses the %s. The %s pair goes back in the drawer." % [String(CasinoPitDice.KINDS[kind][0]).to_lower(), before], 4.0)
		_put_dice_back(true)
	_check_purse()
	_frame.show()
	set_process(true)
	_show_bets()
	_say_bets()


func _step_back() -> void:
	_frame.hide()
	_mark.hide()
	_meter.text = ""
	_held = -1.0
	if state == State.AIM:
		state = State.BET
		_put_dice_back(true)


## Chips on the table may have been spent elsewhere since.
func _check_purse() -> void:
	Casino.stake(self)
	if free_chips() < 0:
		book.bets.clear()
		_show_bets()


func _on_pressed(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	match state:
		State.BET:
			if event is InputEventMouse:
				var at := CasinoPitHouse.under(self, event as InputEventMouse, TOP)
				var over := _cell_at(Vector2(at.x, at.z))
				if not over.is_empty():
					_point_at(over)
				if click != null and click.pressed and not over.is_empty():
					if click.button_index == MOUSE_BUTTON_LEFT:
						bet(over)
					elif click.button_index == MOUSE_BUTTON_RIGHT:
						take(over)
				return
			for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.UP], [&"back", Vector2.DOWN]]:
				if event.is_action_pressed(way[0], true):
					_move(way[1])
			var picked := Captions.picked(event)
			if picked >= 0 and picked < CHIPS.size():
				chip = picked
				sound("hotel_chips", _pile.position, -18.0, 1.2)
				_say_bets()
			elif picked == CHIPS.size():
				take(spot)
			elif event.is_action_pressed(&"extra"):
				pick_up()
			elif event.is_action_pressed(&"fire"):
				bet(spot)
		State.AIM:
			if event is InputEventMouseMotion:
				_aim = clampf(_aim + (event as InputEventMouseMotion).screen_relative.x * 0.003 * Settings.mouse_sensitivity, -1.0, 1.0)
			elif event.is_action_pressed(&"extra") and _held < 0.0:
				put_down()
			elif (click != null and click.button_index == MOUSE_BUTTON_LEFT) or (click == null and event.is_action(&"fire") and not event.is_echo()):
				if event.is_pressed():
					_held = 0.0
					sound("casino_pit_dice_shake", HAND, -6.0)
				elif _held >= 0.0:
					throw(_power(), _aim)


func _move(way: Vector2) -> void:
	var from := _cells[spot].get_center()
	var best := ""
	var least := INF
	for id: String in _cells:
		var away := _cells[id].get_center() - from
		var along := away.dot(way)
		if along < 0.03:
			continue
		var cost := along + absf(away.dot(way.orthogonal())) * 2.2
		if cost < least:
			least = cost
			best = id
	if not best.is_empty():
		_point_at(best)


func _point_at(id: String) -> void:
	if id == spot and _frame.multimesh.instance_count > 0:
		return
	spot = id
	_frame.outline([_cells[id]] as Array[Rect2])
	_say_bets()


func _cell_at(at: Vector2) -> String:
	for id: String in _cells:
		if _cells[id].has_point(at):
			return id
	return "pass" if at.x > -1.5 and at.x < -1.36 and at.y > -0.26 and at.y < 0.32 else "" # Around the corner.


func _middle(id: String) -> Vector3:
	var number := CasinoPitCrapsBook.number_of(id)
	if id.begins_with("come") and number > 0 or id.begins_with("dont_come") and number > 0: # In the strips at the box's top and bottom.
		var box_ := _cells["place%d" % number]
		return Vector3(box_.get_center().x + (0.04 if id.begins_with("dont") else -0.03), TOP + 0.001, box_.position.y + 0.025)
	var middle := _cells[id].get_center()
	if id.begins_with("place"):
		middle.y = _cells[id].end.y - 0.025
	elif id in ["pass", "dont_pass", "field", "come", "odds"]:
		middle.x -= 0.24 # Beside the words.
	elif id.begins_with("hard") or id in ["aces", "ace_deuce", "boxcars", "yo"]:
		middle.y -= 0.018
	return Vector3(middle.x - 0.01, TOP + 0.001, middle.y)


func _show_bets() -> void:
	for id: String in _stacks:
		if not book.bets.has(id):
			_stacks[id].show_amount(0)
	for id: String in book.bets:
		if not _stacks.has(id):
			_stacks[id] = HotelChipStack.new()
			_stacks[id].position = _middle(id)
			add_child(_stacks[id])
		_stacks[id].show_amount(book.bets[id])
	_show_pile()
	_show_puck()


func _show_pile() -> void:
	_pile.show_amount(clampi(free_chips(), 0, 1500))


func _say_bets() -> void:
	if not _station.in_use() or state != State.BET:
		return
	_frame.outline([_cells[spot]] as Array[Rect2])
	var about: Array = CasinoPitCrapsBook.NAMES[spot]
	var on_it: int = book.bets.get(spot, 0)
	var off := ", off until there is a point" if book.point == 0 and (spot.begins_with("place") or spot.begins_with("hard")) else ""
	_station.say_hint("%s%s: %s.   Chips %d\n[Click] Bet %d     [Right click] Take back     [1] 5  [2] 25  [3] 100     [Q] Pick up the dice" % [
			about[0], " (%d)" % on_it if on_it > 0 else "", String(about[1]) + off, free_chips(), amount_for(spot)])


# Throwing

func pick_up() -> void:
	if state != State.BET:
		return
	state = State.AIM
	_held = -1.0
	_aim = 0.0
	_time = 0.0
	_frame.hide()
	if _station.in_use():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_station.say_hint("Mouse or [A] [D]  Aim     Hold [Space] or click  Swing, let go to throw     [Q]  Put them down")
	sound("casino_pit_dice_clack", REST, -8.0)
	if book.point == 0:
		_lena.call_out(["dice_out"] as Array[String], "Dice are out." if book.staked() > 0 else "Dice are out. You have no bet on the table.", 2.5)
	set_process(true)


func put_down() -> void:
	state = State.BET
	_put_dice_back(true)
	_to_betting()


## Throws both dice down the table. `power` runs from 0 to 1, and `side` from -1, left, to 1.
func throw(power: float, side: float) -> void:
	if state != State.AIM:
		return
	state = State.ROLLING
	_time = 0.0
	_still = 0.0
	_nudges = 0
	_held = -1.0
	_mark.hide()
	_meter.text = ""
	if not _fine:
		_fine = true
		BowlingPlay.fine()
	var to := _landing(power, side)
	var seconds := lerpf(0.42, 0.62, power)
	for i: int in 2:
		var die := dice[i]
		var from := HAND + Vector3(0, 0.012 * i, -0.022 + 0.044 * i)
		var miss := Vector3(randfn(0.0, 0.06), 0, randfn(0.0, 0.03))
		die.transform = Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), from)
		die.freeze = false
		die.linear_velocity = global_basis * ((to + miss - from) / seconds + Vector3.UP * FALL * seconds / 2.0)
		die.angular_velocity = Vector3(randf_range(-26, 26), randf_range(-26, 26), randf_range(-34, -8))
	if _station.in_use():
		_station.say_hint("")
	set_physics_process(true)
	set_process(true)


func _landing(power: float, side: float) -> Vector3:
	return Vector3(HAND.x + lerpf(1.0, 3.4, power), TOP, side * 0.4 * minf(0.5 + power, 1.0))


## Goes up while the player holds on, and back down if they hold too long.
func _power() -> float:
	return pingpong(maxf(_held, 0.0) / SWING, 1.0)


func _process(delta: float) -> void:
	_time += delta
	if state == State.AIM:
		_swing(delta)
	if state == State.AIM or state == State.BET:
		var view: Array = VIEWS[state]
		_glide(view[0], view[1], delta, 6.0)
	elif state == State.ROLLING:
		var middle := (dice[0].position + dice[1].position) / 2.0
		middle = middle.clamp(Vector3(-1.4, TOP, -0.5), Vector3(1.5, TOP + 0.2, 0.5))
		_glide(Vector3(middle.x - 0.72, TOP + 0.92, middle.z * 0.6 + 0.22), middle, delta, 4.5)
	else:
		var middle := (dice[0].position + dice[1].position) / 2.0
		var apart := clampf(dice[0].position.distance_to(dice[1].position), 0.0, 0.8)
		_glide(Vector3(middle.x - 0.08, TOP + 0.3 + apart * 0.6, middle.z + 0.14 + apart * 0.2), middle, delta, 5.0)
	if not _station.in_use() and state == State.BET:
		set_process(false)


func _glide(eye: Vector3, focus: Vector3, delta: float, fast: float) -> void:
	var part_ := 1.0 - exp(-fast * delta)
	_eye = _eye.lerp(eye, part_)
	_focus = _focus.lerp(focus, part_)
	if _station.in_use():
		_station.aim(global_transform * Transform3D(Basis.looking_at(_focus - _eye), _eye))


func _swing(delta: float) -> void:
	_aim = clampf(_aim + _station.stick().x * delta * 1.2, -1.0, 1.0)
	var back := 0.0
	if _held >= 0.0:
		_held += delta
		back = _power()
	var shake := Vector3(sin(_time * 41.0), sin(_time * 53.0 + 1.0), sin(_time * 37.0)) * (0.006 if _held >= 0.0 else 0.0012)
	for i: int in 2:
		dice[i].position = dice[i].position.lerp(HAND + Vector3(-0.1 * back, 0.05 * back, _aim * 0.12 - 0.02 + 0.04 * i) + shake * (1.0 - 2.0 * i), 1.0 - exp(-14.0 * delta))
		if _held >= 0.0:
			dice[i].rotate(Vector3(0.6, 0.64, 0.48 - i).normalized(), delta * 17.0)
	var to := _landing(back if _held >= 0.0 else 0.75, _aim)
	_mark.position = Vector3(minf(to.x, HALF.x - 0.07), TOP + 0.004, to.z)
	_mark.visible = _station.in_use()
	var lit := roundi(back * 10.0)
	_meter.text = "•".repeat(lit) + "·".repeat(10 - lit) if _held >= 0.0 else ""


func _physics_process(delta: float) -> void:
	_still += delta
	for die: RigidBody3D in dice:
		if die.linear_velocity.length() > 0.03 or die.angular_velocity.length() > 0.4:
			_still = 0.0
		if absf(die.position.x) > HALF.x + 0.16 or absf(die.position.z) > HALF.y + 0.16 or die.position.y < TOP - 0.1:
			_no_roll()
			return
	if _still < 0.18 and _time < 7.0:
		return
	for die: RigidBody3D in dice:
		if die.position.y > TOP + 0.15: # On the rail.
			_no_roll()
			return
		if CasinoPitDice.flat(die.basis) < 0.97 and _nudges < 4: # Leaning on something.
			_nudges += 1
			_still = 0.0
			die.linear_velocity = global_basis * Vector3(randf_range(-0.4, 0.1), 0.5, randf_range(-0.3, 0.3))
			die.angular_velocity = Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
			return
	var shown: Array[int] = [CasinoPitDice.read(dice[0].basis), CasinoPitDice.read(dice[1].basis)]
	_stop_dice()
	for i: int in 2: # Flat on the cloth, to the millimetre.
		var flat := create_tween().set_parallel()
		var height := TOP + CasinoPitDice.SIZE / 2.0
		flat.tween_property(dice[i], "position:y", height if dice[i].position.y < height + 0.013 else dice[i].position.y, 0.08)
		flat.tween_property(dice[i], "quaternion", CasinoPitDice.showing(shown[i], dice[i].basis).get_rotation_quaternion(), 0.08)
	settle(shown[0], shown[1])


func _no_roll() -> void:
	_stop_dice()
	state = State.SHOWING
	for die: RigidBody3D in dice:
		die.hide()
	_lena.call_out(["floor"] as Array[String], "Dice on the floor. No roll.", 3.0)
	await get_tree().create_timer(1.2, false).timeout
	_put_dice_back(false)
	_to_betting()


func _stop_dice() -> void:
	set_physics_process(false)
	for die: RigidBody3D in dice:
		die.freeze = true
	_coarse()


## Counts a roll: pays, moves the puck and lets Lena call it.
func settle(a: int, b: int) -> void:
	state = State.SHOWING
	last = [a, b]
	rolls += 1
	CasinoPitHouse.count(self, "rolls")
	var had_bets := book.staked() > 0
	var result := book.roll(a, b)
	var change: int = result.change
	Casino.pay(self, change)
	var said := _call_of(result, a, b)
	var text := " ".join(said.map(func(line: String) -> String: return Voice.text_of("casino_pit/" + line)))
	if result.what == "point":
		text = text.replace("That's your point.", "The point is %d." % book.point)
	if change != 0:
		text += "   %+d" % change
	elif had_bets and result.won.is_empty() and result.lost.is_empty() and result.what == "":
		text += "   Your bets ride."
	_lena.call_out(said, text, 4.5)
	if change > 0:
		sound("hotel_chips", _pile.position, -4.0)
		if result.made:
			sound("casino_pit_bell", Vector3(0, 1.2, -0.6), -6.0)
	if result.made:
		CasinoPitHouse.count(self, "passes")
		Casino.win(self, "craps", change)
	fact("casino_pit_craps")
	await get_tree().create_timer(CasinoPitHouse.paced(self, 1.7), false).timeout
	_show_bets()
	if kind == CasinoPitDice.LOADED:
		_warm += 1
		if _warm >= PATIENCE:
			await get_tree().create_timer(1.2, false).timeout
			_lena.insist("loaded")
			use_dice("red")
	_put_dice_back(false)
	_to_betting()


## The lines for a roll, as a stickman calls it.
func _call_of(result: Dictionary, _a: int, _b: int) -> Array[String]:
	const CALLS: Array[String] = ["", "", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
	var sum: int = result.sum
	var call_ := CALLS[sum]
	if result.hard and sum in [4, 6, 8, 10]:
		call_ = "hard%d" % sum
	match result.what:
		"seven_out":
			return ["seven_out"]
		"made":
			return [call_, "made"]
		"point":
			return [call_, "mark"]
	return [call_]


func _to_betting() -> void:
	state = State.BET
	if _station.in_use():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_check_purse()
		_frame.show()
		_say_bets()


## The dice slide home by themselves.
func _put_dice_back(now: bool) -> void:
	for i: int in 2:
		var die := dice[i]
		die.freeze = true
		die.show()
		var home := Transform3D(CasinoPitDice.showing(3 + i) * Basis(CasinoPitDice.showing(3 + i).inverse() * Vector3.UP, 0.4 * i), REST + Vector3(0.04 * i, 0, 0.01 * i))
		if now or not die.is_inside_tree():
			die.transform = home
		else:
			var slide := create_tween()
			slide.tween_property(die, "position", home.origin, 0.7).set_trans(Tween.TRANS_SINE)
	if not now:
		sound("casino_pit_dice_back", Vector3(0, TOP, 0.2), -10.0)


func _coarse() -> void:
	if _fine:
		_fine = false
		BowlingPlay.coarse()


func _hit(body: Node, die: RigidBody3D) -> void:
	var speed := die.linear_velocity.length()
	if body.name == &"Ends": # The rubber points send them anywhere.
		die.angular_velocity += Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14))
		die.linear_velocity += global_basis * Vector3(0, randf_range(-0.1, 0.35), randf_range(-0.45, 0.45))
	if speed < 0.25 or Engine.get_physics_frames() < _knock_at:
		return
	_knock_at = Engine.get_physics_frames() + 8
	var loud := clampf(-20.0 + speed * 5.0, -20.0, -2.0)
	if body is RigidBody3D:
		sound("casino_pit_dice_clack", die.position, loud, randf_range(0.9, 1.1))
	elif body.name == &"Ends":
		sound("casino_pit_dice_wall", die.position, loud, randf_range(0.9, 1.1))
	else:
		sound("casino_pit_dice_felt_%d" % (randi() % 3), die.position, loud, randf_range(0.9, 1.15))


# Building

func _show_puck() -> void:
	var now := book.point
	var to := OFF
	if now > 0:
		to = Vector3(_cells["place%d" % now].get_center().x, TOP + 0.004, _cells["place%d" % now].position.y + 0.025)
	if _puck.position.distance_to(to) > 0.01:
		sound("casino_pit_puck", to, -8.0)
	_puck.position = to
	_puck_words.text = "ON" if now > 0 else "OFF"
	_puck_words.modulate = Color("1a171b") if now > 0 else Color("f7efdc")
	(_puck.get_child(0) as MeshInstance3D).visible = now > 0
	(_puck.get_child(1) as MeshInstance3D).visible = now == 0


func _build_puck() -> void:
	_puck = pivot(OFF)
	for paint: String in ["#f7efdc r0.3", "#1a171b r0.3"]:
		cylinder(0.026, 0.008, Vector3.ZERO, paint, _puck)
	_puck_words = words("OFF", 0.022, Vector3(0, 0.0045, 0), Color.WHITE, "sign", _puck)
	_puck_words.rotation.x = -PI / 2.0


func _build_walls() -> void:
	var cloth := _solid("Cloth", 0.7, 0.28)
	Blocks.add_shape(cloth, "Felt", Vector3(HALF.x * 2.0 + 0.4, 0.2, HALF.y * 2.0 + 0.4), Vector3(0, TOP - 0.1, 0))
	var sides := _solid("Sides", 0.4, 0.45)
	var ends := _solid("Ends", 0.5, 0.42)
	for way: float in [-1.0, 1.0]:
		Blocks.add_shape(sides, "Side%d" % way, Vector3(HALF.x * 2.0 + 0.3, WALL, 0.15), Vector3(0, TOP + WALL / 2.0, way * (HALF.y + 0.075)))
		Blocks.add_shape(ends, "End%d" % way, Vector3(0.15, WALL, HALF.y * 2.0), Vector3(way * (HALF.x + 0.075), TOP + WALL / 2.0, 0))


## The rubber points on the end walls.
func _build_points() -> void:
	const GAP := 0.04
	var point := Shapes.lathe(PackedVector2Array([Vector2(0.027, 0), Vector2(0.0001, 0.02)]), Blocks.material("#1c6a48 r0.8"), 4)
	var rows := MultiMeshInstance3D.new()
	rows.multimesh = MultiMesh.new()
	rows.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	rows.multimesh.mesh = point
	rows.multimesh.instance_count = 2 * 27 * 6
	rows.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	rows.visibility_range_end = 9.0
	for i: int in rows.multimesh.instance_count:
		var way := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(way * HALF.x, TOP + 0.03 + (i / 2) % 6 * GAP, (i / 12 - 13) * GAP)
		rows.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, way * PI / 2.0) * Basis(Vector3.UP, PI / 4.0), at))
	add_child(rows)


func _solid(id: String, friction: float, bounce: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.physics_material_override = BowlingPlay.surface(friction, bounce)
	add_child(body)
	return body


func _die() -> RigidBody3D:
	var die := RigidBody3D.new()
	die.mass = 0.05
	die.collision_layer = LAYER
	die.collision_mask = LAYER
	die.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	die.freeze = true
	die.continuous_cd = true
	die.angular_damp = 0.6
	die.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	die.physics_material_override = BowlingPlay.surface(0.55, 0.3)
	var mesh := part(CasinoPitDice.mesh("red"), Vector3.ZERO, die)
	mesh.visibility_range_end = 9.0
	var cube := BoxShape3D.new()
	cube.size = Vector3.ONE * CasinoPitDice.SIZE
	cube.margin = 0.001
	var shape := CollisionShape3D.new()
	shape.shape = cube
	die.add_child(shape)
	die.contact_monitor = true
	die.max_contacts_reported = 3
	die.body_entered.connect(_hit.bind(die))
	add_child(die)
	return die


func _circle(radius: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i: int in 25:
		points.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * radius)
	return points
