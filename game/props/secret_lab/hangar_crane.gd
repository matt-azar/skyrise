class_name LabHangarCrane
extends Prop
## The hangar's traveling crane and what it can carry. It is driven from the pendant
## on the south wall, while the view rides along under the bridge. Loads go down only
## on clear floor, and never over the Article.
##
## The prop stands at the plan's origin, so its positions are the plan's.

const GROUP := &"lab_hangar_crane"
const RUN := Vector2(-18.6, -1.0)
const REACH := Vector2(-13.7, -3.1)
const BRIDGE := 6.5
const TOP := 5.55 # The hook's highest point
const SPEED := Vector3(2.4, 1.2, 1.9)
const MIDDLE := Vector2(-9.0, -8.6) # Of the Article
const ROUND := 5.0
const OVER := 4.3 # Anything over the Article stays above this.
const LOADS: Array[Dictionary] = [
	{"title": "The one-ton weight", "size": Vector3(0.74, 0.8, 0.74), "tons": 1.0, "at": Vector2(-16.3, -3.35)},
	{"title": "Light bulbs, 5 gross", "size": Vector3(1.1, 0.9, 0.9), "tons": 0.25, "at": Vector2(-18.7, -3.3)},
	{"title": "Coffee, ground", "size": Vector3(1.0, 1.05, 1.0), "tons": 0.6, "at": Vector2(-1.5, -6.3)},
]
## Where nothing may be set down.
const TAKEN: Array[Rect2] = [
	Rect2(-20, -12.6, 1.75, 8.3), Rect2(-20, -15, 2.9, 2.6), Rect2(-4.6, -4.4, 3.8, 2.2), Rect2(-4.6, -15, 5.2, 2.6), Rect2(-2.7, -11.0, 2.3, 3.2),
	Rect2(-14.9, -15, 11.9, 2.4), Rect2(-12.2, -4.2, 6.6, 2.2),
]

var hook := Vector3(-16.3, 4.4, -6.2)
var carried := -1

var _station: PropStation
var _bridge: Node3D
var _trolley: Node3D
var _cable: MeshInstance3D
var _block: Node3D
var _loads: Array[StaticBody3D] = []
var _motor: AudioStreamPlayer3D
var _velocity := Vector3.ZERO
var _swing := Vector2.ZERO
var _swinging := Vector2.ZERO
var _spot: MeshInstance3D
var _button_lamp: MeshInstance3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_build_bridge()
	await FloorManager.breathe(self)
	for i: int in LOADS.size():
		_build_load(i)
	_build_pendant()
	_motor = loop("loop_lab_hangar_crane", Vector3.ZERO, -8.0, 40.0, _trolley)
	_spot = part(Blocks.cylinder_mesh(Vector3(0.4, 0.004, 0.4), "#e0b01c r0.6 g0.6"), Vector3.ZERO)
	_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.hide()
	_place()


func capture() -> Variant:
	var places := []
	for one: StaticBody3D in _loads:
		places.append([one.position.x, one.position.y, one.position.z])
	return {"hook": [hook.x, hook.y, hook.z], "carried": carried, "loads": places}


func restore(state: Variant) -> void:
	hook = Vector3(state.hook[0], state.hook[1], state.hook[2])
	carried = int(state.carried)
	for i: int in mini(_loads.size(), (state.loads as Array).size()):
		_loads[i].position = Vector3(state.loads[i][0], state.loads[i][1], state.loads[i][2])
		_set_solid(i, i != carried)
	_place()


static func on(node: Node) -> LabHangarCrane:
	return node.get_tree().get_first_node_in_group(GROUP) as LabHangarCrane


## Tons standing in an area of the floor.
func tons_on(area: Rect2) -> float:
	var sum := 0.0
	for i: int in _loads.size():
		if i != carried and _loads[i].position.y < 0.2 and area.has_point(Vector2(_loads[i].position.x, _loads[i].position.z)):
			sum += float(LOADS[i].tons)
	return sum


func under_hook() -> int:
	for i: int in _loads.size():
		var gap := hook - _loads[i].position
		if Vector2(gap.x, gap.z).length() < 0.42 and absf(gap.y - _rest(i)) < 0.4:
			return i
	return -1


func is_clear(i: int, at: Vector2) -> bool:
	var size: Vector3 = LOADS[i].size
	var mine := Rect2(at - Vector2(size.x, size.z) / 2.0, Vector2(size.x, size.z))
	if at.distance_to(MIDDLE) < 6.0 + size.x / 2.0:
		return false
	for taken: Rect2 in TAKEN:
		if taken.intersects(mine):
			return false
	for other: int in _loads.size():
		if other != i and Vector2(_loads[other].position.x, _loads[other].position.z).distance_to(at) < 1.35:
			return false
	return true


func _rest(i: int) -> float:
	return (LOADS[i].size as Vector3).y + 0.2


func _lowest() -> float:
	return _rest(carried) if carried >= 0 else 0.7


func _foot(at: Vector3) -> float:
	return at.y - (_rest(carried) if carried >= 0 else 0.3)


## The spot on the floor is green where a load can be hooked or set down, and red where the
## one on the hook has no room.
func spot_says() -> StringName:
	var flat := Vector2(hook.x, hook.z)
	if carried >= 0:
		return &"yes" if is_clear(carried, flat) else &"no"
	for one: StaticBody3D in _loads:
		if Vector2(one.position.x, one.position.z).distance_to(flat) < 0.42:
			return &"yes"
	return &"none"


func _color_spot() -> void:
	var paint: String = {&"yes": "#3f9a4a r0.6 g0.8", &"no": "#b8321e r0.6 g0.8", &"none": "#e0b01c r0.6 g0.6"}[spot_says()]
	var look := Blocks.material(paint)
	if _spot.material_override != look:
		_spot.material_override = look


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		grab()


## Hooks a load, or lets it go once it stands on the floor.
func grab() -> void:
	if carried < 0:
		var found := under_hook()
		if found < 0:
			_station.say_hint("There is no load on the hook. Move until the spot on the floor turns green, then lower the hook with [Ctrl].")
			sound("lab_hangar_chain", hook, -10.0)
			return
		carried = found
		_set_solid(found, false)
		hook = _loads[found].position + Vector3.UP * _rest(found)
		sound("lab_hangar_hook", hook, 0.0)
		_station.say_hint("%s. %s tons.      [Shift]  Up" % [LOADS[found].title, LOADS[found].tons])
		return
	if hook.y > _lowest() + 0.12:
		_station.say_hint("Lower the load to the floor first.      [Ctrl]  Down")
	elif not is_clear(carried, Vector2(hook.x, hook.z)):
		_station.say_hint("There is no room for the load here.")
	else:
		var let_go := carried
		carried = -1
		_loads[let_go].position = Vector3(hook.x, _ground(Vector2(hook.x, hook.z)), hook.z)
		_set_solid(let_go, true)
		sound("lab_hangar_setdown", _loads[let_go].position, 0.0)
		_station.say_hint("%s is down.      [Shift]  Up      [Esc]  Step back" % LOADS[let_go].title)


## The scale's platform is a little higher than the floor.
func _ground(at: Vector2) -> float:
	return LabHangarScale.HEIGHT if LabHangarScale.PLATFORM.has_point(at) else 0.0


func _set_solid(i: int, now: bool) -> void:
	_loads[i].collision_layer = 1 if now else 0


func _on_finished() -> void:
	_velocity = Vector3.ZERO
	_spot.hide()
	_motor.stop()
	# Out of the way of people walking and of the Article going up.
	var out := hook
	var flat := Vector2(hook.x, hook.z) - MIDDLE
	if flat.length() < ROUND + 0.8:
		out.x = MIDDLE.x + (-1.0 if flat.x < 0.0 else 1.0) * (ROUND + 1.2)
	if carried >= 0:
		out.y = maxf(out.y, 2.4 + _rest(carried))
	if out != hook:
		var from := hook
		create_tween().tween_method(func(part_way: float) -> void:
			if not _station.in_use():
				hook = from.lerp(Vector3(from.x, maxf(from.y, out.y), from.z), minf(part_way * 2.0, 1.0))
				if part_way > 0.5:
					hook = Vector3(from.x, maxf(from.y, out.y), from.z).lerp(Vector3(out.x, maxf(from.y, out.y), out.z), part_way * 2.0 - 1.0)
				_place(), 0.0, 1.0, 3.0)


func _process(delta: float) -> void:
	if not _station.in_use():
		if _swing.length() + _swinging.length() > 0.001:
			_sway(delta)
			_place()
		return
	# The view faces west, so forward is west and right is north.
	var stick := _station.stick()
	var wanted := Vector3(stick.y * SPEED.x, (Input.get_action_strength(&"sprint") - Input.get_action_strength(&"crouch")) * SPEED.y, -stick.x * SPEED.z)
	var before := _velocity
	_velocity = _velocity.move_toward(wanted, delta * 4.0)
	_swinging += Vector2(before.x - _velocity.x, before.z - _velocity.z) * 0.12
	move(_velocity * delta)
	_sway(delta)
	_place()
	var moving := _velocity.length() > 0.12
	if moving != _motor.playing:
		_motor.playing = moving
	_color_spot()
	_motor.pitch_scale = 0.75 + 0.12 * _velocity.length()
	_spot.position = Vector3(hook.x, 0.012 + _ground(Vector2(hook.x, hook.z)), hook.z)
	var eye := global_transform * Vector3(minf(hook.x + 3.6, -0.5), 5.7, lerpf(hook.z, -8.6, 0.25))
	var look := global_transform * Vector3(hook.x - 0.6, minf(hook.y, 3.0) * 0.5, hook.z)
	_station.aim(_station.view.global_transform.interpolate_with(Transform3D(Basis.looking_at(look - eye), eye), 1.0 - exp(-3.0 * delta)))


## Moves the hook, stopping at what is in its way.
func move(by: Vector3) -> void:
	var next := hook + by
	next.x = clampf(next.x, RUN.x, RUN.y)
	next.z = clampf(next.z, REACH.x, REACH.y)
	next.y = clampf(next.y, minf(_lowest() + _ground(Vector2(next.x, next.z)), hook.y), TOP)
	if _is_blocked(next):
		if not _is_blocked(Vector3(next.x, hook.y, next.z)):
			next.y = hook.y
		elif not _is_blocked(Vector3(hook.x, next.y, next.z)):
			next.x = hook.x
		elif not _is_blocked(Vector3(next.x, next.y, hook.z)):
			next.z = hook.z
		else:
			next = Vector3(hook.x, maxf(next.y, hook.y), hook.z)
			if _station.in_use() and carried >= 0 and Vector2(hook.x, hook.z).distance_to(MIDDLE) < ROUND + 1.8:
				_station.say_hint("Raise the load to pass over the Article.      [Shift]  Up")
		_velocity *= 0.5
	hook = next


func _is_blocked(at: Vector3) -> bool:
	var foot := _foot(at)
	var wide := (LOADS[carried].size as Vector3).x / 2.0 if carried >= 0 else 0.15
	var flat := Vector2(at.x, at.z)
	if foot < OVER and flat.distance_to(MIDDLE) < ROUND + wide:
		return true
	for i: int in TAKEN.size() - 2: # Benches, the tractor, the stairs
		if foot < (4.0 if i == 3 else 2.3) and TAKEN[i].grow(wide - 0.3).has_point(flat):
			return true
	for i: int in _loads.size():
		if i != carried and foot < (LOADS[i].size as Vector3).y + 0.05 and Vector2(_loads[i].position.x, _loads[i].position.z).distance_to(flat) < wide + 0.45 and carried >= 0:
			return true
	return false


func _sway(delta: float) -> void:
	var long := maxf(BRIDGE - hook.y, 1.0)
	_swinging -= _swing * (9.8 / long) * delta
	_swinging *= exp(-0.8 * delta)
	_swing = (_swing + _swinging * delta).limit_length(0.3)


func _place() -> void:
	_bridge.position.x = hook.x
	_trolley.position.z = hook.z + 8.6
	var top := Vector3(hook.x, BRIDGE - 0.02, hook.z)
	var foot := hook + Vector3(_swing.x, 0, _swing.y) * maxf(BRIDGE - hook.y, 0.0) * 0.4
	_block.position = foot
	var end := foot + Vector3.UP * 0.4
	_cable.scale = Vector3(1, maxf(top.distance_to(end), 0.05), 1)
	_cable.position = (top + end) / 2.0
	_cable.quaternion = Quaternion(Vector3.UP, (top - end).normalized())
	if carried >= 0:
		_loads[carried].position = foot - Vector3.UP * _rest(carried)


func _build_bridge() -> void:
	_bridge = pivot(Vector3(0, BRIDGE, -8.6))
	var paint := LabHangarKit.SAND
	var made := BowlingAssembly.new()
	for x: float in [-0.42, 0.42]:
		made.box(Vector3(0.05, 0.24, 11.9), Vector3(x, 0.14, 0), paint)
		for y: float in [0.02, 0.26]:
			made.box(Vector3(0.18, 0.025, 11.9), Vector3(x, y, 0), paint)
		for k: int in 9:
			made.box(Vector3(0.16, 0.22, 0.02), Vector3(x, 0.14, -5.6 + k * 1.4), paint)
	for z: float in [-5.98, 5.98]:
		made.box(Vector3(1.7, 0.16, 0.2), Vector3(0, 0.02, z), LabHangarKit.DARK)
		for x: float in [-0.7, 0.7]:
			made.cylinder(0.09, 0.07, Vector3(x, 0.01, z), LabHangarKit.STEEL, Vector3(90, 0, 0), 16)
	made.box(Vector3(0.012, 0.18, 0.9), Vector3(-0.45, 0.14, 0), LabHangarKit.HAZARD)
	made.box(Vector3(0.012, 0.18, 0.9), Vector3(0.45, 0.14, 0), LabHangarKit.HAZARD)
	made.text("2 TONS", 0.2, Vector3(0.452, 0.14, 2.2), "#2b2a27 r0.9", "bold", Vector3(0, 90, 0))
	made.text("2 TONS", 0.2, Vector3(-0.452, 0.14, -2.2), "#2b2a27 r0.9", "bold", Vector3(0, -90, 0))
	part(made.build(), Vector3.ZERO, _bridge)
	_trolley = pivot(Vector3.ZERO, _bridge)
	var car := BowlingAssembly.new()
	car.box(Vector3(1.0, 0.04, 0.62), Vector3(0, -0.02, 0), LabHangarKit.DARK)
	car.cylinder(0.12, 0.44, Vector3(0, 0.1, 0), LabHangarKit.STEEL, Vector3(0, 0, 90))
	car.rounded(Vector3(0.24, 0.2, 0.24), 0.03, Vector3(0.05, 0.09, 0.26), "#5f6a5e r0.45")
	car.cylinder(0.05, 0.16, Vector3(0, -0.08, 0), LabHangarKit.STEEL, Vector3(0, 0, 90), 14)
	part(car.build(), Vector3.ZERO, _trolley)
	_cable = cylinder(0.012, 1.0, Vector3.ZERO, "#2a2c2c r0.5 m0.5")
	_block = pivot(Vector3.ZERO)
	var gear := BowlingAssembly.new()
	gear.rounded(Vector3(0.2, 0.26, 0.11), 0.02, Vector3(0, 0.3, 0), LabHangarKit.YELLOW)
	gear.box(Vector3(0.202, 0.05, 0.112), Vector3(0, 0.3, 0), LabHangarKit.MAGENTA)
	gear.cylinder(0.075, 0.13, Vector3(0, 0.36, 0), LabHangarKit.STEEL, Vector3(90, 0, 0), 16)
	gear.tube([Vector3(0, 0.18, 0), Vector3(0, 0.1, 0), Vector3(0.06, 0.05, 0), Vector3(0.07, -0.02, 0), Vector3(0.03, -0.075, 0), Vector3(-0.03, -0.075, 0), Vector3(-0.065, -0.03, 0), Vector3(-0.05, 0.015, 0)], 0.02, LabHangarKit.STEEL, 10)
	part(gear.build(), Vector3.ZERO, _block)


func _build_load(i: int) -> void:
	var one: Dictionary = LOADS[i]
	var size: Vector3 = one.size
	var body := StaticBody3D.new()
	body.name = "Load%d" % (i + 1)
	add_child(body)
	body.position = Vector3(one.at.x, 0, one.at.y)
	Blocks.add_shape(body, "Shape", size, Vector3(0, size.y / 2.0, 0))
	var made := BowlingAssembly.new()
	match i:
		0:
			made.lathe([Vector2(0.3, 0), Vector2(0.36, 0.03), Vector2(0.37, 0.08), Vector2(0.37, 0.5), Vector2(0.34, 0.56), Vector2(0.17, 0.62), Vector2(0.12, 0.68), Vector2(0.12, 0.71), Vector2(0.17, 0.75), Vector2(0.16, 0.8), Vector2(0, 0.8)], Vector3.ZERO, "#34373a r0.55 m0.45", Vector3.ZERO, 36)
			made.text("1 TON", 0.2, Vector3(0, 0.34, 0.374), "#d8cfa8 r0.7", "serif_bold")
			made.text("PROPERTY OF THE FRONT OFFICE", 0.034, Vector3(0, 0.17, 0.374), "#d8cfa8 r0.7", "sign")
			made.text("1 TON", 0.2, Vector3(0.374, 0.34, 0), "#d8cfa8 r0.7", "serif_bold", Vector3(0, 90, 0))
		1:
			made.box(Vector3(1.04, 0.84, 0.84), Vector3(0, 0.46, 0), "#a5814f r0.85")
			for y: float in [0.09, 0.45, 0.82]:
				made.box(Vector3(1.1, 0.1, 0.9), Vector3(0, y, 0), "#8b6a3e r0.85")
			for x: float in [-0.45, 0.45]:
				made.box(Vector3(0.1, 0.86, 0.91), Vector3(x, 0.45, 0), "#8b6a3e r0.85")
			for turn: float in [0.0, 90.0, 180.0]:
				var way := Basis(Vector3.UP, deg_to_rad(turn))
				var out := 0.425 if turn != 90.0 else 0.525
				made.text("LIGHT BULBS", 0.085, way * Vector3(0, 0.68, out), "#2a2118 r0.9", "bold", Vector3(0, turn, 0))
				made.text("100 W   5 GROSS", 0.05, way * Vector3(0, 0.25, out), "#2a2118 r0.9", "bold", Vector3(0, turn, 0))
		2:
			for z: float in [-0.4, 0.0, 0.4]:
				made.box(Vector3(1.0, 0.09, 0.1), Vector3(0, 0.045, z), "#8b6a3e r0.85")
			for x: int in 6:
				made.box(Vector3(0.14, 0.022, 1.0), Vector3(-0.43 + x * 0.172, 0.1, 0), "#a5814f r0.85")
			for k: int in 4:
				var at := Vector3(-0.24 + k % 2 * 0.48, 0.11, -0.24 + k / 2 * 0.48)
				made.lathe([Vector2(0.22, 0), Vector2(0.23, 0.01), Vector2(0.23, 0.28), Vector2(0.238, 0.29), Vector2(0.23, 0.3), Vector2(0.23, 0.72), Vector2(0.2, 0.74), Vector2(0, 0.735)], at, "#5a3626 r0.45 m0.2" if k != 2 else "#6b4631 r0.45 m0.2", Vector3.ZERO, 22)
				made.text("COFFEE", 0.09, at + Vector3(0, 0.5, 0.2325), "#e6dfc9 r0.8", "bold")
				made.text("COFFEE", 0.09, at + Vector3(0.2325, 0.5, 0), "#e6dfc9 r0.8", "bold", Vector3(0, 90, 0))
			made.box(Vector3(0.98, 0.02, 0.05), Vector3(0, 0.88, 0), LabHangarKit.STEEL)
			made.box(Vector3(0.05, 0.02, 0.98), Vector3(0, 0.89, 0), LabHangarKit.STEEL)
	made.tube([Vector3(-0.07, size.y - 0.02, 0), Vector3(-0.05, size.y + 0.1, 0), Vector3(0.05, size.y + 0.1, 0), Vector3(0.07, size.y - 0.02, 0)], 0.014, LabHangarKit.STEEL)
	if i == 2:
		for x: float in [-0.45, 0.45]:
			made.box(Vector3(0.012, 0.35, 0.012), Vector3(x * 0.5, 0.96, 0), LabHangarKit.STEEL, Vector3(0, 0, x * 130))
	part(made.build(), Vector3.ZERO, body)
	_loads.append(body)


## The box of buttons that hangs by the south wall.
func _build_pendant() -> void:
	const AT := Vector3(-5.2, 0, -2.42)
	var made := BowlingAssembly.new()
	made.box(Vector3(0.36, 0.5, 0.02), Vector3(0, 1.75, 0.055), LabHangarKit.SAND)
	made.box(Vector3(0.05, 0.05, 0.24), Vector3(0, 1.45, -0.05), LabHangarKit.STEEL)
	made.tube([Vector3(0, 6.1, 0.0), Vector3(0, 3.0, 0.02), Vector3(0.02, 1.7, -0.12), Vector3(0, 1.42, -0.14)], 0.012, LabHangarKit.RUBBER, 6)
	made.rounded(Vector3(0.12, 0.34, 0.09), 0.02, Vector3(0, 1.24, -0.14), LabHangarKit.YELLOW)
	for k: int in 6:
		made.cylinder(0.016, 0.012, Vector3(-0.024 + k % 2 * 0.048, 1.35 - k / 2 * 0.055, -0.19), LabHangarKit.DARK if k < 4 else LabHangarKit.STEEL, Vector3(90, 0, 0), 12)
	made.cylinder(0.022, 0.016, Vector3(0, 1.14, -0.19), LabHangarKit.MAGENTA, Vector3(90, 0, 0), 14)
	var box_here := pivot(AT)
	part(made.build(), Vector3.ZERO, box_here)
	LabHangarKit.faces(box_here, [["crane_plate", Vector2(0.3, 0.42), Vector3(0, 1.75, 0.043), Vector3(0, 180, 0)]])
	_station = station("Drive the crane", "[W] [A] [S] [D]  Travel      [Shift] up  [Ctrl] down      [Space]  Hook on or let go      [Esc]  Step back",
			Vector3(0.3, 0.5, 0.3), AT + Vector3(0, 1.28, -0.15), AT + Vector3(0, 1.6, -1.0), AT + Vector3(0, 1.3, 0))
	_station.rotation.y = PI
	_station.view.transform = _station.transform.affine_inverse() * Transform3D(Basis.looking_at(Vector3(0, -0.3, 1)), AT + Vector3(0, 1.6, -1.0))
	_station.began.connect(func() -> void: _spot.show())
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
