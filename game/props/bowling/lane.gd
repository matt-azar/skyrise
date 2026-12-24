class_name BowlingLane
extends Prop
## A regulation lane: somewhere to bowl, ten real pins, the machine that sets
## them and the score. Its origin is on the ground at the foul line.

const GROUP := &"bowling_lanes"
const COSMIC := &"bowling_cosmic"
const KINDS: Array[String] = ["open", "bumpers", "ivy", "practice", "closed"]

## Seconds to hold the swing: the best moment to let go, how close counts as
## perfect, when the top of the swing is reached, and when the ball goes anyway.
const SWEET := 0.95
const SWEET_WIDE := 0.07
const SWING_TOP := 1.0
const SWING_END := 1.35
const SLOW := 4.6
const FAST := 8.0
const WORST := 0.03 # Radians off line for a badly timed ball.
const SPINS := 3
const SPIN_ORDER: Array[int] = [0, -1, -2, -3, 1, 2, 3]
const SPIN := 0.62 # Meters a second of sideways skid for each step of spin.
const FURTHEST := 0.42 # How far to the side the bowler can stand.
const MOST_AIM := 0.07
const EYE := Vector3(0, 1.62, 2.25)
const FIELD := 46.0
const YOU := "You"
const HOUSE := "House"
const WHITE := Color("f4ead2")

enum By { PLAYER, HOUSE, LOOSE }

@export var number := 1
@export_enum("open", "bumpers", "ivy", "practice", "closed") var kind := "open"

static var _quiet_until := 0 # One buzz is enough for all the lanes.

var pins: BowlingPins
var setter: BowlingPinsetter
var thrown: BowlingRoller
var post: PropStation

## The game on the sheet: [{"name": String, "rolls": Array[int]}].
var players: Array[Dictionary] = []
var turn := 0
var best := 0
## What Ivy's game came to, once somebody has finished it.
var ivy_total := 0
var leaf := 0
var converted: Array[int] = []
var bumpers_up := true
var is_cosmic := false

var _bed: BowlingBed
var _sheet: BowlingTelescore
var _overlay: BowlingOverlay
var _up: Array[int] = [] # Pins standing for the next ball.
var _note := ""
var _by := By.PLAYER
var _pounds := 12
var _ends := 0.0
var _rolling := 0.0
var _still := 0.0
var _house_coming := false
var _choosing := false
var _offering := false

var _stand := 0.06
var _aim := 0.0
var _spin := 0
var _swing := 0.0
var _swinging := false
var _throw := -1.0
var _clicked := false

var _in_hand: Node3D
var _line: Node3D
var _view_mode := ""
var _view_from := Transform3D.IDENTITY
var _view_blend := 1.0
var _glance := 0.0
var _last_view := Transform3D.IDENTITY

var _rumble: AudioStreamPlayer3D
var _knock_at := 0
var _foul_lens: MeshInstance3D
var _foul_tween: Tween
var _rails: Node3D
var _rail_body: StaticBody3D
var _lever: Node3D
var _neon: Node3D
var _mural: StandardMaterial3D
var _deck_light: OmniLight3D


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(COSMIC)
	remember()
	_bed = BowlingBed.new()
	add_child(_bed)
	pins = BowlingPins.new()
	add_child(pins)
	pins.knocked.connect(_on_knock)
	setter = BowlingPinsetter.new(pins, kind == "closed")
	add_child(setter)
	setter.build(self)
	setter.finished.connect(_after_cycle)
	_paint_mural()
	_build_neon()
	set_process(false)
	set_physics_process(false)
	match kind:
		"closed":
			_close()
			return
		"ivy":
			players = [{"name": "Ivy", "rolls": BowlingScore.whole([10, 10, 10, 10, 10, 10, 10, 10, 10])}]
		"bumpers":
			_build_bumpers()
	_up = BowlingScore.whole(BowlingSheet.LEAVES[leaf][1]) if kind == "practice" else BowlingPins.everyone()
	pins.rack(_up)
	_build_station()
	_build_foul_line()
	_rumble = loop("loop_bowling_roll", Vector3.ZERO, 0.0, 40.0)
	_rumble.unit_size = 4.0
	_deck_light = lamp(Vector3(0, 0.6, -18.05), Color("ffe6c4"), 0.9, 2.0)
	_deck_light.light_specular = 0.0
	handle("Run the machine", Vector3(0.3, 0.45, 0.16), Vector3(0.68, 1.56, -20.87), func(_player: Player) -> void:
		if is_free():
			sound("click", Vector3(0.68, 1.5, -20.9), -4.0)
			setter.cycle(_up, false))


func _exit_tree() -> void:
	if thrown != null: # The floor is going away in the middle of a ball.
		thrown = null
		BowlingPlay.coarse()


func meet_sheet(sheet: BowlingTelescore) -> void:
	_sheet = sheet
	if kind == "closed":
		sheet.switch_off()
	else:
		_show_sheet(false)


## True when nothing is rolling, being swept or about to.
func is_free() -> bool:
	return kind != "closed" and thrown == null and not setter.busy and not _house_coming


func capture() -> Variant:
	return {"players": players, "turn": turn, "up": _up, "best": best, "ivy": ivy_total, "note": _note, "leaf": leaf,
			"converted": converted, "bumpers": bumpers_up, "cosmic": is_cosmic, "pounds": _pounds}


func restore(state: Variant) -> void:
	var saved: Dictionary = state
	set_cosmic(bool(saved.get("cosmic", false)))
	if kind == "closed":
		return
	players.clear()
	for one: Dictionary in saved.get("players", []):
		players.append({"name": String(one.name), "rolls": BowlingScore.whole(one.rolls)})
	turn = int(saved.get("turn", 0))
	best = int(saved.get("best", 0))
	ivy_total = int(saved.get("ivy", 0))
	_note = String(saved.get("note", ""))
	leaf = int(saved.get("leaf", 0))
	converted = BowlingScore.whole(saved.get("converted", []))
	_pounds = int(saved.get("pounds", 12))
	_up = BowlingScore.whole(saved.get("up", BowlingPins.everyone()))
	pins.rack(_up)
	if kind == "bumpers":
		_set_bumpers(bool(saved.get("bumpers", true)), true)
	_show_sheet(false)


# Playing

func _build_station() -> void:
	post = station("Practice spares" if kind == "practice" else "Bowl", "", Vector3(1.3, 1.9, 0.5), Vector3(0, 0.95, -0.45), EYE, Vector3(0, 0.3, -18))
	post.field_of_view = FIELD
	post.began.connect(_begin)
	post.finished.connect(_leave)
	post.pressed.connect(_on_pressed)
	_in_hand = pivot(Vector3.ZERO)
	_in_hand.hide()
	_line = pivot(Vector3.ZERO)
	_line.hide()
	for i: int in 9:
		var mark := cylinder(0.02 - i * 0.0008, 0.002, Vector3(0, BowlingPlay.TOP + 0.002, -0.7 - i * 0.5), "#fff6dc r0.5 g2", _line)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _begin() -> void:
	var held := BowlingBall.weight(Hands.of(post.player).item)
	if held > 0:
		_pounds = held
	_overlay = BowlingOverlay.new()
	add_child(_overlay)
	_overlay.show_gauge(false)
	_dress_hand()
	_view_mode = ""
	_view_blend = 1.0
	_swing = 0.0
	_throw = -1.0
	_clicked = false
	if kind == "practice":
		_offer(BowlingSheet.LEAVES.map(func(one: Array) -> String: return one[0]))
	elif players.is_empty() or _is_over():
		if kind == "open":
			_choosing = true
			_offer(["Bowl alone", "Bowl against the house"])
		else:
			_new_game([YOU])
	elif kind == "open" and is_free():
		_choosing = true
		_offer(["Keep going", "New game", "New game against the house"])
	if kind == "ivy" and ivy_total == 0:
		_glance = 2.4
	elif not _choosing and _is_house_turn() and is_free():
		_house_turn()
	_say_hint()
	set_process(true)


func _leave() -> void:
	_hush()
	_choosing = false
	_swinging = false
	_overlay.queue_free()
	_overlay = null
	_in_hand.hide()
	_line.hide()
	_glance = 0.0


func _offer(answers: Array) -> void:
	_offering = true
	Captions.offer(self, answers)


func _hush() -> void:
	if _offering:
		_offering = false
		Captions.offer(self, [])


func _say_hint() -> void:
	if post.in_use():
		var last := "[1]-[8]  Pins" if kind == "practice" else "[Esc]  Stop"
		post.say_hint("[A] [D]  Step      Mouse  Aim      [Q]  Spin      [W] [S]  Weight      Hold [Space]  Swing      " + last)


func _new_game(names: Array[String]) -> void:
	players.clear()
	for one: String in names:
		players.append({"name": one, "rolls": BowlingScore.whole([])})
	turn = 0
	_note = ""
	_show_sheet(true)
	if is_free() and _up.size() < 10:
		_up = BowlingPins.everyone()
		setter.cycle(_up, false)


func _choose(answer: int) -> void:
	var fresh := players.is_empty() or _is_over()
	var picked := answer if fresh else answer - 1
	if answer > (1 if fresh else 2):
		return
	_choosing = false
	_hush()
	if picked == 0:
		_new_game([YOU])
	elif picked == 1:
		_new_game([YOU, HOUSE])
	elif _is_house_turn():
		_house_turn()


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0:
		if _choosing:
			_choose(picked)
		elif kind == "practice" and picked < BowlingSheet.LEAVES.size() and is_free() and not _swinging:
			_set_leaf(picked)
		return
	if event is InputEventMouseMotion:
		if _throw < 0.0:
			_aim = clampf(_aim + (event as InputEventMouseMotion).screen_relative.x * 0.00022 * Settings.mouse_sensitivity, -MOST_AIM, MOST_AIM)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				_clicked = button.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_spin = clampi(_spin + (1 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), -SPINS, SPINS)
	elif event.is_action_pressed(&"extra"):
		_spin = SPIN_ORDER[(SPIN_ORDER.find(_spin) + 1) % SPIN_ORDER.size()]
	elif not _swinging and not event.is_echo():
		var step := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
		if step != 0:
			_change_ball(step)


## Swaps for a heavier or lighter ball.
func _change_ball(step: int) -> void:
	var weights: Array = BowlingBall.LOOKS.keys()
	var now := weights.find(_pounds)
	var next := clampi(now + step, 0, weights.size() - 1)
	if next == now:
		return
	var hands := Hands.of(post.player)
	if BowlingBall.weight(hands.item) > 0:
		_send_back(BowlingBall.weight(hands.item), 0.2)
		hands.discard()
	_pounds = weights[next]
	_dress_hand()
	sound("bowling_clack", Vector3(0, 0.7, 0.6), -14.0, 1.1)


func _dress_hand() -> void:
	for child: Node in _in_hand.get_children():
		child.queue_free()
	var skin := BowlingBall.look(_pounds)
	skin.rotation.x = 0.9
	_in_hand.add_child(skin)


func _set_leaf(which: int) -> void:
	_hush()
	leaf = which
	_up = BowlingScore.whole(BowlingSheet.LEAVES[leaf][1])
	setter.cycle(_up, false)
	_show_sheet(true)


func _process(delta: float) -> void:
	if thrown != null:
		_follow_sound()
	if not post.in_use():
		if thrown == null:
			set_process(false)
		return
	_glance = maxf(_glance - delta, 0.0)
	var mine := is_free() or (setter.busy and not _house_coming)
	var aiming := thrown == null and mine and not _choosing and not (kind == "open" and _is_house_turn())
	var may_throw := aiming and is_free() and _glance <= 0.0
	_in_hand.visible = aiming and _glance <= 0.0
	_line.visible = _in_hand.visible and _throw < 0.0
	_overlay.show_gauge(aiming and _glance <= 0.0)
	if aiming:
		if not _swinging and _throw < 0.0:
			_stand = clampf(_stand + post.stick().x * 0.55 * delta, -FURTHEST, FURTHEST)
			_aim = clampf(_aim + Input.get_axis(&"look_left", &"look_right") * 0.04 * delta, -MOST_AIM, MOST_AIM)
		_update_swing(delta, may_throw)
	_overlay.set_state(_swing, _swinging, _spin, _pounds)
	_move_camera(delta)


func _update_swing(delta: float, may_throw: bool) -> void:
	var held := post.is_held() or (_clicked and post._armed)
	if _throw >= 0.0: # The arm comes forward.
		_throw += delta / 0.24
		if _throw >= 1.0:
			_throw = -1.0
			_let_go()
			return
	elif _swinging:
		_swing += delta
		if not held or _swing >= SWING_END:
			_swinging = false
			_throw = 0.0
			sound("bowling_whoosh", Vector3(_stand, 0.8, 0.8), -12.0)
	elif held and may_throw:
		_swinging = true
		_swing = 0.0
		if kind == "practice":
			_hush()
	var back := smoothstep(0.0, SWING_TOP, _swing) if _swinging or _throw >= 0.0 else 0.0
	if _throw >= 0.0:
		back *= 1.0 - _throw
	var angle := back * 1.35 - 0.12 - (0.25 * _throw if _throw > 0.0 else 0.0)
	_in_hand.position = Vector3(_stand, 1.44 - 0.64 * cos(angle), 0.42 + 0.64 * sin(angle))
	_line.position.x = _stand
	_line.rotation.y = -_aim


## How the time held becomes speed and a slip to one side.
static func throw_from(swing: float) -> Vector2:
	var late := swing - SWEET
	var off := signf(late) * clampf((absf(late) - SWEET_WIDE) / 0.45, 0.0, 1.0)
	var speed := lerpf(SLOW, FAST, smoothstep(0.0, 1.0, swing / SWEET))
	if late > SWEET_WIDE:
		speed -= off * 1.5
	return Vector2(speed, -off * WORST) # Early slides right, late pulls left.


func _let_go() -> void:
	var throw := throw_from(_swing)
	_swing = 0.0
	_clicked = false
	var hands := Hands.of(post.player)
	if BowlingBall.weight(hands.item) > 0:
		hands.discard()
	else:
		var home := _return()
		if home != null:
			home.take_out(_pounds)
	var heavy := 1.05 - 0.0125 * (_pounds - 8)
	bowl(_stand, throw.x * heavy, _aim + throw.y + randfn(0.0, 0.0008), -_spin * SPIN, _pounds, By.PLAYER)


## Sends a ball down the lane. `x` is where it starts and `spin` is as in
## BowlingRoller.
func bowl(x: float, speed: float, angle: float, spin: float, pounds: int, by: By, from_z := -0.2) -> void:
	_by = by
	_ends = 0.0
	_rolling = 0.0
	_still = 0.0
	thrown = BowlingRoller.new(pounds, self)
	thrown.add_child(BowlingBall.look(pounds))
	add_child(thrown)
	BowlingPlay.fine()
	thrown.roll(Vector3(x, BowlingPlay.TOP + BowlingPlay.BALL + 0.03, from_z), speed, angle, spin)
	thrown.hit_pins.connect(_on_hit)
	thrown.fell_in_gutter.connect(func() -> void: sound("bowling_gutter", thrown.place(), -3.0))
	sound("bowling_ball_down", Vector3(x, 0.1, from_z), -4.0 + speed * 0.4)
	_rumble.play()
	set_process(true)
	set_physics_process(true)
	fact("bowling")


## A ball somebody rolled in by hand from the floor.
func catch_loose(held: BowlingBall, body: RigidBody3D) -> bool:
	if not is_free():
		return false
	var at := to_local(body.global_position)
	var way := global_basis.inverse() * body.linear_velocity
	if absf(at.x) > BowlingPlay.HALF - 0.08 or at.z > -0.05 or at.z < -2.0 or way.z > -0.8:
		return false
	bowl(at.x, Vector2(way.x, way.z).length(), atan2(way.x, -way.z), 0.0, held.pounds, By.LOOSE, at.z)
	body.queue_free()
	return true


func _physics_process(delta: float) -> void:
	if thrown == null:
		set_physics_process(false)
		return
	_rolling += delta
	var at := thrown.place()
	if at.z < BowlingPlay.HEAD_PIN + 2.0:
		pins.wake()
	var gone := at.z < BowlingPlay.DECK_END - 0.1
	if not gone:
		_still = _still + delta if thrown.linear_velocity.length() < 0.12 else 0.0
	if gone or _still > 1.2 or _rolling > 16.0 or at.y < -2.0:
		_ends += delta
		var quiet := _ends > 1.3 and pins.is_still()
		if quiet or _ends > 4.5 or _still > 1.2:
			_finish_ball()


func _finish_ball() -> void:
	var pounds := thrown.pounds
	thrown.queue_free()
	thrown = null
	BowlingPlay.coarse()
	_rumble.stop()
	set_physics_process(false)
	var after := pins.standing()
	pins.settle()
	setter.lift(pounds)
	_send_back(pounds, 4.0)
	if _by == By.LOOSE:
		setter.cycle(_up, false)
	elif kind == "practice":
		_practiced(after)
	else:
		_count(after)


func _practiced(after: Array[int]) -> void:
	if after.is_empty():
		if leaf not in converted:
			converted.append(leaf)
		_cheer("Picked up!")
		sound("right", Vector3(0, 2.4, 0), -12.0)
		_glance = 1.8 if _sheet != null else 0.0
		if converted.size() == BowlingSheet.LEAVES.size():
			fact("bowling_all_leaves")
	_show_sheet(true)
	setter.cycle(_up, false)


func _count(after: Array[int]) -> void:
	var rolls: Array[int] = players[turn].rolls
	var frame := BowlingScore.frame_now(rolls)
	var first := BowlingScore.full_rack(rolls)
	var down := _up.size() - after.size()
	rolls.append(down)
	if after.is_empty():
		_cheer(_strike_word(rolls) if first else "Spare!")
	elif first and is_split(after):
		_cheer("Split")
	var same := true
	if BowlingScore.frame_now(rolls) != frame or BowlingScore.full_rack(rolls):
		same = false
		after = BowlingPins.everyone()
	if BowlingScore.frame_now(rolls) != frame:
		turn = (turn + 1) % players.size()
	_up = after
	_show_sheet(true)
	_glance = 1.9 if _sheet != null else 0.0
	if _is_over():
		_game_over()
	setter.cycle(_up, same)


func _strike_word(rolls: Array[int]) -> String:
	var run := 0
	while run < rolls.size() and rolls[rolls.size() - 1 - run] == 10:
		run += 1
	return "Turkey!" if run == 3 else "Strike!"


func _game_over() -> void:
	var mine := BowlingScore.total(players[0].rolls)
	if players[0].name == "Ivy":
		ivy_total = mine
		_note = eleventh(mine)
		_glance = 7.0 if _sheet != null else 0.0
		# Whoever writes it takes a moment first.
		var pause := create_tween()
		pause.tween_interval(2.6)
		pause.tween_callback(_show_sheet.bind(true))
		fact("bowling_ivy_finished")
		return
	best = maxi(best, mine)
	if players.size() > 1:
		var theirs := BowlingScore.total(players[1].rolls)
		_cheer("You win!" if mine > theirs else "The house wins" if theirs > mine else "A tie")
	_show_sheet(true)
	_glance = 4.0 if _sheet != null else 0.0


## What gets written in the box after the tenth.
static func eleventh(total: int) -> String:
	if total >= 300:
		return "perfect.\ngoing up."
	if total >= 279:
		return "so close.\nthank you."
	if total >= 250:
		return "good game.\nthank you."
	return "that's ok.\nstay a while."


func _after_cycle() -> void:
	if players.is_empty() or not _is_over():
		if _is_house_turn() and not _choosing:
			_house_turn()
	elif post.in_use() and not _choosing:
		if kind == "open":
			_choosing = true
			_offer(["Bowl alone", "Bowl against the house"])
		else: # Leave the finished sheet up for a while.
			var pause := create_tween()
			pause.tween_interval(5.0)
			pause.tween_callback(func() -> void:
				if post.in_use() and _is_over() and is_free():
					_new_game([YOU]))


func _is_over() -> bool:
	for one: Dictionary in players:
		if not BowlingScore.is_over(one.rolls):
			return false
	return not players.is_empty()


func _is_house_turn() -> bool:
	return not players.is_empty() and not _is_over() and players[turn].name == HOUSE


## True if pins are left with a gap between them and the head pin is down.
static func is_split(left: Array[int]) -> bool:
	if left.size() < 2 or 1 in left:
		return false
	var reached: Array[int] = [left[0]]
	for pin: int in reached:
		for other: int in left:
			if other not in reached and BowlingPlay.spot(pin).distance_to(BowlingPlay.spot(other)) < BowlingPlay.SPACING * 1.1:
				reached.append(other)
	return reached.size() < left.size()


func _show_sheet(slowly: bool) -> void:
	if _sheet == null:
		return
	if kind == "practice":
		_sheet.show_state({"mode": "practice", "done": converted, "now": leaf}, slowly)
		return
	var records := PackedStringArray()
	if ivy_total > 0:
		records.append("Ivy  %d" % ivy_total)
	if best > 0:
		records.append("best  %d" % best)
	_sheet.show_state({"mode": "game", "players": players, "eleven": kind == "ivy", "note": _note if ivy_total > 0 and _is_over() else "",
			"best": "     ".join(records)}, slowly)


func _cheer(text: String) -> void:
	if _overlay != null:
		_overlay.cheer(text)


# The house

## Somebody walks up and bowls. There is nobody there.
func _house_turn() -> void:
	_house_coming = true
	var walk := create_tween()
	walk.tween_interval(0.7)
	for i: int in 9:
		walk.tween_callback(func() -> void:
			sound("step_hard_%d" % randi_range(0, 7), Vector3(0.1 * (i % 2), 0, 4.0 - i * 0.42), -5.0 + i * 0.4))
		walk.tween_interval(0.52 - i * 0.025)
	walk.tween_callback(func() -> void:
		_house_coming = false
		var throw := house_aim(_up)
		bowl(throw.x, throw.y, throw.z, 0.0, 14, By.HOUSE, 2.9))


## Where the house stands, how fast it throws, and its angle.
static func house_aim(up: Array[int]) -> Vector3:
	var target := 0.055 if 1 in up else 0.0
	if 1 not in up:
		var front := up[0]
		target = BowlingPlay.spot(front).x
		if up.size() > 1 and absf(BowlingPlay.spot(up[1]).x - target) < 0.2:
			target = (target + BowlingPlay.spot(up[1]).x) / 2.0
	target += randfn(0.0, 0.19)
	var start := clampf(-target * 0.5 + randfn(0.0, 0.02), -0.3, 0.3)
	return Vector3(start, randf_range(6.8, 7.6), atan((target - start) / (2.9 - BowlingPlay.HEAD_PIN)))


# Camera

func _move_camera(delta: float) -> void:
	var mode := "aim"
	if thrown != null:
		mode = "ball"
	elif _glance > 0.0 and _sheet != null:
		mode = "sheet"
	if mode != _view_mode:
		_view_from = _last_view
		_view_blend = 0.0 if not _view_mode.is_empty() else 1.0
		_view_mode = mode
	var eye := EYE + Vector3(_stand, 0, 0)
	var focus := Vector3(_stand + _aim * 20.0, 0.1, -17.5)
	if mode == "ball":
		var z := thrown.place().z
		eye = Vector3(_stand * 0.4, lerpf(EYE.y, 0.9, smoothstep(-2.0, -14.0, z)), clampf(z + 3.2, -15.1, EYE.z))
		focus = Vector3(0, 0.22, -18.6)
	elif mode == "sheet":
		focus = to_local(_sheet.middle_of_sheet())
		eye = Vector3(focus.x, EYE.y + 0.35, focus.z + 2.1)
	var goal := global_transform * Transform3D(Basis.looking_at(focus - eye), eye)
	_view_blend = move_toward(_view_blend, 1.0, delta / 0.7)
	_last_view = _view_from.interpolate_with(goal, smoothstep(0.0, 1.0, _view_blend)) if _view_blend < 1.0 else goal
	post.aim(_last_view)


# Sound

func _follow_sound() -> void:
	var speed := thrown.linear_velocity.length()
	_rumble.position = thrown.place()
	_rumble.volume_db = linear_to_db(clampf(speed / 8.0, 0.0, 1.0) * (0.55 if thrown.in_gutter else 0.9) + 0.0001)
	_rumble.pitch_scale = clampf((0.72 if thrown.in_gutter else 0.55) + speed * 0.07, 0.4, 1.4)


func _on_hit(speed: float) -> void:
	var near := absf(thrown.place().x) < 0.16 and _up.size() > 6
	var id := "bowling_strike_%d" % randi_range(0, 2) if near else "bowling_hit_%d" % randi_range(0, 2)
	sound(id, Vector3(0, 0.4, BowlingPlay.HEAD_PIN), lerpf(-14.0, 2.0, clampf(speed / 7.0, 0.0, 1.0)), randf_range(0.95, 1.05))


## Single pins knocking about, at most a few a moment.
func _on_knock(at: Vector3, speed: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _knock_at < 70:
		return
	_knock_at = now
	sound("bowling_pin_%d" % randi_range(0, 3), to_local(at), lerpf(-24.0, -8.0, clampf(speed / 5.0, 0.0, 1.0)), randf_range(0.9, 1.12))


# Ball return

func _return() -> BowlingBallReturn:
	for home: Node in get_tree().get_nodes_in_group(BowlingBallReturn.GROUP):
		var at := to_local((home as Node3D).global_position)
		if absf(at.x) < 1.2 and at.z > 0.0 and at.z < 6.0:
			return home as BowlingBallReturn
	return null


func _send_back(pounds: int, wait: float) -> void:
	var home := _return()
	if home != null:
		home.deliver(pounds, wait)


# Foul line

func _build_foul_line() -> void:
	rounded(Vector3(0.06, 0.05, 0.09), 0.015, Vector3(-0.82, 0.05, 0.0), "#23211f r0.5")
	_foul_lens = ball(0.022, Vector3(-0.82, 0.08, 0.0), "#5a1410 r0.2")
	var line := Area3D.new()
	line.collision_layer = 0
	line.collision_mask = 1 << 2
	add_child(line)
	Blocks.add_shape(line, "Shape", Vector3(1.6, 1.0, 1.4), Vector3(0, 0.6, -1.25))
	line.body_entered.connect(func(body: Node3D) -> void:
		if body is Player and (body as Player).station == null:
			_foul())


func _foul() -> void:
	var now := Time.get_ticks_msec()
	if now < _quiet_until:
		return
	_quiet_until = now + 20000
	sound("bowling_foul", Vector3(-0.8, 0.1, 0), -10.0)
	_foul_lens.mesh.surface_set_material(0, Blocks.material("#ff4a30 r0.2 g4"))
	if _foul_tween != null:
		_foul_tween.kill()
	_foul_tween = create_tween()
	_foul_tween.tween_interval(2.2)
	_foul_tween.tween_callback(func() -> void: _foul_lens.mesh.surface_set_material(0, Blocks.material("#5a1410 r0.2")))


# Bumpers

func _build_bumpers() -> void:
	_rails = pivot(Vector3.ZERO)
	_rail_body = StaticBody3D.new()
	_rail_body.collision_mask = 0
	_rail_body.physics_material_override = BowlingPlay.surface(0.1, 0.45)
	_rails.add_child(_rail_body)
	for way: float in [-1.0, 1.0]:
		var x := way * (BowlingPlay.HALF + 0.055)
		rounded(Vector3(0.07, 0.11, 17.2), 0.034, Vector3(x, 0, -9.1), "#d4622a r0.45", _rails)
		box(Vector3(0.006, 0.02, 17.1), Vector3(x - way * 0.034, 0, -9.1), "#efe2c6 r0.4", _rails)
		Blocks.add_shape(_rail_body, "Rail%d" % _rail_body.get_child_count(), Vector3(0.07, 0.3, 17.2), Vector3(x, 0.05, -9.1))
	cylinder(0.05, 0.02, Vector3(0.815, 0.037, 0.55), "#b08a3c r0.28 m1")
	cylinder(0.016, 0.62, Vector3(0.815, 0.33, 0.55), "chrome")
	rounded(Vector3(0.07, 0.11, 0.12), 0.02, Vector3(0.815, 0.68, 0.55), "#1d6b6e r0.4")
	_lever = pivot(Vector3(0.815, 0.69, 0.55))
	cylinder(0.008, 0.2, Vector3(0, 0.1, 0), "chrome", _lever)
	ball(0.026, Vector3(0, 0.21, 0), "#d4622a r0.25", _lever)
	words("BUMPERS", 0.018, Vector3(0.815, 0.68, 0.611), Color("efe2c6"), "sign")
	var grip := handle("", Vector3(0.16, 0.42, 0.24), Vector3(0.815, 0.78, 0.55), func(_player: Player) -> void:
		if thrown == null:
			_set_bumpers(not bumpers_up))
	grip.name = "Bumpers"
	_set_bumpers(true, true)


func _set_bumpers(up: bool, at_once := false) -> void:
	bumpers_up = up
	(get_node(^"Bumpers") as Interactable).prompt = "Lower the bumpers" if up else "Raise the bumpers"
	_rail_body.collision_layer = BowlingPlay.LAYER if up else 0
	var height := 0.075 if up else -0.055
	var lean := 0.5 if up else -0.5
	if at_once:
		_rails.position.y = height
		_lever.rotation.x = lean
		return
	sound("bowling_table", Vector3(0, 0.1, -4), -8.0, 1.3)
	var move := create_tween().set_parallel()
	move.tween_property(_lever, ^"rotation:x", lean, 0.25)
	move.tween_property(_rails, ^"position:y", height, 0.8).set_trans(Tween.TRANS_SINE)


# Looks

func _paint_mural() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(BowlingPlay.PITCH, 1.52)
	_mural = StandardMaterial3D.new()
	_mural.albedo_texture = load("res://art/textures/bowling_mural/color.jpg") as Texture2D
	_mural.uv1_scale = Vector3(1.0 / 6.0, 0.965, 1)
	_mural.uv1_offset = Vector3((posmod(number - 1, 6)) / 6.0, 0.018, 0)
	_mural.roughness = 0.4
	_mural.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mural.emission_enabled = kind != "closed"
	_mural.emission_texture = _mural.albedo_texture
	_mural.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_mural.emission = Color.WHITE
	_mural.emission_energy_multiplier = 0.4
	quad.material = _mural
	part(quad, Vector3(0, 1.412, BowlingPlay.HEAD_PIN + 0.388))


func _build_neon() -> void:
	_neon = pivot(Vector3.ZERO)
	_neon.hide()
	var tint := "#4fe0d8" if number % 2 == 1 else "#ff7a3c"
	for way: float in [-1.0, 1.0]:
		box(Vector3(0.014, 0.012, 17.8), Vector3(way * (BowlingPlay.HALF + BowlingPlay.GUTTER + 0.03), 0.036, -8.95), tint + " g4", _neon)
	box(Vector3(1.75, 0.014, 0.014), Vector3(0, 0.612, -17.9), tint + " g4", _neon)
	if kind != "closed":
		for z: float in [-4.5, -12.0]:
			lamp(Vector3(0, 0.5, z), Color(tint), 0.9, 3.6, _neon).light_specular = 0.0


## Cosmic bowling, for everything in the group "bowling_cosmic".
func set_cosmic(on: bool) -> void:
	is_cosmic = on
	_neon.visible = on
	_mural.emission_energy_multiplier = 1.3 if on else 0.4
	var amount := 1.0 if on else 0.0
	(Blocks.material("bowling_lane") as ShaderMaterial).set_shader_parameter(&"cosmic", amount)
	(Blocks.material("bowling_pin") as ShaderMaterial).set_shader_parameter(&"cosmic", amount)
	BowlingBall.set_cosmic(on)
	if _deck_light != null:
		_deck_light.light_color = Color("8f7bff") if on else Color("ffe6c4")


func _close() -> void:
	pins.rack([7, 10])
	for x: float in [-0.62, 0.62]:
		lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.13, 0.018), Vector2(0.03, 0.04), Vector2(0.018, 0.08), Vector2(0.018, 0.88), Vector2(0.034, 0.9), Vector2(0.03, 0.95), Vector2(0, 0.965)],
				Vector3(x, BowlingPlay.TOP, 0.4), "#b08a3c r0.28 m1")
	var rope: Array[Vector3] = []
	for i: int in 13:
		var t := i / 6.0 - 1.0
		rope.append(Vector3(t * 0.61, 0.72 + 0.14 * t * t, 0.4))
	tube(rope, 0.014, "#5c1a1c r0.7")
	rounded(Vector3(0.52, 0.3, 0.012), 0.005, Vector3(0, 0.555, 0.405), "#efe2c6 r0.6")
	for x: float in [-0.2, 0.2]:
		tube([Vector3(x, 0.7, 0.405), Vector3(x, 0.735, 0.4)], 0.003, "#b08a3c r0.28 m1")
	words("OUT OF ORDER", 0.062, Vector3(0, 0.63, 0.413), Color("1d5d60"), "bold")
	words("Waiting on a part.\nShould be in Tuesday.", 0.042, Vector3(-0.01, 0.525, 0.413), Color("3a3634"), "hand").rotation.z = 0.02
	words("Walt", 0.05, Vector3(0.17, 0.44, 0.413), Color("3a3634"), "hand").rotation.z = 0.06
