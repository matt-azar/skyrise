extends Prop
## The valve board. Three wheels, three gauges and the wave machine's breaker.
## Each main hums, and hums true when its needle is in the green. Bring all
## three there and the room holds a chord.

const GAUGE := preload("res://game/props/aquarium/keepers_gauge.gdshader")
const COLUMNS: Array[float] = [-1.18, -0.42, 0.34]
const NAMES: Array[String] = ["SEA", "FRESH", "RETURN"]
const COLORS: Array[String] = ["#285f8c r0.32", "#3c7443 r0.32", "#8a2f22 r0.38"]
const GAUGE_Y := 1.72
const WHEEL_Y := 0.98
const WHEEL_Z := 0.4
const BREAKER := Vector3(1.18, 1.05, 0.21)
const GOOD := Vector2(0.52, 0.64)
const SWEEP := 2.356
## How far a wheel turns from shut to open, in turns.
const TRAVEL := 2.5
## A major chord on the note the mains hum.
const CHORD: Array[float] = [1.0, 1.25, 1.5]
## How much a valve moves its neighbors' gauges.
const LEAK := 0.12

## How far each valve is open, 0 to 1. The ladder knocked them.
var valves: Array[float] = [0.06, 0.85, 0.29]
var waves_on := true
var solved := false

var _station: PropStation
var _wheels: Array[Node3D] = []
var _needles: Array[Node3D] = []
var _shown: Array[float] = [0.12, 0.77, 0.31]
var _hums: Array[AudioStreamPlayer3D] = []
var _low: AudioStreamPlayer3D
var _lever: Node3D
var _lamps: Array[MeshInstance3D] = []
var _chosen := 0
var _dragging := false
var _drag_angle := 0.0
var _creak := 0.0
var _waves_lamp: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in 3:
		_make_column(i)
	_make_breaker()
	words("MAINS", 0.07, Vector3(-0.42, 2.19, 0.083), Color("e6c98a"), "sign")
	_low = loop("loop_aquarium_hum", Vector3(-0.4, 0.5, 0.2), -80.0, 14.0)
	_low.pitch_scale = 0.5
	_station = station("Work the valves", "", Vector3(2.1, 1.3, 0.2), Vector3(-0.42, 1.3, 0.42), Vector3(-0.42, 1.4, 1.42), Vector3(-0.42, 1.37, 0.0))
	_station.name = "Valves"
	_station.wants_mouse = true
	_station.pressed.connect(_on_input)
	_station.began.connect(_say_hint)
	_station.finished.connect(func() -> void: _dragging = false)
	for i: int in 3:
		_shown[i] = pressure(i)
	_apply_waves(true)
	_show(0.0)


func _make_column(i: int) -> void:
	var x := COLUMNS[i]
	var face := QuadMesh.new()
	face.size = Vector2.ONE * 0.4
	var paint := ShaderMaterial.new()
	paint.shader = GAUGE
	paint.set_shader_parameter(&"good", GOOD)
	face.material = paint
	part(face, Vector3(x, GAUGE_Y, 0.112))
	for tens: int in 6:
		var angle := lerpf(-SWEEP, SWEEP, tens / 5.0)
		words(str(tens * 20), 0.034, Vector3(x + sin(angle) * 0.115, GAUGE_Y + cos(angle) * 0.115, 0.1135), Color("1b1c1e"), "serif_bold").visibility_range_end = 6.0
	var needle := pivot(Vector3(x, GAUGE_Y, 0.12))
	part(KeepersKit.join([
		[Shapes.prism(PackedVector2Array([Vector2(-0.006, -0.05), Vector2(0.006, -0.05), Vector2(0.0015, 0.17), Vector2(-0.0015, 0.17)]), 0.002, Blocks.material("#14100c r0.4")), Vector3.ZERO],
		[KeepersKit.lathe([Vector2(0, 0.008), Vector2(0.012, 0.006), Vector2(0.016, 0)], "aq_brass", 18), KeepersKit.turned(Vector3(90, 0, 0))],
	]), Vector3.ZERO, needle)
	_needles.append(needle)
	words(NAMES[i], 0.045, Vector3(x, 2.055, 0.09), Color("2a2418"), "sign")
	var wheel := pivot(Vector3(x, WHEEL_Y, WHEEL_Z))
	var rim: Array[Vector3] = []
	for step: int in 23:
		rim.append(Vector3(cos(TAU * step / 22.0), sin(TAU * step / 22.0), 0) * 0.17)
	var parts: Array[Array] = [
		[KeepersKit.tube(rim, 0.017, COLORS[i], 8), Vector3.ZERO],
		[KeepersKit.lathe([Vector2(0, -0.03), Vector2(0.034, -0.03), Vector2(0.034, 0.012), Vector2(0.02, 0.022), Vector2(0, 0.024)], "aq_brass", 20), KeepersKit.turned(Vector3(90, 0, 0))],
	]
	for spoke: int in 5:
		var way := Vector3(cos(TAU * spoke / 5.0), sin(TAU * spoke / 5.0), 0)
		parts.append([KeepersKit.tube([way * 0.02, way * 0.1 + Vector3(0, 0, -0.012), way * 0.168], 0.0105, COLORS[i], 6), Vector3.ZERO])
		parts.append([Shapes.sphere(Vector3.ONE * 0.042, Blocks.material(COLORS[i]), 8), way * 0.17])
	part(KeepersKit.join(parts), Vector3.ZERO, wheel)
	_wheels.append(wheel)
	_lamps.append(part(Shapes.sphere(Vector3.ONE * 0.04, Blocks.material("#12301c r0.2"), 12), Vector3(x + 0.215, 1.94, 0.09)))
	var hum := loop("loop_aquarium_hum", Vector3(x, 1.2, 0.2), -20.0, 12.0)
	hum.autoplay = true
	_hums.append(hum)


func _make_breaker() -> void:
	words("WAVE MACHINE", 0.046, Vector3(1.18, 1.84, 0.1795), Color("2a2418"), "sign")
	words("ON", 0.04, Vector3(1.0, 1.48, 0.1815), Color("20262a"), "sign")
	words("OFF", 0.04, Vector3(1.0, 1.02, 0.1815), Color("20262a"), "sign")
	_lever = pivot(BREAKER)
	var parts: Array[Array] = [[Blocks.rounded_mesh(Vector3(0.28, 0.035, 0.03), 0.01, "#17191a r0.35"), Vector3(0, 0.3, 0.02)],
			[KeepersKit.lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.018, 0.05), Vector2(0.02, 0.11), Vector2(0.012, 0.13), Vector2(0, 0.132)], "#17191a r0.25", 16), KeepersKit.turned(Vector3(70, 0, 0), Vector3(0, 0.3, 0.03))]]
	for x: float in [-0.11, 0.0, 0.11]:
		parts.append([Blocks.rounded_mesh(Vector3(0.022, 0.42, 0.012), 0.003, "#b87333 r0.3 m0.9"), Vector3(x, 0.2, 0)])
	part(KeepersKit.join(parts), Vector3.ZERO, _lever)
	_waves_lamp = part(Shapes.sphere(Vector3.ONE * 0.04, Blocks.material("#ffd27a g2"), 12), Vector3(1.18, 1.68, 0.18))
	var use := handle("Stop the wave machine", Vector3(0.6, 1.1, 0.3), Vector3(1.18, 1.4, 0.26), func(_player: Player) -> void: set_waves(not waves_on))
	use.name = "Breaker"


# --- The mains ---

## What a gauge reads, 0 to 1. Every valve takes a little from the others.
func pressure(which: int) -> float:
	var others := (valves[0] + valves[1] + valves[2] - valves[which]) / 2.0
	return clampf(valves[which] + (others - valves[which]) * LEAK, 0.0, 1.0)


func is_good(which: int) -> bool:
	var now := pressure(which)
	return now >= GOOD.x and now <= GOOD.y


func turn(which: int, amount: float) -> void:
	var before := valves[which]
	valves[which] = clampf(before + amount / TRAVEL, 0.0, 1.0)
	_creak -= absf(valves[which] - before) * TRAVEL
	if _creak <= 0.0 and before != valves[which]:
		_creak = 0.16
		sound("aquarium_valve", Vector3(COLUMNS[which], WHEEL_Y, 0.3), -14.0, randf_range(0.8, 1.0))
	var now := is_good(0) and is_good(1) and is_good(2)
	if now and not solved:
		_celebrate()
	elif not now and solved:
		solved = false
		_low.stop()
		_tell_pumps()


func _celebrate() -> void:
	solved = true
	sound("aquarium_chord", Vector3(-0.42, 1.4, 0.3), -3.0)
	_low.play()
	_tell_pumps()
	fact("aquarium_mains_steady")
	_say_hint()
	await get_tree().create_timer(2.6, false).timeout
	if solved:
		Captions.say(self, "All three in the green. Far below, something joins in, an octave down.")


func _tell_pumps() -> void:
	for pump: Node in get_tree().get_nodes_in_group(&"aq_pumps"):
		pump.set(&"steady", solved)


func _process(delta: float) -> void:
	if KeepersKit.near(self, 13.0):
		_show(delta)


func _show(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i: int in 3:
		var wanted := pressure(i)
		_shown[i] = wanted if delta == 0.0 else lerpf(_shown[i], wanted, 1.0 - exp(-3.0 * delta))
		var good := is_good(i)
		# A main that is off its note shivers.
		var shake := 0.0 if good else 0.007 * sin(time * 23.0 + i) + 0.005 * sin(time * 37.0)
		_needles[i].rotation.z = -lerpf(-SWEEP, SWEEP, clampf(_shown[i] + shake, 0.0, 1.0))
		_wheels[i].rotation.z = -valves[i] * TRAVEL * TAU
		var off := _shown[i] - (GOOD.x + GOOD.y) / 2.0
		_hums[i].pitch_scale = CHORD[i] if good else CHORD[i] * pow(2.0, clampf(off, -0.6, 0.6) * 0.9)
		_hums[i].volume_db = -19.0 if solved else -22.0
		_lamps[i].mesh.surface_set_material(0, Blocks.material("#5cff8a g2.4" if good else "#12301c r0.2"))
	if _low.playing:
		_low.volume_db = move_toward(_low.volume_db, -16.0, delta * 25.0)


# --- Using it ---

func _say_hint() -> void:
	_station.say_hint("All steady" if solved else "Drag a wheel, or [1] [2] [3] and [A] [D]      Keep the needles in the green")


func _on_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and Captions.picked(event) in [0, 1, 2]:
		_chosen = Captions.picked(event)
		sound("click", Vector3(COLUMNS[_chosen], WHEEL_Y, 0.4), -12.0)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var under := _wheel_at(button.position)
		if button.pressed and under >= 0:
			_chosen = under
			if button.button_index == MOUSE_BUTTON_WHEEL_UP:
				turn(_chosen, 0.05)
			elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				turn(_chosen, -0.05)
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed and under >= 0
			_drag_angle = _angle_of(button.position)
	elif event is InputEventMouseMotion and _dragging:
		var angle := _angle_of((event as InputEventMouseMotion).position)
		turn(_chosen, -angle_difference(_drag_angle, angle) / TAU)
		_drag_angle = angle


func _physics_process(delta: float) -> void:
	if _station != null and _station.in_use():
		var push := _station.stick().x
		if push != 0.0:
			turn(_chosen, push * delta * 0.4)


func _on_plane(at: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.z.normalized(), to_global(Vector3(0, 0, WHEEL_Z)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	return to_local(hit) if hit != null else Vector3.INF


func _wheel_at(at: Vector2) -> int:
	var here := _on_plane(at)
	for i: int in 3:
		if Vector2(here.x - COLUMNS[i], here.y - WHEEL_Y).length() < 0.26:
			return i
	return -1


func _angle_of(at: Vector2) -> float:
	var here := _on_plane(at)
	return Vector2(here.x - COLUMNS[_chosen], here.y - WHEEL_Y).angle()


# --- The wave machine ---

func set_waves(on: bool) -> void:
	waves_on = on
	sound("breaker", BREAKER, 0.0, 0.8)
	_apply_waves(false)
	Captions.say(self, "The water starts to move again." if on else "Everywhere in the building, the water goes still.")
	fact("aquarium_waves_" + ("on" if on else "off"))


func _apply_waves(instant: bool) -> void:
	var angle := -0.06 if waves_on else 1.15
	if instant:
		_lever.rotation.x = angle
	else:
		create_tween().tween_property(_lever, "rotation:x", angle, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	(find_child("Breaker", false, false) as Interactable).prompt = "Stop the wave machine" if waves_on else "Start the wave machine"
	_waves_lamp.mesh.surface_set_material(0, Blocks.material("#ffd27a g2" if waves_on else "#33240f r0.3"))
	for tank: Tank in Tank.all(self):
		tank.set_waves(waves_on, instant)
	for pump: Node in get_tree().get_nodes_in_group(&"aq_pumps"):
		if bool(pump.get(&"waves")):
			pump.call(&"set_running", waves_on, instant)


func capture() -> Variant:
	return {"valves": valves, "waves": waves_on}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	for i: int in 3:
		valves[i] = float((saved.get("valves", valves) as Array)[i])
		_shown[i] = pressure(i)
	waves_on = bool(saved.get("waves", true))
	_apply_waves(true)
	solved = is_good(0) and is_good(1) and is_good(2)
	if solved:
		_low.play()
	_tell_pumps()
