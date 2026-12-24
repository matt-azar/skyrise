class_name HospitalLabStill
extends Prop
## Glass that does something: a round flask on a warm coil boils cobalt water, which
## runs down a helix into a jar, and a tall column bubbles beside it and slowly
## changes its mind about its color. A tap sets the pace. The origin is on the bench top.

const PACES: Array[float] = [0.0, 0.05, 0.13]
const SAID: Array[String] = ["Shut the tap", "Open the tap a little", "Open the tap all the way"]
const FLASK := Vector3(-0.36, 0.1, 0)
const COIL := Vector3(0.0, 0.17, 0)
const JAR := Vector3(0.09, 0, 0.0)
const COLUMN := Vector3(0.36, 0, -0.02)
const TINTS: Array[Color] = [Color("2246c8"), Color("7030b0"), Color("c03a78"), Color("d8902c"), Color("1c8a9c")]

var pace := 1
var tint := 0

var _run := 0.0
var _speed := 0.0
var _color := TINTS[0]
var _flows: Array[ShaderMaterial] = []
var _column: ShaderMaterial
var _boil: ShaderMaterial
var _jar: ShaderMaterial
var _tap: Interactable
var _lever: Node3D
var _sound: AudioStreamPlayer3D
var _near: VisibleOnScreenNotifier3D
var _full := 0.035
var _drip := 0.0


func _ready() -> void:
	remember()
	_make_flask()
	_make_coil()
	_make_column()
	_sound = loop("loop_hospital_lab_still", COIL, -16.0, 7.0)
	_tap = handle("", Vector3(0.12, 0.12, 0.12), Vector3(-0.15, 0.4, 0.04), func(_player: Player) -> void: set_pace((pace + 1) % PACES.size()))
	handle("Drop something in the column", Vector3(0.14, 0.62, 0.14), COLUMN + Vector3(0, 0.33, 0.02), func(_player: Player) -> void:
		tint = (tint + 1) % TINTS.size()
		sound("hospital_lab_drop", COLUMN + Vector3(0, 0.6, 0), -6.0, 0.8))
	_near = VisibleOnScreenNotifier3D.new()
	_near.aabb = AABB(Vector3(-0.5, 0, -0.2), Vector3(1.0, 0.75, 0.4))
	add_child(_near)
	Hospital.listen_to(_tap, "loop_hospital_lab_still", "Glass, thinking.")
	set_pace(1, true)
	_speed = PACES[1]
	_near.screen_entered.connect(func() -> void: set_process(true))
	_near.screen_exited.connect(func() -> void: set_process(false))
	set_process(false)
	_apply()


func capture() -> Dictionary:
	return {"pace": pace, "tint": tint}


func restore(state: Dictionary) -> void:
	tint = clampi(int(state.get("tint", 0)), 0, TINTS.size() - 1)
	_color = TINTS[tint]
	set_pace(clampi(int(state.get("pace", 1)), 0, PACES.size() - 1), true)
	_apply()


func set_pace(now: int, quiet := false) -> void:
	pace = now
	_tap.prompt = SAID[(pace + 1) % PACES.size()]
	if pace == 0:
		_sound.stop()
	else:
		_sound.pitch_scale = 0.8 + 0.25 * pace
		_sound.play()
	if quiet:
		_lever.rotation.z = pace * 0.8
		return
	sound("hotel_tap_squeak", Vector3(-0.15, 0.4, 0), -16.0, 1.4)
	create_tween().tween_property(_lever, "rotation:z", pace * 0.8, 0.25)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, PACES[pace], delta * 0.05)
	_run += _speed * delta
	_color = _color.lerp(TINTS[tint], 1.0 - exp(-0.9 * delta))
	_drip += _speed * delta
	_full += _speed * delta * 0.02
	if _full > 0.078: # A siphon empties the jar when it is full.
		_full = 0.03
		sound("glug", JAR, -20.0, 1.5)
	_apply()


func _apply() -> void:
	var going := clampf(_speed / 0.04, 0.0, 1.0)
	for look: ShaderMaterial in _flows:
		look.set_shader_parameter(&"moved", _run)
		look.set_shader_parameter(&"running", going)
	_column.set_shader_parameter(&"moved", _run + 0.0)
	_column.set_shader_parameter(&"running", going)
	_column.set_shader_parameter(&"color", _color)
	_boil.set_shader_parameter(&"boil", going * (0.45 + 4.0 * _speed))
	_jar.set_shader_parameter(&"level", _full)


func _stand(x: float, tall: float, parts: Array[Array]) -> void:
	parts.append([Blocks.rounded_mesh(Vector3(0.11, 0.014, 0.15), 0.004, HospitalLab.BLACK), Vector3(x, 0.007, -0.04)])
	parts.append([Blocks.cylinder_mesh(Vector3(0.011, tall, 0.011), HospitalLab.STEEL), Vector3(x, tall / 2.0 + 0.01, -0.09)])


func _clamp(x: float, y: float, parts: Array[Array]) -> void:
	parts.append([Blocks.cylinder_mesh(Vector3(0.007, 0.08, 0.007), HospitalLab.STEEL), HospitalLab.turned(Vector3(x, y, -0.052), Vector3(90, 0, 0))])
	parts.append([Blocks.rounded_mesh(Vector3(0.022, 0.022, 0.02), 0.004, HospitalLab.BRASS), Vector3(x, y, -0.09)])


func _make_flask() -> void:
	var parts: Array[Array] = []
	_stand(FLASK.x, 0.42, parts)
	_clamp(FLASK.x, FLASK.y + 0.17, parts)
	# A warm coil in an enamel bowl.
	parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.066, 0.05), Vector2(0.07, 0.092), Vector2(0.063, 0.092), Vector2(0.05, 0.05), Vector2(0, 0.045)]), Blocks.material(HospitalLab.COBALT)), FLASK - Vector3(0, 0.1, 0)])
	parts.append([Blocks.cylinder_mesh(Vector3(0.1, 0.004, 0.1), "#ff8a3c r0.6 g0.9"), FLASK + Vector3(0, -0.028, 0)])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	var body := HospitalLab.liquid(HospitalLab.ROUND, 1.3, TINTS[0], 0.062)
	body.position = FLASK
	_boil = body.material_override as ShaderMaterial
	add_child(body)
	part(HospitalLab.glass(HospitalLab.ROUND, 1.3, "glass", 26), FLASK)
	part(Blocks.cylinder_mesh(Vector3(0.036, 0.022, 0.036), HospitalLab.CORK), FLASK + Vector3(0, 0.186, 0))


func _pipe(path: PackedVector3Array, radius: float, sides := 8) -> void:
	var look := HospitalLab.shader("flow")
	look.set_shader_parameter(&"color", TINTS[0])
	_flows.append(look)
	part(HospitalLab.pipe(path, radius, look, sides), Vector3.ZERO)


func _bend(points: Array[Vector3], steps := 6) -> PackedVector3Array:
	var curve := Curve3D.new()
	for i: int in points.size():
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * 0.17
		curve.add_point(points[i], -way, way)
	curve.bake_interval = 0.012 * 6.0 / steps
	return curve.get_baked_points()


func _make_coil() -> void:
	var parts: Array[Array] = []
	_stand(COIL.x - 0.0, 0.6, parts)
	_clamp(COIL.x, COIL.y + 0.35, parts)
	# The jacket round the helix.
	parts.append([HospitalLab.glass([Vector2(0.0, -0.01), Vector2(0.02, -0.005), Vector2(0.047, 0.012), Vector2(0.047, 0.29), Vector2(0.02, 0.308), Vector2(0.012, 0.316)] as Array[Vector2], 1.0, "glass", 24), COIL])
	parts.append([Blocks.cylinder_mesh(Vector3(0.03, 0.012, 0.03), HospitalLab.RUBBER), COIL + Vector3(0, 0.318, 0)])
	parts.append([Blocks.cylinder_mesh(Vector3(0.024, 0.02, 0.024), HospitalLab.BRASS), HospitalLab.turned(Vector3(-0.15, 0.4, 0), Vector3(0, 0, 100))])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	_pipe(_bend([FLASK + Vector3(0, 0.18, 0), FLASK + Vector3(0, 0.27, 0), FLASK + Vector3(0.05, 0.325, 0), Vector3(-0.15, 0.4, 0), Vector3(-0.05, 0.53, 0), Vector3(-0.005, 0.54, 0), COIL + Vector3(0, 0.32, 0), COIL + Vector3(0.015, 0.29, 0)] as Array[Vector3]), 0.0055)
	var down := HospitalLab.helix(COIL + Vector3(0, 0.02, 0), 0.03, 0.26, 8.0, 18)
	down.reverse()
	down.append(COIL + Vector3(0.012, 0.0, 0))
	down.append(COIL + Vector3(0, -0.02, 0))
	_pipe(down, 0.0062)
	_pipe(_bend([COIL + Vector3(0, -0.012, 0), COIL + Vector3(0.0, -0.045, 0), COIL + Vector3(0.045, -0.06, 0), JAR + Vector3(0, 0.125, 0), JAR + Vector3(0, 0.1, 0)] as Array[Vector3]), 0.0048)
	var body := HospitalLab.liquid(HospitalLab.BEAKER, 0.95, TINTS[0], _full)
	body.position = JAR
	add_child(body)
	_jar = body.material_override as ShaderMaterial
	part(HospitalLab.glass(HospitalLab.BEAKER, 0.95, "glass", 24), JAR)
	_lever = pivot(Vector3(-0.15, 0.4, 0.014))
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.052, 0.011, 0.008), 0.0035, HospitalLab.COBALT), Vector3(0, 0, 0.012)],
		[Blocks.cylinder_mesh(Vector3(0.01, 0.02, 0.01), HospitalLab.BRASS), HospitalLab.turned(Vector3(0, 0, 0.004), Vector3(90, 0, 0))],
	]), Vector3.ZERO, _lever)


func _make_column() -> void:
	part(HospitalLab.joined([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.014), Vector2(0.05, 0.026), Vector2(0.046, 0.05), Vector2(0, 0.05)]), Blocks.material(HospitalLab.BRASS)), COLUMN],
		[Shapes.lathe(PackedVector2Array([Vector2(0.042, 0), Vector2(0.046, 0), Vector2(0.046, 0.02), Vector2(0.03, 0.036), Vector2(0.008, 0.044), Vector2(0, 0.056)]), Blocks.material(HospitalLab.BRASS)), COLUMN + Vector3(0, 0.63, 0)],
		[Blocks.cylinder_mesh(Vector3(0.084, 0.59, 0.084), "glass"), COLUMN + Vector3(0, 0.34, 0)],
	]), Vector3.ZERO)
	_column = HospitalLab.shader("flow")
	_column.set_shader_parameter(&"bubbles", 1.0)
	var rise := PackedVector3Array()
	for i: int in 3:
		rise.append(COLUMN + Vector3(0, 0.045 + 0.29 * i, 0))
	part(HospitalLab.pipe(rise, 0.037, _column, 20), Vector3.ZERO)
