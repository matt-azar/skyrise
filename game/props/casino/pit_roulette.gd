class_name CasinoPitRoulette
extends Prop
## An American roulette table, with a zero and a double zero. A chip can lie on a number, on a
## line, on a corner or outside. The ball runs, strikes the studs on its way down and rattles
## over the frets until a pocket keeps it, and that is the number.

const TOP := 0.862
const LAYOUT := Vector3(0.45, TOP, 0.0) # Its middle.
const CLOTH := Vector2(1.78, 0.94)
## What the wheel did before the player came.
const EARLIER: Array[int] = [20, 7, 37, 31, 14, 2, 36, 28, 9, 9, 17, 23]
const WHEEL := Vector3(-0.86, TOP + 0.012, 0.0)
const DISC := 0.66
const POCKET := 0.223
const TRACK := 0.372
const STUDS := 0.335 # How far out the eight studs are.
const DOUBLE_ZERO := 37
const STEP := TAU / 38.0
const TICK := 1.0 / 240.0
const CHIPS: Array[int] = [5, 25, 100]
const MOST := 200
const SHOWN := 12
const TABLE_VIEW: Array[Vector3] = [Vector3(0.42, 1.82, 0.72), Vector3(0.42, TOP, 0.0)]
const WHEEL_VIEW: Array[Vector3] = [Vector3(-0.78, 1.62, 0.5), Vector3(-0.86, TOP, 0.0)]
## Bets outside the numbers: middle in cells, size in cells, and what they pay.
const OUTSIDE: Dictionary[String, Array] = {
	"First dozen": [Vector2(3, 3.5), Vector2(4, 1), 2], "Second dozen": [Vector2(7, 3.5), Vector2(4, 1), 2], "Third dozen": [Vector2(11, 3.5), Vector2(4, 1), 2],
	"1 to 18": [Vector2(2, 4.5), Vector2(2, 1), 1], "Even": [Vector2(4, 4.5), Vector2(2, 1), 1], "Red": [Vector2(6, 4.5), Vector2(2, 1), 1],
	"Black": [Vector2(8, 4.5), Vector2(2, 1), 1], "Odd": [Vector2(10, 4.5), Vector2(2, 1), 1], "19 to 36": [Vector2(12, 4.5), Vector2(2, 1), 1],
	"Top column": [Vector2(13.5, 0.5), Vector2(1, 1), 2], "Middle column": [Vector2(13.5, 1.5), Vector2(1, 1), 2], "Bottom column": [Vector2(13.5, 2.5), Vector2(1, 1), 2],
}

var bets: Dictionary[String, int] = {}
var chip := 0
var spot := "17"
var spinning := false
var result := -1
var history: Array[int] = EARLIER.duplicate()
var last_change := 0
## Every place a chip can lie: "at" in cells, "wins", the numbers it covers, and "pays".
var spots: Dictionary[String, Dictionary] = {}

var _order: Array[int] = []
var _reds: Array[int] = []
var _cell := Vector2.ONE
var _before: Dictionary[String, int] = {}
var _station: PropStation
var _lena: CasinoPitHouse
var _wheel: Node3D
var _ball: MeshInstance3D
var _frame: CasinoPitFrame
var _pile: HotelChipStack
var _dolly: Node3D
var _board: Array[Label3D] = []
var _stacks: Dictionary[String, HotelChipStack] = {}
var _roll: AudioStreamPlayer3D
var _wheel_speed := 0.0
var _angle := 0.4
var _speed := 0.0
var _radius := POCKET
var _hop := 0.0
var _hop_speed := 0.0
var _falling := false
var _look := 0.0
var _pocket := -1
var _left := 0.0


func _ready() -> void:
	remember()
	var data := CasinoPitHouse.layout("roulette")
	_cell = Vector2(data.cell[0], data.cell[1])
	_order.assign((data.order as Array).map(func(n: Variant) -> int: return int(n)))
	_reds.assign((data.reds as Array).map(func(n: Variant) -> int: return int(n)))
	_make_spots()
	part(CasinoPitHouse.cloth("roulette", CLOTH), LAYOUT)
	_build_wheel()
	_frame = CasinoPitFrame.new()
	_frame.position.y = TOP
	_frame.hide()
	add_child(_frame)
	_pile = HotelChipStack.new()
	_pile.position = Vector3(1.24, TOP, 0.0)
	add_child(_pile)
	_dolly = pivot(Vector3.ZERO)
	lathe([Vector2(0.018, 0), Vector2(0.018, 0.012), Vector2(0.007, 0.02), Vector2(0.007, 0.05), Vector2(0.012, 0.058), Vector2(0.0001, 0.07)], Vector3.ZERO, "pent_brass", _dolly)
	_dolly.hide()
	for i: int in SHOWN:
		var line := words("", 0.062, Vector3(-1.13, 1.95 - i * 0.066, -0.412), Color.WHITE, "sign")
		line.outline_size = 0
		_board.append(line)
	_lena = CasinoPitHouse.at(self, Vector3(0.2, TOP + 0.05, -0.45))
	_roll = loop("loop_hotel_ball_roll", WHEEL, -12.0, 9.0)
	_station = station("Play roulette", "", Vector3(2.5, 0.3, 0.7), Vector3(0.1, TOP + 0.06, 0.14), TABLE_VIEW[0], TABLE_VIEW[1])
	_station.wants_mouse = true
	_station.field_of_view = 54.0
	_station.began.connect(_come_up)
	_station.finished.connect(func() -> void: _frame.hide())
	_station.pressed.connect(_on_pressed)
	_show_board()
	_place_ball()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var house := Casino.of(self)
		if house != null:
			house.changed.connect(_show_pile)
		_show_bets())


func capture() -> Variant:
	return {"history": history, "chip": chip, "bets": bets}


func restore(state: Variant) -> void:
	var from := state as Dictionary
	history.assign((from.get("history", EARLIER) as Array).map(func(n: Variant) -> int: return int(n)))
	chip = clampi(int(from.get("chip", 0)), 0, CHIPS.size() - 1)
	bets.clear()
	var kept: Dictionary = from.get("bets", {})
	for id: String in kept:
		if spots.has(id):
			bets[id] = int(kept[id])
	_show_board()
	_show_bets()


func color_of(number: int) -> String:
	return "green" if number in [0, DOUBLE_ZERO] else "red" if _reds.has(number) else "black"


static func name_of(number: int) -> String:
	return "00" if number == DOUBLE_ZERO else str(number)


# The layout

func _spot(at: Vector2, numbers: Array[int], label := "") -> void:
	var names := numbers.map(func(n: int) -> String: return CasinoPitRoulette.name_of(n))
	spots[label if not label.is_empty() else "-".join(names)] = {"at": at, "wins": numbers, "pays": 36 / numbers.size() - 1}


func _make_spots() -> void:
	for n: int in range(1, 37):
		var column := (n - 1) / 3
		var x := column + 1.5
		var z := 2.5 - (n - 1) % 3
		_spot(Vector2(x, z), [n] as Array[int])
		if n <= 33:
			_spot(Vector2(x + 0.5, z), [n, n + 3] as Array[int])
		if n % 3 != 0:
			_spot(Vector2(x, z - 0.5), [n, n + 1] as Array[int])
			if n <= 33:
				_spot(Vector2(x + 0.5, z - 0.5), [n, n + 1, n + 3, n + 4] as Array[int])
		if n % 3 == 1:
			_spot(Vector2(x, 3), [n, n + 1, n + 2] as Array[int])
			if n <= 31:
				_spot(Vector2(x + 0.5, 3), [n, n + 1, n + 2, n + 3, n + 4, n + 5] as Array[int])
	const OO := DOUBLE_ZERO
	_spot(Vector2(0.5, 2.25), [0] as Array[int])
	_spot(Vector2(0.5, 0.75), [OO] as Array[int])
	_spot(Vector2(0.5, 1.5), [0, OO] as Array[int])
	_spot(Vector2(1, 0.5), [OO, 3] as Array[int])
	_spot(Vector2(1, 1), [OO, 2, 3] as Array[int])
	_spot(Vector2(1, 1.5), [0, OO, 2] as Array[int])
	_spot(Vector2(1, 2), [0, 1, 2] as Array[int])
	_spot(Vector2(1, 2.5), [0, 1] as Array[int])
	_spot(Vector2(1, 3), [0, OO, 1, 2, 3] as Array[int])
	for id: String in OUTSIDE:
		var wins: Array[int] = []
		for n: int in range(1, 37):
			var is_in := false
			match id:
				"First dozen":
					is_in = n <= 12
				"Second dozen":
					is_in = n > 12 and n <= 24
				"Third dozen":
					is_in = n > 24
				"1 to 18":
					is_in = n <= 18
				"19 to 36":
					is_in = n > 18
				"Even":
					is_in = n % 2 == 0
				"Odd":
					is_in = n % 2 == 1
				"Red":
					is_in = _reds.has(n)
				"Black":
					is_in = not _reds.has(n)
				"Top column":
					is_in = n % 3 == 0
				"Middle column":
					is_in = n % 3 == 2
				"Bottom column":
					is_in = n % 3 == 1
			if is_in:
				wins.append(n)
		spots[id] = {"at": OUTSIDE[id][0], "wins": wins, "pays": OUTSIDE[id][2]}


## The place nearest to a point on the layout, in cells, or "".
func spot_at(at: Vector2) -> String:
	for id: String in OUTSIDE:
		if Rect2(OUTSIDE[id][0] - OUTSIDE[id][1] / 2.0, OUTSIDE[id][1]).has_point(at) and (at.y > 3.24 or at.x > 13.0):
			return id
	var best := ""
	var least := 0.8
	for id: String in spots:
		if OUTSIDE.has(id):
			continue
		var wins: Array = spots[id].wins
		var away := at.distance_to(spots[id].at) - (0.14 if wins.size() == 1 else 0.0) # A number is easier to hit than a line.
		if id in ["0", "00"]:
			away = 0.0 if absf(at.x - 0.5) < 0.42 and absf(at.y - (spots[id].at as Vector2).y) < 0.6 else 1.0
		if away < least:
			least = away
			best = id
	return best


func _to_cells(at: Vector3) -> Vector2:
	return Vector2(at.x - LAYOUT.x, at.z - LAYOUT.z) / _cell + Vector2(7, 2.5)


func _place(cells: Vector2) -> Vector3:
	var at := (cells - Vector2(7, 2.5)) * _cell
	return LAYOUT + Vector3(at.x, 0.001, at.y)


func _title(id: String) -> String:
	var wins: Array = spots[id].wins
	if OUTSIDE.has(id):
		return id
	var kinds: Dictionary[int, String] = {1: "Straight up on ", 2: "Split ", 3: "Street ", 4: "Corner ", 5: "Top line ", 6: "Six numbers "}
	return kinds[wins.size()] + (id if wins.size() < 5 else "%s to %s" % [id.get_slice("-", 0), id.get_slice("-", wins.size() - 1)])


func _point_at(id: String) -> void:
	spot = id
	var rects: Array[Rect2] = []
	for n: int in spots[id].wins:
		rects.append(_rect_of(n))
	if OUTSIDE.has(id):
		rects.append(_flat(OUTSIDE[id][0] - OUTSIDE[id][1] / 2.0, OUTSIDE[id][1]))
	_frame.outline(rects)
	_say_bets()


func _rect_of(number: int) -> Rect2:
	if number in [0, DOUBLE_ZERO]:
		return _flat(Vector2(0, 1.5 if number == 0 else 0.0), Vector2(1, 1.5))
	return _flat((spots[str(number)].at as Vector2) - Vector2.ONE * 0.5, Vector2.ONE)


func _flat(from: Vector2, size: Vector2) -> Rect2:
	var corner := _place(from)
	return Rect2(Vector2(corner.x, corner.z), size * _cell).grow(-0.006)


# Betting

func staked() -> int:
	var sum := 0
	for id: String in bets:
		sum += bets[id]
	return sum


func place(id: String, amount := 5) -> bool:
	if spinning:
		return false
	if Casino.chips(self) - staked() < amount:
		Captions.say(self, "Not enough chips for that.", 2.5)
		return false
	if bets.get(id, 0) + amount > MOST:
		Captions.say(self, "%d is the most on one spot." % MOST, 2.5)
		return false
	bets[id] = bets.get(id, 0) + amount
	_dolly.hide()
	sound("hotel_chips", _place(spots[id].at), -12.0, randf_range(0.92, 1.1))
	_show_bets()
	_say_bets()
	return true


func take(id: String) -> void:
	if not spinning and bets.erase(id):
		sound("hotel_chips", _place(spots[id].at), -16.0, 0.85)
		_show_bets()
		_say_bets()


func _come_up() -> void:
	Casino.stake(self)
	if staked() > Casino.chips(self):
		bets.clear()
	_show_bets()
	_frame.visible = not spinning
	_point_at(spot)


func _on_pressed(event: InputEvent) -> void:
	if spinning or _look > 0.3:
		return
	if event is InputEventMouse:
		var click := event as InputEventMouseButton
		var over := spot_at(_to_cells(CasinoPitHouse.under(self, event as InputEventMouse, TOP)))
		if over.is_empty():
			return
		if over != spot:
			_point_at(over)
		if click != null and click.pressed:
			if click.button_index == MOUSE_BUTTON_LEFT:
				place(over, CHIPS[chip])
			elif click.button_index == MOUSE_BUTTON_RIGHT:
				take(over)
		return
	for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.UP], [&"back", Vector2.DOWN]]:
		if event.is_action_pressed(way[0], true):
			_move(way[1])
	var picked := Captions.picked(event)
	if picked >= 0 and picked < CHIPS.size():
		chip = picked
		_say_bets()
	elif picked == 3:
		bets.clear()
		_show_bets()
		_say_bets()
	elif picked == 4:
		again()
	elif event.is_action_pressed(&"extra"):
		spin()
	elif event.is_action_pressed(&"fire"):
		place(spot, CHIPS[chip])


## Lays the same bets as last time.
func again() -> void:
	if spinning or _before.is_empty():
		return
	bets.clear()
	var sum := 0
	for id: String in _before:
		sum += _before[id]
	if sum > Casino.chips(self):
		Captions.say(self, "Not enough chips for the same again.", 2.5)
	else:
		bets.assign(_before)
		sound("hotel_chips", LAYOUT, -8.0)
	_dolly.hide()
	_show_bets()
	_say_bets()


func _move(way: Vector2) -> void:
	var from: Vector2 = spots[spot].at
	var best := ""
	var least := INF
	for id: String in spots:
		var away := (spots[id].at as Vector2) - from
		var along := away.dot(way)
		if along < 0.2:
			continue
		var cost := along + absf(away.dot(way.orthogonal())) * 1.6
		if cost < least:
			least = cost
			best = id
	if not best.is_empty():
		_point_at(best)


func _show_bets() -> void:
	for id: String in _stacks:
		if not bets.has(id):
			_stacks[id].show_amount(0)
	for id: String in bets:
		if not _stacks.has(id):
			_stacks[id] = HotelChipStack.new()
			_stacks[id].position = _place(spots[id].at)
			add_child(_stacks[id])
		_stacks[id].show_amount(bets[id])
	_show_pile()


func _show_pile() -> void:
	_pile.show_amount(clampi(Casino.chips(self) - staked(), 0, 1000))


func _say_bets() -> void:
	if not _station.in_use() or spinning:
		return
	var on_it: int = bets.get(spot, 0)
	_station.say_hint("%s%s, pays %d to 1.   Chips %d\n[Click] Bet %d     [Right click] Take back     [1] 5  [2] 25  [3] 100     [4] Clear     [5] Same again     [Q] Spin" % [
			_title(spot), " (%d)" % on_it if on_it > 0 else "", spots[spot].pays, Casino.chips(self) - staked(), CHIPS[chip]])


# The wheel

func spin() -> void:
	if spinning:
		return
	spinning = true
	result = -1
	_falling = false
	_radius = TRACK
	_hop = 0.0
	_hop_speed = 0.0
	_pocket = -1
	_left = 0.0
	_dolly.hide()
	_frame.hide()
	var quick := lerpf(1.0, 0.8, float(CasinoPitHouse.pace(self)) / 2.0)
	_wheel_speed = randf_range(1.5, 2.1)
	_speed = -randf_range(9.5, 12.0) * quick
	_roll.play()
	set_process(true)
	_lena.call_out(["ro_no_more"] as Array[String], "No more bets.", 2.5)
	if _station.in_use():
		_station.say_hint("")


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if spinning:
		_left += delta
		while _left > TICK and spinning: # Even steps, however fast the pictures come.
			_left -= TICK
			_wheel.rotation.y += _wheel_speed * TICK
			_move_ball(TICK)
		_place_ball()
	elif _wheel_speed > 0.02:
		_wheel_speed *= exp(-0.35 * delta)
		_wheel.rotation.y += _wheel_speed * delta
		_angle -= _wheel_speed * delta # It lies in its pocket.
		_place_ball()
	_look = move_toward(_look, 1.0 if spinning else 0.0, delta / 1.0)
	if _station.in_use():
		var share := smoothstep(0.0, 1.0, _look)
		var eye := TABLE_VIEW[0].lerp(WHEEL_VIEW[0], share)
		var focus := TABLE_VIEW[1].lerp(WHEEL_VIEW[1], share)
		_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye), eye))
	if not spinning and _wheel_speed <= 0.02 and _look <= 0.0:
		set_process(false)


## The wheel turns one way and the ball runs the other. Angles run clockwise from -Z, so the
## wheel's own turn counts backward.
func _move_ball(delta: float) -> void:
	var before := _angle
	_angle += _speed * delta
	var turning := -_wheel_speed
	if not _falling:
		_speed *= exp(-0.23 * delta)
		_roll.pitch_scale = clampf(absf(_speed) / 8.0, 0.45, 1.4)
		if absf(_speed) < 3.9:
			_falling = true
	elif _radius > POCKET + 0.004:
		var outside := _radius > STUDS
		_radius = maxf(_radius - (0.025 + (TRACK - _radius) * 0.95) * delta, POCKET)
		_speed *= exp(-0.35 * delta)
		# Past one of the eight studs as it comes down through their ring.
		if floori(before / (TAU / 8.0)) != floori(_angle / (TAU / 8.0)) and absf(_radius - STUDS) < 0.014 and randf() < 0.6:
			_kick(randf_range(0.2, 0.45))
			_speed *= randf_range(0.45, 0.95)
			_radius -= randf_range(0.0, 0.02)
		elif outside and _radius <= STUDS:
			_roll.volume_db = -18.0
	else:
		_radius = lerpf(_radius, POCKET, minf(delta * 12.0, 1.0))
		var pocket := _pocket_under()
		var slip := _speed - turning
		if _hop <= 0.0005:
			slip *= exp(-1.1 * delta)
			_speed = turning + slip
		if pocket != _pocket and _hop <= 0.001: # Over a fret
			var hard := absf(slip)
			if hard > 0.45:
				_kick(clampf(hard * 0.1, 0.07, 0.38))
				var back := randf() < 0.16
				_speed = turning + slip * randf_range(0.6, 0.98) * (-0.7 if back else 1.0)
		_pocket = pocket
		if absf(_speed - turning) < 0.45 and _hop <= 0.001:
			_angle = pocket * STEP - _wheel.rotation.y
			_settle(_order[pocket])
			return
	_hop_speed -= 5.0 * delta
	_hop = maxf(_hop + _hop_speed * delta, 0.0)
	if _hop <= 0.0:
		_hop_speed = 0.0


func _kick(up: float) -> void:
	_hop_speed = up
	_hop = 0.002
	sound("hotel_ball_hop", _ball.position, -12.0 + up * 14.0, randf_range(0.85, 1.25))


func _pocket_under() -> int:
	return posmod(roundi((_angle + _wheel.rotation.y) / STEP), 38)


func _place_ball() -> void:
	var slope := smoothstep(POCKET + 0.02, TRACK, _radius)
	_ball.position = WHEEL + Vector3(sin(_angle) * _radius, 0.026 + slope * 0.042 + _hop, -cos(_angle) * _radius)


func _settle(number: int) -> void:
	spinning = false
	_roll.stop()
	_roll.volume_db = -12.0
	sound("hotel_ball_hop", _ball.position, -6.0, 0.8)
	settle_on(number)


## Pays what a number wins and writes it on the board.
func settle_on(number: int) -> void:
	result = number
	CasinoPitHouse.count(self, "spins")
	var had := staked()
	var change := 0
	var best := 0
	for id: String in bets:
		if (spots[id].wins as Array).has(number):
			change += bets[id] * int(spots[id].pays)
			best = maxi(best, int(spots[id].pays))
		else:
			change -= bets[id]
	last_change = change
	if had > 0:
		_before.assign(bets)
	bets.clear()
	Casino.pay(self, change)
	history.push_front(number)
	history.resize(mini(history.size(), SHOWN))
	_show_board()
	var at := _rect_of(number).get_center()
	_dolly.position = Vector3(at.x, TOP, at.y)
	_dolly.show()
	var call_: String = {0: "ro_zero", DOUBLE_ZERO: "ro_double_zero"}.get(number, "ro_" + color_of(number))
	var text := "Zero, green." if number == 0 else "Double zero, green." if number == DOUBLE_ZERO else "%d, %s." % [number, color_of(number)]
	if had > 0:
		text += "   %+d" % change if change != 0 else "   You break even."
		if best == 35:
			text += "  Straight up!"
			sound("casino_pit_bell", Vector3(0, 1.2, -0.5), -6.0)
		sound("hotel_chips", LAYOUT, -6.0)
	_lena.call_out([call_] as Array[String], text, 4.5)
	if change > 0:
		Casino.win(self, "roulette", change)
	fact("casino_pit_roulette")
	await get_tree().create_timer(1.6, false).timeout
	_show_bets()
	if _station.in_use():
		Casino.stake(self)
		_frame.show()
		_say_bets()


func _show_board() -> void:
	const INKS: Dictionary[String, Color] = {"red": Color(1.9, 0.42, 0.3), "black": Color(1.5, 1.3, 0.95), "green": Color(0.4, 1.7, 0.9)}
	for i: int in SHOWN:
		var number := history[i] if i < history.size() else -1
		_board[i].text = name_of(number) if number >= 0 else ""
		if number >= 0:
			var color := color_of(number)
			_board[i].position.x = -1.13 + {"red": -0.055, "black": 0.055, "green": 0.0}[color] as float
			_board[i].modulate = INKS[color] * (1.0 if i == 0 else 0.72)
			_board[i].modulate.a = 1.0


func _build_wheel() -> void:
	_wheel = pivot(WHEEL)
	var round_ := PackedVector2Array()
	for i: int in 76:
		round_.append(Vector2.UP.rotated(TAU * i / 76.0) * DISC * 0.497)
	var face := part(CasinoPitHouse.cloth("wheel", Vector2.ONE * DISC, round_), Vector3(0, 0.014, 0), _wheel)
	(face.mesh.surface_get_material(0) as StandardMaterial3D).roughness = 0.35
	lathe([Vector2(0.17, 0.016), Vector2(0.066, 0.034), Vector2(0.038, 0.055), Vector2(0.022, 0.11), Vector2(0.033, 0.126), Vector2(0.0001, 0.143)], Vector3.ZERO, "pent_brass", _wheel)
	for i: int in 4:
		var arm := pivot(Vector3(0, 0.093, 0), _wheel)
		arm.rotation.y = TAU * i / 4
		tube([Vector3.ZERO, Vector3(0, 0.005, 0.078)], 0.0055, "pent_brass", arm)
		ball(0.01, Vector3(0, 0.005, 0.083), "pent_brass", arm)
	var frets := _many(_wheel, Blocks.box_mesh(Vector3(0.002, 0.012, 0.074), "pent_brass"), 38)
	for i: int in 38:
		var turn := Basis(Vector3.UP, (i + 0.5) * STEP)
		frets.set_instance_transform(i, Transform3D(turn, turn * Vector3(0, 0.02, POCKET)))
	var stud := _many(self, Shapes.sphere(Vector3(0.012, 0.014, 0.034), Blocks.material("chrome"), 10), 8)
	for i: int in 8:
		var turn := Basis(Vector3.UP, i * TAU / 8.0)
		stud.set_instance_transform(i, Transform3D(turn, WHEEL + turn * Vector3(0, 0.049, STUDS)))
	_ball = ball(0.0105, Vector3.ZERO, "#f6f2e8 r0.15")


func _many(parent: Node3D, mesh: Mesh, count: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node.multimesh
