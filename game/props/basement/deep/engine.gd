class_name DeepEngine
extends Prop
## The beam engine. Shovel coal, light the fire, wait for steam, open the valve and
## it runs, lifting water into the canals. It stays running until the valve is shut.
## The origin is on the floor under the middle of the beam, which lies along z.

const STEAM_SECONDS := 9.0
const FULL_SPEED := 1.35 # Radians each second.
const HIGH := 4.5 # The beam's pivot.
const ARM := 2.7
const CRANK := 0.72
const WHEEL := Vector3(1.15, 1.75, 2.7)
const IRON := "#20302a r0.45 m0.4"
const STEEL := "#8f9490 r0.3 m0.9"

var coal := 0
var burning := false
var steam := 0.0
var open := false
var turning := 0.0 # Speed.

var _angle := 0.4
var _beam: Node3D
var _wheel: Node3D
var _rods: Array[Node3D] = []
var _valve: Node3D
var _needle: Node3D
var _fire: MeshInstance3D
var _glow: OmniLight3D
var _fire_handle: Interactable
var _valve_handle: Interactable
var _roar: AudioStreamPlayer3D
var _run: AudioStreamPlayer3D
var _last := 0.0
var _coals: Array[MeshInstance3D] = []
var _steam_told := false


func _ready() -> void:
	remember()
	_build_house()
	_build_moving()
	_build_boiler()
	_run = loop("loop_deep_engine", Vector3(0, 1.5, 0), -4.0, 34.0)
	Blocks.light_from_probes(self)
	_show()


func _build_house() -> void:
	Blocks.add_box(self, "Plinth", Vector3(3.0, 0.4, 7.4), Vector3(0.2, 0.2, 0.2), "deep_ashlar")
	for side: float in [-1.0, 1.0]: # Fluted columns and the entablature.
		for z: float in [-0.7, 0.7]:
			lathe([Vector2(0.24, 0), Vector2(0.24, 0.12), Vector2(0.17, 0.2), Vector2(0.14, 3.6), Vector2(0.22, 3.78), Vector2(0.22, 3.9)] as Array[Vector2], Vector3(side * 0.75, 0.4, z), IRON)
		box(Vector3(0.36, 0.2, 2.3), Vector3(side * 0.75, 4.3, 0), IRON)
		box(Vector3(0.16, 0.34, 0.5), Vector3(side * 0.45, 4.45, 0), IRON)
	Blocks.add_shape(self, "Columns", Vector3(2.0, 3.9, 2.0), Vector3(0, 2.3, 0))
	# The steam cylinder, and the pump over its well.
	lathe([Vector2(0.62, 0), Vector2(0.62, 0.1), Vector2(0.5, 0.12), Vector2(0.5, 1.7), Vector2(0.62, 1.72), Vector2(0.62, 1.84), Vector2(0.12, 1.9), Vector2(0.12, 2.02), Vector2(0, 2.02)] as Array[Vector2], Vector3(0, 0.4, -ARM), IRON)
	for y: float in [0.7, 1.2, 1.75]:
		lathe([Vector2(0.505, 0), Vector2(0.52, 0.02), Vector2(0.505, 0.04)] as Array[Vector2], Vector3(0, y, -ARM), "#8a7547 r0.36 m0.75")
	lathe([Vector2(0.4, 0), Vector2(0.4, 0.9), Vector2(0.46, 0.92), Vector2(0.46, 1.0), Vector2(0.3, 1.0), Vector2(0.3, 0.8), Vector2(0, 0.8)] as Array[Vector2], Vector3(0, 0.4, 1.35), IRON)
	Blocks.add_shape(self, "Cylinder", Vector3(1.2, 2.0, 1.2), Vector3(0, 1.4, -ARM))
	# Crank bearings.
	for x: float in [0.62, 1.55]:
		box(Vector3(0.3, 1.2, 0.5), Vector3(x, 1.0, WHEEL.z), IRON)
	Blocks.add_shape(self, "Crank", Vector3(1.6, 3.4, 3.4), Vector3(1.0, 1.7, WHEEL.z))
	# A rail to keep sleeves out of the wheel.
	for z: float in [-3.6, 0.0, 4.6]:
		cylinder(0.025, 0.9, Vector3(2.05, 0.45, z), "#8a7547 r0.36 m0.75")
	for y: float in [0.5, 0.9]:
		tube([Vector3(2.05, y, -3.6), Vector3(2.05, y, 4.6)] as Array[Vector3], 0.018, "#8a7547 r0.36 m0.75")
	Blocks.add_shape(self, "Rail", Vector3(0.06, 1.0, 8.2), Vector3(2.05, 0.5, 0.5))
	words("HALE & DAUGHTER  1843", 0.13, Vector3(0.94, 4.3, 0), Color("c9b27a"), "serif_bold").rotation.y = PI / 2.0


func _build_moving() -> void:
	_beam = pivot(Vector3(0, HIGH, 0))
	var outline := PackedVector2Array([Vector2(-ARM - 0.2, -0.1), Vector2(-ARM - 0.2, 0.12), Vector2(-0.5, 0.42), Vector2(0.5, 0.42), Vector2(ARM + 0.2, 0.12), Vector2(ARM + 0.2, -0.1), Vector2(0.5, -0.4), Vector2(-0.5, -0.4)])
	var web := part(Shapes.prism(outline, 0.09, Blocks.material(IRON)), Vector3.ZERO, _beam)
	web.rotation.y = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.06, 0.1, -ARM - 0.2), Vector3(side * 0.06, 0.4, -0.5), Vector3(side * 0.06, 0.4, 0.5), Vector3(side * 0.06, 0.1, ARM + 0.2)] as Array[Vector3], 0.035, IRON, _beam)
	var axle := cylinder(0.09, 1.3, Vector3.ZERO, STEEL, _beam)
	axle.rotation.z = PI / 2.0
	for z: float in [-ARM, 1.35, ARM]:
		cylinder(0.05, 0.4, Vector3(0, 0, z), "#8a7547 r0.36 m0.75", _beam).rotation.z = PI / 2.0
	for i: int in 3: # Piston, pump and connecting rods.
		_rods.append(pivot(Vector3.ZERO))
	cylinder(0.045, 2.6, Vector3(0, -1.3, 0), STEEL, _rods[0])
	cylinder(0.05, 3.2, Vector3(0, -1.6, 0), STEEL, _rods[1])
	cylinder(0.06, 1.0, Vector3(0, -0.5, 0), IRON, _rods[2])
	_wheel = pivot(WHEEL)
	var rim: Array[Vector3] = []
	for i: int in 49:
		rim.append(Vector3(0, cos(i * TAU / 48.0), sin(i * TAU / 48.0)) * 1.5)
	for x: float in [-0.08, 0.0, 0.08]:
		tube(rim, 0.075, IRON, _wheel)
	for i: int in 3:
		var spoke := box(Vector3(0.09, 2.9, 0.12), Vector3.ZERO, IRON, _wheel)
		spoke.rotation.x = i * PI / 3.0
	cylinder(0.09, 1.3, Vector3(-0.35, 0, 0), STEEL, _wheel).rotation.z = PI / 2.0
	box(Vector3(0.14, CRANK + 0.3, 0.26), Vector3(-0.95, CRANK / 2.0, 0), STEEL, _wheel)
	cylinder(0.07, 0.4, Vector3(-1.1, CRANK, 0), "#8a7547 r0.36 m0.75", _wheel).rotation.z = PI / 2.0


func _build_boiler() -> void:
	# Brick, with an iron front that faces +X. It stands west of the engine.
	var at := Vector3(-4.6, 0, -1.2)
	Blocks.add_box(self, "Setting", Vector3(3.2, 1.9, 2.6), at + Vector3(0, 0.95, 0), "deep_brick")
	var drum := cylinder(1.05, 3.5, at + Vector3(0.1, 1.95, 0), "#2b2521 r0.6 m0.5")
	drum.rotation.z = PI / 2.0
	for x: float in [-1.2, 0.0, 1.2]:
		var band := cylinder(1.07, 0.09, at + Vector3(0.1 + x, 1.95, 0), "#4a3b30 r0.6 m0.5")
		band.rotation.z = PI / 2.0
	var front := at + Vector3(1.62, 0, 0)
	box(Vector3(0.06, 1.75, 2.2), front + Vector3(0, 0.9, 0), "#1c1f20 r0.55 m0.6")
	tube([at + Vector3(0.6, 2.9, 0), at + Vector3(0.6, 3.6, 0), at + Vector3(2.4, 3.6, 0), Vector3(-0.9, 3.6, -ARM), Vector3(-0.55, 2.0, -ARM)] as Array[Vector3], 0.07, "#6a3a24 r0.35 m0.8")
	tube([at + Vector3(-1.2, 2.8, 0), at + Vector3(-1.2, 7.8, 0)] as Array[Vector3], 0.26, "#2b2521 r0.7 m0.4")
	# The fire hole.
	box(Vector3(0.05, 0.62, 0.8), front + Vector3(0.03, 0.85, 0), "#0a0807 r0.9")
	var ring := box(Vector3(0.08, 0.08, 0.95), front + Vector3(0.04, 1.2, 0), "#3a2c25 r0.6 m0.5")
	ring.name = "Lintel"
	box(Vector3(0.3, 0.05, 0.95), front + Vector3(0.14, 0.5, 0), "#3a2c25 r0.6 m0.5")
	var leaf := pivot(front + Vector3(0.06, 0.85, 0.46))
	leaf.rotation.y = -0.5
	box(Vector3(0.05, 0.64, 0.8), Vector3(0, 0, 0.42), "#2a2320 r0.6 m0.5", leaf)
	for i: int in 7:
		var lump := ball(0.09 + (i % 3) * 0.02, front + Vector3(0.05, 0.6 + (i % 2) * 0.08, -0.3 + i * 0.1), "#15120f r0.7")
		_coals.append(lump)
	_fire = part(Shapes.sphere(Vector3(0.1, 0.42, 0.66), Blocks.material("#ff7a2a r1 g4"), 14), front + Vector3(0.03, 0.8, 0))
	_glow = lamp(front + Vector3(0.7, 0.9, 0), Color("ff8a3c"), 2.4, 8.0)
	_roar = loop("loop_fire", front + Vector3(0, 0.8, 0), -6.0, 14.0)
	_fire_handle = handle("", Vector3(0.35, 1.0, 1.1), front + Vector3(0.15, 0.85, 0), _on_fire)
	# Coal beside it.
	for i: int in 26:
		var turn := i * 2.4
		var out := sqrt(i / 26.0) * 0.8
		ball(0.17 - out * 0.06, front + Vector3(0.75 + cos(turn) * out * 0.6, 0.32 * (1.0 - out), 1.95 + sin(turn) * out), "#15120f r0.55")
	handle("Shovel some coal", Vector3(1.2, 0.6, 1.5), front + Vector3(0.75, 0.3, 1.95), _on_coal)
	# Gauge, and the valve on the pipe down to the cylinder.
	var gauge := pivot(Vector3(1.0, 1.62, -ARM + 0.15))
	gauge.rotation.y = PI / 2.0
	tube([Vector3(0, -0.5, -0.05), Vector3(0, -0.16, -0.05), Vector3(0, -0.12, -0.02)] as Array[Vector3], 0.02, "#8a7547 r0.36 m0.75", gauge)
	var dial := cylinder(0.17, 0.05, Vector3.ZERO, "#8a7547 r0.36 m0.75", gauge)
	dial.rotation.x = PI / 2.0
	var face := cylinder(0.15, 0.052, Vector3(0, 0, 0.002), "#e9e2cc r0.5", gauge)
	face.rotation.x = PI / 2.0
	for i: int in 9:
		var turn := deg_to_rad(120.0 - i * 30.0)
		box(Vector3(0.006, 0.028, 0.002), Vector3(sin(-turn) * 0.125, cos(turn) * 0.125, 0.029), "#2a2622 r0.7" if i < 6 else "#a03028 r0.6", gauge).rotation.z = turn
	words("LBS", 0.026, Vector3(0, -0.06, 0.03), Color("2a2622"), "serif_bold", gauge)
	_needle = pivot(Vector3(0, 0, 0.032), gauge)
	box(Vector3(0.007, 0.12, 0.002), Vector3(0, 0.05, 0), "#1a1a1a r0.5", _needle)
	_valve = pivot(Vector3(1.05, 1.25, -ARM - 0.35))
	var rim: Array[Vector3] = []
	for i: int in 21:
		rim.append(Vector3(0, cos(i * TAU / 20.0), sin(i * TAU / 20.0)) * 0.2)
	tube(rim, 0.016, "#8f2f22 r0.45 m0.3", _valve)
	for i: int in 2:
		box(Vector3(0.018, 0.38, 0.022), Vector3.ZERO, "#8f2f22 r0.45 m0.3", _valve).rotation.x = i * PI / 2.0
	tube([Vector3(1.05, 1.25, -ARM - 0.35), Vector3(0.45, 1.25, -ARM - 0.25)] as Array[Vector3], 0.022, STEEL)
	_valve_handle = handle("", Vector3(0.3, 0.6, 0.6), Vector3(1.1, 1.25, -ARM - 0.35), _on_valve)


func _on_coal(_player: Player) -> void:
	if coal >= 3:
		Captions.say(self, "The firebox is full.")
		return
	coal += 1
	sound("deep_coal", Vector3(-2.2, 0.8, 0), -4.0, randf_range(0.9, 1.1))
	if coal == 3 and not burning:
		Captions.say(self, "The firebox is full. Light it with a match.")
	_show()


func _on_fire(_player: Player) -> void:
	if burning:
		Captions.say(self, "The fire is burning well." if steam > 0.7 else "The needle is moving.")
	elif coal < 3:
		Captions.say(self, "The grate needs three shovels of coal.")
	elif DeepMatches.ready(self):
		burning = true
		fact("beam_engine_fire")
		Captions.say(self, "The fire is lit. It needs time to raise steam.")
		_show()


func _on_valve(_player: Player) -> void:
	create_tween().tween_property(_valve, ^"rotation:x", _valve.rotation.x + (TAU if not open else -TAU), 1.0)
	sound("deep_squeak", _valve.position, -10.0)
	if not open and steam < 0.6:
		Captions.say(self, "There is no steam yet.")
		return
	open = not open
	if open:
		sound("deep_steam", Vector3(0, 2.2, -ARM), -4.0)
		fact("beam_engine")
	DeepWaters.of(self).note("engine", open)
	_show()


func _show() -> void:
	for i: int in _coals.size():
		_coals[i].visible = i < coal * 3 - 1
	_fire.visible = burning
	_glow.visible = burning
	if burning != _roar.playing:
		_roar.playing = burning
	_fire_handle.prompt = "Look at the fire" if burning else ("Light the fire" if coal >= 3 else "Look in the firebox")
	_valve_handle.prompt = "Shut the steam valve" if open else "Open the steam valve"
	var waters := DeepWaters.of(self)
	if waters.engine_running != open:
		waters.engine_running = open
		waters.changed.emit(&"engine")
	_pose()


func _process(delta: float) -> void:
	if not burning and turning < 0.001:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if burning:
		steam = move_toward(steam, 1.0 if not open else 0.85, delta / STEAM_SECONDS)
		if steam > 0.6 and not open and not _steam_told:
			_steam_told = true
			if player != null and player.global_position.distance_to(global_position) < 14.0:
				Captions.say(self, "There is steam. The valve is by the big cylinder.")
	turning = move_toward(turning, FULL_SPEED if open else 0.0, delta * 0.22)
	if turning < 0.001:
		_run.stop()
	elif not _run.playing:
		_run.play()
	if player == null or player.global_position.distance_squared_to(global_position) > 3600.0:
		return
	_angle = fposmod(_angle + turning * delta, TAU)
	_run.pitch_scale = clampf(turning / FULL_SPEED, 0.2, 1.0)
	_glow.light_energy = 2.4 + sin(Time.get_ticks_msec() * 0.013) * 0.25 + sin(Time.get_ticks_msec() * 0.031) * 0.2
	_fire.scale.y = 0.9 + sin(Time.get_ticks_msec() * 0.017) * 0.12
	if absf(_angle - _last) > PI: # Once around: the pump lifts.
		sound("deep_pump", Vector3(0, 0.6, 1.35), -8.0)
	_last = _angle
	_pose()


## Sets every part from the wheel's angle.
func _pose() -> void:
	_needle.rotation.z = deg_to_rad(120.0 - 240.0 * steam * 0.72)
	_wheel.rotation.x = _angle
	var pin := Vector3(0, WHEEL.y + cos(_angle) * CRANK, WHEEL.z + sin(_angle) * CRANK)
	var tilt := asin(clampf(cos(_angle) * CRANK / ARM, -1.0, 1.0))
	_beam.rotation.x = -tilt
	var ends: Array[Vector3] = [_beam.transform * Vector3(0, 0, -ARM), _beam.transform * Vector3(0, 0, 1.35), _beam.transform * Vector3(0, 0, ARM)]
	_rods[0].position = Vector3(0, ends[0].y, -ARM)
	_rods[1].position = Vector3(0, ends[1].y, 1.35)
	var way := pin - ends[2]
	_rods[2].position = ends[2]
	_rods[2].transform.basis = Basis(Vector3.RIGHT, atan2(-way.z, -way.y)) * Basis.from_scale(Vector3(1, way.length(), 1))


func capture() -> Dictionary:
	return {"coal": coal, "burning": burning, "steam": steam, "open": open}


func restore(state: Dictionary) -> void:
	coal = int(state.coal)
	burning = state.burning
	steam = state.steam
	open = state.open
	turning = FULL_SPEED if open else 0.0
	_show()
