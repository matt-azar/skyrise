class_name PlantCrane
extends Prop
## The traveling crane over the generator hall, driven from this stand on the
## gallery. The player's body waits here while the view rides in the cab.
##
## Everything it can carry is built here too. Loads can only be set down on clear
## floor, away from the stairs, the engines and each other.

const RUN := Vector2(-7.0, 18.2) # How far the bridge goes, on the plan.
const REACH := Vector2(17.2, 31.6) # How far the trolley goes.
const TOP := 8.1 # The hook's highest point, over the floor of B5.
const BRIDGE := 9.35
const SPEED := Vector3(3.2, 1.6, 2.4)
const HOME := Vector3(12.0, 7.0, 25.8)
## Name, size, weight in tons, and where it starts on the plan.
const LOADS: Array[Array] = [
	["Crate", Vector3(1.3, 1.0, 1.0), 2, Vector2(10.4, 28.4)],
	["Spare rotor", Vector3(1.5, 1.1, 1.0), 5, Vector2(16.0, 28.4)],
	["Half a flywheel", Vector3(2.0, 1.15, 0.6), 7, Vector2(-6.6, 28.4)],
]
## Where the floor is taken, as rectangles on the plan. Loads stay out of these.
const TAKEN: Array[Rect2] = [
	Rect2(-9, 14, 7.5, 4.3), Rect2(-8, 18.4, 11.2, 6.7), Rect2(5.0, 18.4, 11.4, 6.7), Rect2(-4.2, 27.0, 11.0, 4.7), Rect2(-9, 24.8, 3.0, 2.2),
	Rect2(12.4, 30.9, 8, 4), Rect2(-12, 24.5, 3.5, 3.2), Rect2(3.2, 18.4, 1.8, 7.0),
]

var hook := HOME
var carried := -1

var _station: PropStation
var _bridge: Node3D
var _trolley: Node3D
var _cable: MeshInstance3D
var _block: Node3D
var _loads: Array[StaticBody3D] = []
var _motor: AudioStreamPlayer3D
var _velocity := Vector3.ZERO
var _origin: Vector3
var _basement: Basement
var _swing := Vector2.ZERO
var _swinging := Vector2.ZERO
var _shadow: MeshInstance3D


func _ready() -> void:
	remember()
	_basement = Basement.of(self)
	var hall := pivot(Vector3.ZERO)
	hall.name = "Hall"
	hall.top_level = true
	_origin = Vector3(0, (get_parent() as Node3D).global_position.y, 0) # The floor of B5, over the plan's origin.
	hall.global_transform = Transform3D(Basis.IDENTITY, _origin)
	_build_bridge(hall)
	for i: int in LOADS.size():
		_build_load(i, hall)
	_motor = loop("loop_plant_crane", Vector3.ZERO, -4.0, 40.0, _trolley)
	_shadow = part(Blocks.cylinder_mesh(Vector3(0.5, 0.004, 0.5), "#e8c15a r0.6 g0.8"), Vector3.ZERO, hall)
	_shadow.hide()
	_station = station("Drive the crane", "[W] [A] [S] [D]  Travel      [Shift] up  [Ctrl] down      [Space]  Hook on or let go      [Esc]  Step back", Vector3(0.7, 0.5, 0.5), Vector3(0, 1.15, 0.05), Vector3(0, 1.7, 0.8), Vector3(0, 1, 0))
	_station.began.connect(func() -> void: _shadow.show())
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
	_place()


func capture() -> Variant:
	var places := []
	for load_now: StaticBody3D in _loads:
		places.append([load_now.position.x, load_now.position.y, load_now.position.z])
	return {"hook": [hook.x, hook.y, hook.z], "carried": carried, "loads": places}


func restore(state: Variant) -> void:
	hook = Vector3(state.hook[0], state.hook[1], state.hook[2])
	carried = int(state.carried)
	for i: int in _loads.size():
		_loads[i].position = Vector3(state.loads[i][0], state.loads[i][1], state.loads[i][2])
		_set_solid(i, i != carried)
	_place()


func _build_bridge(hall: Node3D) -> void:
	_bridge = pivot(Vector3(0, BRIDGE, 23), hall)
	var made := BowlingAssembly.new()
	for x: float in [-0.75, 0.75]:
		made.box(Vector3(0.3, 0.8, 20.9), Vector3(x, 0.42, 0), "#a87a1e r0.45")
		made.box(Vector3(0.44, 0.05, 20.9), Vector3(x, 0.02, 0), "#8b6416 r0.45")
		made.box(Vector3(0.44, 0.05, 20.9), Vector3(x, 0.84, 0), "#8b6416 r0.45")
		for z: int in 14:
			made.box(Vector3(0.36, 0.72, 0.04), Vector3(x, 0.42, -9.75 + z * 1.5), "#8b6416 r0.45")
	for z: float in [-10.45, 10.45]:
		made.box(Vector3(2.6, 0.4, 0.34), Vector3(0, 0.2, z), "#23262a r0.5")
		for x: float in [-1.0, 1.0]:
			made.cylinder(0.2, 0.12, Vector3(x, 0.06, z), PlantKit.STEEL, Vector3(90, 0, 0))
	made.text("15 TONS", 0.42, Vector3(-0.915, 0.42, 0), "#1a1814 r0.6", "deco", Vector3(0, -90, 0))
	made.text("15 TONS", 0.42, Vector3(0.915, 0.42, 0), "#1a1814 r0.6", "deco", Vector3(0, 90, 0))
	part(made.build(), Vector3.ZERO, _bridge)
	_trolley = pivot(Vector3(0, 0.88, 0), _bridge)
	var car := BowlingAssembly.new()
	car.box(Vector3(2.0, 0.14, 1.5), Vector3(0, 0.12, 0), "#23262a r0.5")
	car.cylinder(0.26, 1.0, Vector3(0, 0.36, 0), PlantKit.STEEL, Vector3(0, 0, 90))
	car.box(Vector3(0.5, 0.4, 0.5), Vector3(0.6, 0.38, 0.4), "#1d4537 r0.4")
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.5, 0.5]:
			car.cylinder(0.12, 0.1, Vector3(x, 0.05, z), PlantKit.STEEL, Vector3(0, 0, 90))
	part(car.build(), Vector3.ZERO, _trolley)
	_cable = cylinder(0.025, 1.0, Vector3.ZERO, "#2a2c2c r0.5 m0.5", hall)
	_block = pivot(Vector3.ZERO, hall)
	var gear := BowlingAssembly.new()
	gear.box(Vector3(0.3, 0.4, 0.16), Vector3(0, 0.36, 0), "#a87a1e r0.45")
	gear.cylinder(0.16, 0.18, Vector3(0, 0.4, 0), PlantKit.STEEL, Vector3(90, 0, 0))
	gear.tube([Vector3(0, 0.18, 0), Vector3(0, 0.08, 0), Vector3(0.09, 0.02, 0), Vector3(0.09, -0.08, 0), Vector3(0, -0.13, 0), Vector3(-0.08, -0.07, 0)], 0.03, "#8a2d1c r0.4")
	part(gear.build(), Vector3.ZERO, _block)


func _build_load(i: int, hall: Node3D) -> void:
	var size: Vector3 = LOADS[i][1]
	var body := StaticBody3D.new()
	body.name = "Load%d" % (i + 1)
	hall.add_child(body)
	body.position = Vector3(LOADS[i][3].x, 0, LOADS[i][3].y)
	Blocks.add_shape(body, "Shape", size, Vector3(0, size.y / 2.0, 0))
	var made := BowlingAssembly.new()
	match i:
		0:
			made.box(Vector3(1.24, 0.9, 0.94), Vector3(0, 0.5, 0), "#7a5a34 r0.85")
			for y: float in [0.1, 0.5, 0.9]:
				made.box(Vector3(1.3, 0.12, 1.0), Vector3(0, y, 0), "#5f4425 r0.85")
			for x: float in [-0.5, 0.5]:
				made.box(Vector3(0.12, 0.96, 1.02), Vector3(x, 0.5, 0), "#5f4425 r0.85")
			made.text("ROOM 5-E", 0.14, Vector3(0, 0.3, 0.472), "#1a1410 r0.9", "bold")
			made.text("RETURN TO MAKER", 0.075, Vector3(0, 0.71, 0.472), "#8a2015 r0.9", "bold")
		1:
			for x: float in [-0.5, 0.5]:
				made.prism(PackedVector2Array([Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0.2, 0.36), Vector2(-0.2, 0.36)]), 0.1, Vector3(x, 0, 0), "#5b3a22 r0.7", Vector3(0, 90, 0))
			made.cylinder(0.42, 0.8, Vector3(0, 0.62, 0), "#2b2f31 r0.45 m0.5", Vector3(0, 0, 90))
			for k: int in 14:
				made.box(Vector3(0.82, 0.1, 0.09), Vector3(0, 0.62 + cos(TAU * k / 14.0) * 0.43, sin(TAU * k / 14.0) * 0.43), "#9a5a35 r0.35 m0.7", Vector3(rad_to_deg(TAU * k / 14.0), 0, 0))
			made.cylinder(0.12, 1.5, Vector3(0, 0.62, 0), PlantKit.STEEL, Vector3(0, 0, 90))
		2:
			var arc := PackedVector2Array()
			for k: int in 19:
				arc.append(Vector2(cos(PI * k / 18.0), sin(PI * k / 18.0)) * 1.0)
			for k: int in 19:
				arc.append(Vector2(cos(PI - PI * k / 18.0), sin(PI - PI * k / 18.0)) * 0.78)
			made.prism(arc, 0.4, Vector3(0, 0.14, 0), "#1a4234 r0.35")
			for a: float in [-50.0, 0.0, 50.0]:
				made.box(Vector3(0.14, 0.8, 0.16), Vector3(-sin(deg_to_rad(a)) * 0.42, 0.14 + cos(deg_to_rad(a)) * 0.42, 0), "#1a4234 r0.35", Vector3(0, 0, a))
			made.box(Vector3(2.0, 0.14, 0.6), Vector3(0, 0.07, 0), "#5b3a22 r0.7")
	made.tube([Vector3(-0.09, size.y, 0), Vector3(-0.06, size.y + 0.13, 0), Vector3(0.06, size.y + 0.13, 0), Vector3(0.09, size.y, 0)], 0.016, PlantKit.STEEL)
	part(made.build(), Vector3.ZERO, body)
	_loads.append(body)


## Which load hangs right under the hook, or -1.
func under_hook() -> int:
	for i: int in _loads.size():
		var gap := hook - _loads[i].position
		if Vector2(gap.x, gap.z).length() < 0.6 and absf(gap.y - _rest(i)) < 0.45:
			return i
	return -1


## Whether the carried load may stand where it is.
func is_clear(i: int, at: Vector2) -> bool:
	var size: Vector3 = LOADS[i][1]
	var mine := Rect2(at - Vector2(size.x, size.z) / 2.0, Vector2(size.x, size.z))
	for taken: Rect2 in TAKEN:
		if taken.intersects(mine):
			return false
	for other: int in _loads.size():
		if other != i and Rect2(Vector2(_loads[other].position.x, _loads[other].position.z), Vector2.ZERO).grow(1.9).has_point(at):
			return false
	return true


## The hook's height over a load's foot while they are joined.
func _rest(i: int) -> float:
	return float(LOADS[i][1].y) + 0.22


func _lowest() -> float:
	return _rest(carried) if carried >= 0 else 1.2


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		grab()


## Hooks a load, or lets it go once it stands on the floor.
func grab() -> void:
	if carried < 0:
		var found := under_hook()
		if found < 0:
			_station.say_hint("There is no load under the hook. Line up with the ring and lower to it.")
			sound("plant_chain", Vector3.UP, -14.0)
			return
		carried = found
		_set_solid(found, false)
		hook = _loads[found].position + Vector3.UP * _rest(found)
		Sounds.play(_trolley, "plant_clang", Vector3(0, -6, 0), -2.0)
		_station.say_hint("%s, %d tons. [Shift] Up" % [LOADS[found][0], LOADS[found][2]])
		return
	if hook.y > _lowest() + 0.12:
		_station.say_hint("Lower it to the floor first. [Ctrl] Down")
	elif not is_clear(carried, Vector2(hook.x, hook.z)):
		_station.say_hint("There is no room here. Keep the walks and engines clear.")
	else:
		var let_go := carried
		carried = -1
		_loads[let_go].position = Vector3(hook.x, 0, hook.z)
		_loads[let_go].rotation = Vector3.ZERO
		_set_solid(let_go, true)
		Sounds.play(_loads[let_go], "plant_land", Vector3.ZERO, 0.0)
		fact("plant_crane_moved")
		_station.say_hint("%s is down.      [Shift] Up      [Esc]  Step back" % LOADS[let_go][0])


## A hanging load blocks nobody. One on the floor does.
func _set_solid(i: int, now: bool) -> void:
	_loads[i].collision_layer = 1 if now else 0


func _on_finished() -> void:
	_velocity = Vector3.ZERO
	_shadow.hide()
	if carried >= 0 and hook.y < 3.6: # Nobody has to walk through a hanging load.
		create_tween().tween_method(func(y: float) -> void:
			if carried >= 0:
				hook.y = y
				_place(), hook.y, 4.6, 1.6)


func _process(delta: float) -> void:
	if not _station.in_use():
		if _motor.playing:
			_motor.stop()
		if _swing.length() + _swinging.length() > 0.001:
			_sway(delta)
			_place()
		return
	var wanted := Vector3.ZERO
	if _basement.power():
		# The view faces south, so right is west and forward is south.
		var stick := _station.stick()
		wanted = Vector3(-stick.x * SPEED.x, (Input.get_action_strength(&"sprint") - Input.get_action_strength(&"crouch")) * SPEED.y, -stick.y * SPEED.z)
	elif _station.stick() != Vector2.ZERO:
		_station.say_hint("The crane needs the power on.")
	var before := _velocity
	_velocity = _velocity.move_toward(wanted, delta * 5.0)
	_swinging += Vector2(before.x - _velocity.x, before.z - _velocity.z) * 0.12
	var next := hook + _velocity * delta
	next.x = clampf(next.x, RUN.x, RUN.y)
	next.z = clampf(next.z, REACH.x, REACH.y)
	next.y = clampf(next.y, _lowest(), TOP)
	if _blocked(next):
		if not _blocked(Vector3(next.x, hook.y, next.z)):
			next.y = hook.y
		else:
			next = Vector3(hook.x, maxf(next.y, hook.y), hook.z)
		_velocity *= 0.5
	hook = next
	_sway(delta)
	_place()
	var moving := _velocity.length() > 0.15
	if moving != _motor.playing:
		_motor.playing = moving
	_motor.pitch_scale = 0.7 + 0.12 * _velocity.length()
	_shadow.position = Vector3(hook.x, 0.02, hook.z)
	# From the operator's cab, hung under the bridge.
	var eye := _origin + Vector3(clampf(hook.x + 2.2, RUN.x, 19.0), 8.6, 14.9)
	var look := _origin + Vector3(hook.x, minf(hook.y, 3.0) * 0.6, hook.z)
	_station.aim(_station.view.global_transform.interpolate_with(Transform3D(Basis.looking_at(look - eye), eye), 1.0 - exp(-3.0 * delta)))


## Whether the hook or its load would be inside an engine. They stand up to 5.4 m high.
func _blocked(at: Vector3) -> bool:
	var foot := at.y - (_rest(carried) if carried >= 0 else 0.3)
	var around := 1.0 if carried >= 0 else 0.2
	for i: int in [1, 2]:
		if foot < 5.5 and TAKEN[i].grow(around - 0.6).has_point(Vector2(at.x, at.z)):
			return true
	if foot < 3.4 and TAKEN[3].grow(around - 0.6).has_point(Vector2(at.x, at.z)):
		return true
	if foot < 5.4 and (TAKEN[5].has_point(Vector2(at.x, at.z)) or TAKEN[0].has_point(Vector2(at.x, at.z))):
		return true
	return false


func _sway(delta: float) -> void:
	var long := maxf(BRIDGE - hook.y, 1.0)
	_swinging -= _swing * (9.8 / long) * delta
	_swinging *= exp(-0.7 * delta)
	_swing = (_swing + _swinging * delta).limit_length(0.35)


func _place() -> void:
	_bridge.position.x = hook.x
	_trolley.position.z = hook.z - 23.0
	var top := Vector3(hook.x, BRIDGE + 1.1, hook.z)
	var foot := hook + Vector3(_swing.x, 0, _swing.y) * maxf(BRIDGE - hook.y, 0.0) * 0.4
	_block.position = foot
	var long := top.distance_to(foot + Vector3.UP * 0.5)
	_cable.scale = Vector3(1, long, 1)
	_cable.position = (top + foot + Vector3.UP * 0.5) / 2.0
	_cable.quaternion = Quaternion(Vector3.UP, (top - foot).normalized())
	if carried >= 0:
		_loads[carried].position = foot - Vector3.UP * _rest(carried)
