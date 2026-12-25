class_name HospitalSurgeryLamp
extends Prop
## The great operating lamp. It hangs from the ceiling on a long arm that swings between
## the two tables, tips to aim, dims, and is switched by its own handle or the switch on
## the partition. Eight lenses light up round a mirror, and one spotlight does the lighting. The origin
## is on the floor under its mounting.

const TOP := 3.5
const ARM := 1.8
const HIGH := 2.32 ## Of the dome's joint.
const PATIENT := PI / 2.0 ## The arm's turn over Mr. Pemberton, and minus this over the table.

var on := true
var bright := 0.75
var turn := PATIENT
var tilt := Vector2.ZERO

var _arm: Node3D
var _dome: Node3D
var _light: SpotLight3D
var _lenses: MeshInstance3D
var _station: PropStation
var _swing: Interactable
var _switch: Interactable
var _moth: Node3D
var _hub: MeshInstance3D
var _goal := PATIENT
var _time := 0.0


func _ready() -> void:
	cylinder(0.16, 0.05, Vector3(0, TOP - 0.025, 0), HospitalSurgery.ENAMEL)
	cylinder(0.045, 0.62, Vector3(0, TOP - 0.34, 0), HospitalSurgery.STEEL)
	_arm = pivot(Vector3(0, TOP - 0.62, 0))
	var still := pivot(Vector3.ZERO, _arm)
	cylinder(0.075, 0.11, Vector3.ZERO, HospitalSurgery.ENAMEL, still)
	HospitalSurgery.bar(still, [Vector3(0, 0, 0.42), Vector3(0, 0, -ARM + 0.06)], 0.026, HospitalSurgery.ENAMEL, 14)
	HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.2, 0.24, 0.2), HospitalSurgery.ENAMEL), Vector3(0, 0, 0.46), Vector3(PI / 2, 0, 0)) # Counterweight
	HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.205, 0.02, 0.205), HospitalSurgery.COBALT), Vector3(0, 0, 0.46), Vector3(PI / 2, 0, 0))
	HospitalSurgery.bar(still, [Vector3(0, 0, -ARM + 0.08), Vector3(0, -0.03, -ARM + 0.01), Vector3(0, -0.1, -ARM), Vector3(0, HIGH + 0.24 - _arm.position.y, -ARM)], 0.024, HospitalSurgery.STEEL, 14)
	HospitalSurgery.weld(still)
	_dome = pivot(Vector3(0, HIGH - _arm.position.y, -ARM), _arm)
	_make_dome()
	_light = SpotLight3D.new()
	_light.rotation.x = -PI / 2
	_light.position.y = 0.02
	_light.light_color = Color("fff2d8")
	_light.spot_range = 5.0
	_light.spot_angle = 40.0
	_light.spot_angle_attenuation = 0.7
	_light.light_specular = 0.35
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 18.0
	_light.distance_fade_length = 5.0
	_dome.add_child(_light)
	_station = station("Take the lamp by its handle", "Mouse: swing and lower     A D W S: tip it     Wheel: dimmer     Space: switch     [Esc]  Let go", Vector3(0.1, 0.2, 0.1), Vector3(-ARM, 2.03, 0), Vector3(0, 1.72, 2.7), Vector3(0, 1.45, 0))
	_station.pressed.connect(_on_event)
	_swing = handle("Swing the lamp to the other table", Vector3(0.96, 0.16, 0.96), Vector3(-ARM, 2.3, 0), func(_player: Player) -> void: swing_over())
	_moth = HospitalSurgeryButterfly.model("#b7a27c r0.9", "#6d5a3c r0.95", 0.03)
	add_child(_moth)
	_moth.hide()
	remember()
	var hospital_ready := func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.restored.connect(_show)
		_show()
	FloorManager.when_complete(hospital_ready)
	_goal = turn
	_show()


func capture() -> Variant:
	return {"on": on, "bright": bright, "turn": turn, "x": tilt.x, "y": tilt.y}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	on = bool(saved.get("on", true))
	bright = clampf(float(saved.get("bright", 0.75)), 0.15, 1.0)
	turn = float(saved.get("turn", PATIENT))
	tilt = Vector2(float(saved.get("x", 0.0)), float(saved.get("y", 0.0)))
	_goal = turn
	_show()


## True if it is lit and shines on a place on the floor, about a table's width across.
func is_over(place: Vector3) -> bool:
	var beam := _dome.global_transform
	var down := -beam.basis.y
	if not on or down.y > -0.3:
		return false
	var hits := beam.origin + down * (beam.origin.y - 1.1 - global_position.y) / -down.y
	return Vector2(hits.x - place.x, hits.z - place.z).length() < 0.75


func swing_over() -> void:
	_goal = -PATIENT if _goal > 0.0 else PATIENT
	tilt = Vector2.ZERO
	sound("hospital_surgery_arm", _arm.position, -8.0)


func switch_over() -> void:
	on = not on
	sound("hospital_surgery_switch", _lamp_at(), -8.0)
	_show()


## For the anesthetist: 1 as it was, 0 out.
func fade(much: float) -> void:
	_light.light_energy = 5.5 * bright * much if on else 0.0


func _process(delta: float) -> void:
	_time += delta
	if absf(turn - _goal) > 0.001:
		var before := turn
		turn = lerpf(turn, _goal, 1.0 - exp(-2.2 * delta))
		if absf(turn - _goal) < 0.002:
			turn = _goal
		if signf(before) != signf(turn):
			_hub.mesh = _mirror(turn > 0.0)
		# It hangs back a little as it goes.
		_dome.rotation.z = lerpf(_dome.rotation.z, tilt.x + clampf((turn - before) / maxf(delta, 0.001) * 0.1, -0.2, 0.2), 1.0 - exp(-4.0 * delta))
		_place()
	if _station.in_use():
		var stick := _station.stick()
		if stick != Vector2.ZERO:
			tilt = (tilt + Vector2(-stick.x, stick.y) * delta * 0.7).clamp(Vector2(-0.6, -0.6), Vector2(0.6, 0.6))
			_place()
	if _moth.visible and HospitalSurgery.distance(self) < 9.0:
		var around := Vector3(cos(_time * 1.9) * (0.4 + sin(_time * 3.1) * 0.1), -0.16 + sin(_time * 4.3) * 0.06, sin(_time * 2.2) * 0.4)
		_moth.position = _lamp_at() + around
		_moth.rotation = Vector3(-PI / 2 + 0.4, -_time * 1.9, 0)
		HospitalSurgeryButterfly.fold(_moth, absf(sin(_time * 21.0)))


func _on_event(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	var click := event as InputEventMouseButton
	if motion != null:
		_goal = clampf(_goal - motion.relative.x * 0.004, -PI * 0.75, PI * 0.75)
		tilt.y = clampf(tilt.y + motion.relative.y * 0.002, -0.6, 0.6)
		_place()
	elif click != null and click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		bright = clampf(bright + (0.1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1), 0.15, 1.0)
		_show()
	elif event.is_action_pressed(&"fire") or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		switch_over()


func _lamp_at() -> Vector3:
	return to_local(_dome.global_position) if is_inside_tree() else Vector3(-ARM, HIGH, 0)


func _place() -> void:
	_arm.rotation.y = turn
	_dome.rotation = Vector3(tilt.y, 0, tilt.x)
	var at := Vector3(0, 0, -ARM).rotated(Vector3.UP, turn)
	_station.position = Vector3(at.x, 2.03, at.z)
	_station.view.position = Vector3(0, 1.72, 2.7) - _station.position
	_swing.position = Vector3(at.x, 2.3, at.z)


func _show() -> void:
	_place()
	fade(1.0)
	_light.visible = on
	var glow := "#fff0d0 r0.12 g%.1f" % (0.8 + bright * 1.8) if on else "#cfd6d8 r0.06"
	_paint_lenses(glow)
	show_moth()


func show_moth() -> void:
	_moth.visible = on and bool(HospitalSurgery.recall(self, "moth", false))


func _make_dome() -> void:
	var still := pivot(Vector3.ZERO, _dome)
	# White outside, polished facets inside, and a rubber edge.
	lathe([Vector2(0.475, 0.0), Vector2(0.49, 0.012), Vector2(0.485, 0.035), Vector2(0.4, 0.13), Vector2(0.25, 0.2), Vector2(0.09, 0.235), Vector2(0.0, 0.24)], Vector3.ZERO, HospitalSurgery.ENAMEL, still)
	HospitalSurgery.add(still, _inward())
	HospitalSurgery.add(still, Shapes.tube(PackedVector3Array(_ring(0.482, 40, 0.004)), 0.009, Blocks.material(HospitalSurgery.COBALT), 8))
	for i: int in 9:
		var at := _lens(i)
		var big := 0.092 if i == 0 else 0.066
		HospitalSurgery.add(still, Shapes.tube(PackedVector3Array(_ring(big, 24, 0.0)), 0.007, Blocks.material(HospitalSurgery.STEEL), 6), at + Vector3(0, -0.006, 0))
	for i: int in 3: # The bow that holds the handle
		var way := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
		HospitalSurgery.bar(still, [way * 0.47, way * 0.2 + Vector3(0, -0.095, 0), Vector3(0, -0.12, 0)], 0.006, HospitalSurgery.STEEL, 8)
	cylinder(0.02, 0.17, Vector3(0, -0.2, 0), HospitalSurgery.ENAMEL, still)
	cylinder(0.024, 0.012, Vector3(0, -0.116, 0), HospitalSurgery.COBALT, still)
	ball(0.022, Vector3(0, -0.288, 0), HospitalSurgery.ENAMEL, still)
	HospitalSurgery.weld(still)
	_lenses = part(null, Vector3.ZERO, _dome)
	_hub = part(null, Vector3(0, 0.04, 0), _dome)


## The dome's inside, whose polished facets face down.
func _inward() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var outline: Array[Vector2] = [Vector2(0.03, 0.17), Vector2(0.14, 0.155), Vector2(0.25, 0.125), Vector2(0.37, 0.072), Vector2(0.476, 0.0)]
	for i: int in outline.size() - 1:
		for side: int in 24:
			var a := Vector3(outline[i].x, outline[i].y, 0).rotated(Vector3.UP, TAU * side / 24.0)
			var b := Vector3(outline[i].x, outline[i].y, 0).rotated(Vector3.UP, TAU * (side + 1) / 24.0)
			var c := Vector3(outline[i + 1].x, outline[i + 1].y, 0).rotated(Vector3.UP, TAU * side / 24.0)
			var d := Vector3(outline[i + 1].x, outline[i + 1].y, 0).rotated(Vector3.UP, TAU * (side + 1) / 24.0)
			var out := (b - a).cross(c - a).normalized()
			out = out if out.y < 0.0 else -out
			Shapes._add(points, normals, a, b, d, out, out, out)
			Shapes._add(points, normals, a, d, c, out, out, out)
	return Shapes._mesh(Shapes._surface(points, normals), Blocks.material("#cfd5d8 r0.16 m0.8"))


## In the polished middle you can see what lies far below: a table, a pillow, and a
## blanket, or Mr. Pemberton and his bow tie.
func _mirror(patient: bool) -> Mesh:
	var small := Node3D.new()
	HospitalSurgery.add(small, Blocks.cylinder_mesh(Vector3(0.176, 0.004, 0.176), "#a9b3ba r0.08 m0.6"))
	for piece: Array in [[Vector3(0.03, 0.001, 0.088), Vector3(0, -0.0025, 0.0), HospitalSurgery.LEATHER if not patient else HospitalSurgery.LINEN], [Vector3(0.022, 0.001, 0.013), Vector3(0, -0.0034, -0.036), HospitalSurgery.LINEN]]:
		HospitalSurgery.add(small, Blocks.rounded_mesh(piece[0], 0.0004, piece[2]), piece[1])
	if patient:
		HospitalSurgery.add(small, Shapes.sphere(Vector3(0.0085, 0.002, 0.011), Blocks.material(HospitalSurgery.WOOD), 12), Vector3(0, -0.0042, -0.034))
		HospitalSurgery.add(small, Blocks.rounded_mesh(Vector3(0.022, 0.001, 0.034), 0.0004, HospitalSurgery.WOOD), Vector3(0, -0.004, -0.009))
		HospitalSurgery.add(small, Blocks.box_mesh(Vector3(0.007, 0.001, 0.0026), HospitalSurgery.COBALT_CLOTH), Vector3(0, -0.0048, -0.0255))
	else:
		for i: int in 6:
			HospitalSurgery.add(small, Blocks.box_mesh(Vector3(0.031, 0.001, 0.0085), HospitalSurgery.LINEN if i % 3 else HospitalSurgery.COBALT_CLOTH), Vector3(0, -0.0034, -0.012 + i * 0.0085))
	var mesh := HospitalSurgery.weld(small).mesh
	small.free()
	return mesh


static func _lens(i: int) -> Vector3:
	return Vector3(0, 0.055, 0) if i == 0 else Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 0.285 + Vector3(0, 0.035, 0)


static func _ring(radius: float, sides: int, y: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in sides + 1:
		path.append(Vector3(cos(TAU * i / sides) * radius, y, sin(TAU * i / sides) * radius))
	return path


func _paint_lenses(paint: String) -> void:
	var made := Node3D.new()
	for i: int in range(1, 9):
		HospitalSurgery.add(made, Shapes.sphere(Vector3(0.124, 0.05, 0.124), Blocks.material(paint), 20), _lens(i))
	_lenses.mesh = HospitalSurgery.weld(made).mesh
	made.free()
	_hub.mesh = _mirror(turn > 0.0)
