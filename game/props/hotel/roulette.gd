class_name HotelRoulette
extends Prop
## A roulette table with one zero. The ball circles, drops and rattles between
## the pockets until one keeps it, and that is the number.

const TOP := 0.785
const ORDER: Array[int] = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const REDS: Array[int] = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const CELL := 0.09
const CORNER := Vector3(-0.28, TOP + 0.003, -0.2) # Of the layout, top left.
const WHEEL := Vector3(-0.85, TOP + 0.02, 0.0)
const TRACK := 0.335
const POCKET := 0.2
const STEP := TAU / 37.0

var bets: Dictionary[String, int] = {}
var spinning := false
var result := -1

var _cells: Array[Dictionary] = []
var _at := Vector2i(4, 1)
var _station: PropStation
var _wheel: Node3D
var _ball: MeshInstance3D
var _frame: Node3D
var _stacks: Dictionary[String, HotelChipStack] = {}
var _roll: AudioStreamPlayer3D
var _wheel_speed := 0.0
var _angle := 0.0
var _speed := 0.0
var _radius := TRACK
var _hop := 0.0
var _hop_speed := 0.0
var _falling := false
var _look := 0.0
var _looking := 0.0
var _last_pocket := -1


func _ready() -> void:
	add_to_group(&"hotel_chips")
	_make_cells()
	_picture("layout", Vector2(14, 5) * CELL, CORNER + Vector3(7, 0, 2.5) * CELL, self)
	_wheel = pivot(WHEEL)
	_picture("wheel", Vector2.ONE * 0.6, Vector3(0, 0.012, 0), _wheel)
	lathe([Vector2(0.155, 0.014), Vector2(0.06, 0.03), Vector2(0.035, 0.05), Vector2(0.02, 0.1), Vector2(0.03, 0.115), Vector2(0.0001, 0.13)], Vector3.ZERO, "hotel_gold", _wheel)
	for i: int in 4:
		var arm := pivot(Vector3(0, 0.085, 0), _wheel)
		arm.rotation.y = TAU * i / 4
		tube([Vector3.ZERO, Vector3(0, 0.005, 0.07)], 0.005, "hotel_gold", arm)
		ball(0.009, Vector3(0, 0.005, 0.075), "hotel_gold", arm)
	var frets := MultiMeshInstance3D.new()
	frets.multimesh = MultiMesh.new()
	frets.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	frets.multimesh.mesh = Blocks.box_mesh(Vector3(0.002, 0.012, 0.068), "hotel_gold")
	frets.multimesh.instance_count = 37
	for i: int in 37:
		var turn := Basis(Vector3.UP, (i + 0.5) * STEP)
		frets.multimesh.set_instance_transform(i, Transform3D(turn, turn * Vector3(0, 0.018, POCKET - 0.003)))
	_wheel.add_child(frets)
	_ball = ball(0.0095, Vector3.ZERO, "#f6f2e8 r0.15")
	_frame = pivot(Vector3.ZERO)
	_frame.visible = false
	_roll = loop("loop_hotel_ball_roll", WHEEL, -12.0, 9.0)
	_station = station("Play roulette", "", Vector3(1.7, 0.25, 0.7), Vector3(0.2, 0.86, 0.1), Vector3(0.3, 1.6, 0.62), Vector3(0.3, TOP, 0.03))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		HotelChipStack.stake(self)
		_frame.visible = true
		_show_bets())
	_station.finished.connect(func() -> void: _frame.visible = false)
	_station.pressed.connect(_on_pressed)
	_angle = 0.4
	_radius = POCKET
	_last_pocket = -1
	_place_ball()
	_frame_cell()
	set_process(false)


static func color_of(number: int) -> String:
	return "green" if number == 0 else "red" if REDS.has(number) else "black"


## Every place a chip can go: its id, its cells, what wins and what it pays.
func _make_cells() -> void:
	_cells.append({"id": "0", "rect": Rect2i(0, 0, 1, 3), "wins": func(n: int) -> bool: return n == 0, "pays": 35})
	for number: int in range(1, 37):
		_cells.append({"id": str(number), "rect": Rect2i(1 + (number - 1) / 3, 2 - (number - 1) % 3, 1, 1), "wins": func(n: int) -> bool: return n == number, "pays": 35})
	for i: int in 3:
		_cells.append({"id": ["first dozen", "second dozen", "third dozen"][i], "rect": Rect2i(1 + i * 4, 3, 4, 1), "wins": func(n: int) -> bool: return n > i * 12 and n <= i * 12 + 12, "pays": 2})
	var even: Dictionary[String, Callable] = {
		"1 to 18": func(n: int) -> bool: return n >= 1 and n <= 18,
		"even": func(n: int) -> bool: return n > 0 and n % 2 == 0,
		"red": func(n: int) -> bool: return REDS.has(n),
		"black": func(n: int) -> bool: return n > 0 and not REDS.has(n),
		"odd": func(n: int) -> bool: return n % 2 == 1,
		"19 to 36": func(n: int) -> bool: return n >= 19,
	}
	for id: String in even:
		_cells.append({"id": id, "rect": Rect2i(1 + 2 * even.keys().find(id), 4, 2, 1), "wins": even[id], "pays": 1})


func place(id: String, amount := 5) -> bool:
	if spinning or HotelChipStack.owned(self) - _staked() < amount:
		return false
	bets[id] = bets.get(id, 0) + amount
	sound("hotel_chips", Vector3(0.3, TOP, 0), -12.0, randf_range(0.9, 1.1))
	_show_bets()
	return true


func spin() -> void:
	if spinning:
		return
	spinning = true
	result = -1
	_falling = false
	_radius = TRACK
	_hop = 0.0
	_hop_speed = 0.0
	_wheel_speed = randf_range(1.3, 1.9)
	_speed = -randf_range(9.0, 11.5)
	_roll.play()
	set_process(true)
	if _station.in_use():
		_station.say_hint("")


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if spinning:
		_wheel.rotation.y += _wheel_speed * delta
		_move_ball(delta)
	elif _wheel_speed > 0.02:
		_wheel_speed *= exp(-0.35 * delta)
		_wheel.rotation.y += _wheel_speed * delta
		_angle -= _wheel_speed * delta # It lies in its pocket.
		_place_ball()
	_looking = 1.0 if spinning else 0.0
	_look = move_toward(_look, _looking, delta / 1.1)
	if _station.in_use():
		var part := smoothstep(0.0, 1.0, _look)
		var eye := Vector3(0.3, 1.6, 0.62).lerp(Vector3(-0.72, 1.42, 0.5), part)
		var focus := Vector3(0.3, TOP, 0.03).lerp(WHEEL, part)
		_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye), eye))
	if not spinning and _wheel_speed <= 0.02 and _look <= 0.0:
		set_process(false)


## The wheel turns one way and the ball runs the other. Angles run clockwise
## from -Z, so the wheel's own turn counts backward.
func _move_ball(delta: float) -> void:
	_angle += _speed * delta
	if not _falling:
		_speed *= exp(-0.24 * delta)
		_roll.pitch_scale = clampf(absf(_speed) / 8.0, 0.45, 1.4)
		if absf(_speed) < 3.6:
			_falling = true
	else:
		var turning := -_wheel_speed
		if _radius > POCKET + 0.004:
			_radius = maxf(_radius - (0.03 + (TRACK - _radius) * 0.9) * delta, POCKET)
			_speed *= exp(-0.4 * delta)
			if _radius < 0.29 and _radius > 0.25 and randf() < delta * 5.0: # A stud on the slope.
				_kick(0.3)
				_speed *= randf_range(0.7, 1.05)
		else:
			_radius = lerpf(_radius, POCKET, minf(delta * 12.0, 1.0))
			_speed = lerpf(_speed, turning, minf(delta * 2.2, 1.0))
			var pocket := _pocket_under()
			if pocket != _last_pocket and _hop <= 0.001 and absf(_speed - turning) > 0.5:
				_kick(clampf(absf(_speed - turning) * 0.09, 0.08, 0.35))
				_speed = turning + (_speed - turning) * randf_range(0.55, 1.0) * (-1.0 if randf() < 0.12 else 1.0)
			_last_pocket = pocket
			if absf(_speed - turning) < 0.5 and _hop <= 0.001:
				_angle = pocket * STEP - _wheel.rotation.y
				_place_ball()
				_settle(ORDER[pocket])
				return
	_hop_speed -= 5.0 * delta
	_hop = maxf(_hop + _hop_speed * delta, 0.0)
	if _hop <= 0.0:
		_hop_speed = 0.0
	_place_ball()


func _kick(speed: float) -> void:
	_hop_speed = speed
	_hop = 0.002
	sound("hotel_ball_hop", _ball.position, -9.0, randf_range(0.85, 1.2))


func _pocket_under() -> int:
	return posmod(roundi((_angle + _wheel.rotation.y) / STEP), 37)


func _place_ball() -> void:
	var slope := smoothstep(POCKET + 0.03, TRACK, _radius)
	_ball.position = WHEEL + Vector3(sin(_angle) * _radius, 0.023 + slope * 0.028 + _hop, -cos(_angle) * _radius)


func _settle(number: int) -> void:
	result = number
	spinning = false
	_roll.stop()
	sound("hotel_ball_hop", _ball.position, -6.0, 0.8)
	var notes := HotelChipStack.book(self)
	notes.spins = int(notes.spins) + 1
	var change := 0
	var staked := _staked()
	for cell: Dictionary in _cells:
		if bets.has(cell.id):
			change += bets[cell.id] * int(cell.pays) if (cell.wins as Callable).call(number) else -bets[cell.id]
	bets.clear()
	HotelChipStack.add(self, change)
	var line := "%d, %s." % [number, color_of(number)]
	if staked > 0:
		line += "  %+d" % change if change != 0 else "  You break even."
		sound("hotel_chips", Vector3(0.3, TOP, 0), -6.0)
	Captions.say(self, line, 4.0)
	fact("hotel_roulette")
	_show_bets.call_deferred()


func _on_pressed(event: InputEvent) -> void:
	if spinning:
		return
	if event.is_action_pressed(&"right"):
		_move(Vector2i.RIGHT)
	elif event.is_action_pressed(&"left"):
		_move(Vector2i.LEFT)
	elif event.is_action_pressed(&"forward"):
		_move(Vector2i.UP)
	elif event.is_action_pressed(&"back"):
		_move(Vector2i.DOWN)
	elif event.is_action_pressed(&"extra"):
		spin()
	elif Captions.picked(event) == 0:
		bets.clear()
		_show_bets()
	elif event.is_action_pressed(&"fire"):
		if not place(_cell_at(_at).id):
			HotelChipStack.stake(self)
			_show_bets()


func _move(way: Vector2i) -> void:
	var from := _cell_at(_at)
	var next := _at
	while true:
		next += way
		var cell := _cell_at(next)
		if cell.is_empty():
			if way == Vector2i.DOWN and next == Vector2i(0, 3): # From zero.
				next = Vector2i(0, 3)
				_at = Vector2i(1, 3)
				break
			return
		if cell != from:
			_at = next
			break
	_frame_cell()
	_say_bets()


func _cell_at(at: Vector2i) -> Dictionary:
	for cell: Dictionary in _cells:
		if (cell.rect as Rect2i).has_point(at):
			return cell
	return {}


func _middle(cell: Dictionary) -> Vector3:
	var rect: Rect2i = cell.rect
	return CORNER + Vector3(rect.position.x + rect.size.x / 2.0, 0, rect.position.y + rect.size.y / 2.0) * CELL


func _frame_cell() -> void:
	for old: Node in _frame.get_children():
		old.queue_free()
	var cell := _cell_at(_at)
	var size := Vector2((cell.rect as Rect2i).size) * CELL
	_frame.position = _middle(cell)
	for side: float in [-1.0, 1.0]:
		box(Vector3(size.x, 0.004, 0.005), Vector3(0, 0.003, side * size.y / 2.0), "#ffe09a g2.5", _frame)
		box(Vector3(0.005, 0.004, size.y), Vector3(side * size.x / 2.0, 0.003, 0), "#ffe09a g2.5", _frame)


func _show_bets() -> void:
	for cell: Dictionary in _cells:
		var id: String = cell.id
		if bets.has(id) and not _stacks.has(id):
			_stacks[id] = HotelChipStack.new()
			_stacks[id].position = _middle(cell)
			add_child(_stacks[id])
		if _stacks.has(id):
			_stacks[id].show_amount(bets.get(id, 0))
	_say_bets()


func _say_bets() -> void:
	if _station.in_use() and not spinning:
		_station.say_hint("%s   Chips %d      [WASD]  Move      [Space]  Bet 5      [1]  Take back      [Q]  Spin" % [String(_cell_at(_at).id).capitalize() if not String(_cell_at(_at).id).is_valid_int() else "Number " + String(_cell_at(_at).id), HotelChipStack.owned(self) - _staked()])


func _staked() -> int:
	var sum := 0
	for id: String in bets:
		sum += bets[id]
	return sum


func _picture(id: String, size: Vector2, at: Vector3, parent: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	if id == "wheel": # Round, without the corners.
		var disc := SurfaceTool.new()
		disc.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in 74:
			for corner: Vector2 in [Vector2.ZERO, Vector2.UP.rotated(TAU * i / 74), Vector2.UP.rotated(TAU * (i + 1) / 74)]:
				disc.set_normal(Vector3.UP)
				disc.set_uv(Vector2(0.5, 0.5) + corner * 0.497)
				disc.add_vertex(Vector3(corner.x, 0, corner.y) * size.x * 0.497)
		var round_mesh := part(disc.commit(), at, parent)
		round_mesh.material_override = _paint(id)
		return
	part(plane, at, parent).material_override = _paint(id)


func _paint(id: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/hotel_cards/%s.jpg" % id) as Texture2D
	paint.roughness = 0.9 if id == "layout" else 0.35
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return paint


func count_again() -> void:
	pass
