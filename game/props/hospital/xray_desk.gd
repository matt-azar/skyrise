extends HospitalXrayProp
## The control desk in the booth: three dials, two meters, a round screen under a hood
## and a switch to squeeze. A and D choose a dial, W and S turn it.

const DIALS := ["KILOVOLTS", "MILLIAMPS", "SECONDS"]
const LEAN := 0.2618
const SCREEN := Vector3(-0.52, 1.203, -0.278)

var chosen := 0

var _machine: HospitalXrayMachine
var _station: PropStation
var _panel: Node3D
var _knobs: Array[Node3D] = []
var _jewels: Array[StandardMaterial3D] = []
var _needles: Array[Node3D] = []
var _ready_lamp: StandardMaterial3D
var _beam_lamp: StandardMaterial3D
var _switch: Node3D
var _screen: MeshInstance3D
var _wiggle := 0.0


func _ready() -> void:
	_panel = pivot(Vector3(0, 0.842, 0.0))
	_panel.rotation.x = LEAN
	var marks: Array[Array] = [HospitalXrayMachine.KV, HospitalXrayMachine.MA, HospitalXrayMachine.SECONDS]
	for i: int in 3:
		_build_dial(i, Vector3(-0.17 + i * 0.27, 0, 0.055), marks[i])
	for i: int in 2:
		_build_meter(i, Vector3(-0.04 + i * 0.27, 0.0, -0.15))
	_ready_lamp = _jewel(Vector3(0.34, 0.008, -0.17), "2f6bff", _panel)
	_beam_lamp = _jewel(Vector3(0.42, 0.008, -0.17), "ff2a14", _panel)
	words("READY", 0.011, Vector3(0.34, 0.0035, -0.145), Color("2a2420"), "sign", _panel).rotation.x = -PI / 2.0
	words("RAYS", 0.011, Vector3(0.42, 0.0035, -0.145), Color("2a2420"), "sign", _panel).rotation.x = -PI / 2.0
	words("HALE MEMORIAL  X-RAY", 0.034, Vector3(0, 0.645, 0.2475), Color("ece9de"), "sign")
	# The switch, in its cradle on the right, on a coiled cord
	rounded(Vector3(0.10, 0.03, 0.09), 0.01, Vector3(0.60, 0.006, 0.09), DARK, _panel)
	_switch = pivot(Vector3(0.60, 0.05, 0.09), _panel)
	cylinder(0.017, 0.13, Vector3.ZERO, DARK, _switch).rotation.x = PI / 2.0
	cylinder(0.010, 0.022, Vector3(0, 0, 0.074), "#c02a1a r0.3", _switch).rotation.x = PI / 2.0
	var cord: Array[Vector3] = []
	for i: int in 90:
		cord.append(Vector3(0.60 + 0.012 * cos(i * 0.9) + 0.07 * sin(i / 89.0 * PI), 0.03 - 0.012 + 0.012 * sin(i * 0.9), 0.02 - 0.19 * i / 89.0))
	tube(cord, 0.0028, "#1c1a19 r0.7", _panel)
	# The round screen
	var glass := cylinder(0.149, 0.004, SCREEN, "#0a1630 r0.12")
	glass.rotation.x = PI / 2.0 - 0.21
	_screen = film_glow("empty", 0.292, self)
	_screen.rotation.x = -0.21
	_screen.position = SCREEN + Vector3(0, 0.002, 0.006)
	_screen.visible = false
	_station = station("Use the X-ray machine", "", Vector3(1.4, 0.30, 0.45), Vector3(0, 0.90, 0.03), Vector3(0.02, 1.52, 0.62), Vector3(0.0, 1.03, -0.22))
	_station.field_of_view = 66.0
	_station.pressed.connect(_key)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void: _mark_chosen(false))
	set_process(false)
	_show(0.0)
	FloorManager.when_complete(func() -> void:
		_machine = HospitalXrayMachine.near(self)
		if _machine != null:
			_machine.began.connect(_run_up)
			_machine.ended.connect(_run_down)
			_machine.changed.connect(func() -> void: _show(0.2))
			_show(0.0))


func _build_dial(i: int, at: Vector3, marks: Array) -> void:
	var root := pivot(at, _panel)
	cylinder(0.092, 0.006, Vector3(0, 0.003, 0), CHROME, root)
	cylinder(0.087, 0.007, Vector3(0, 0.0035, 0), "#f3edda r0.4", root)
	for n: int in marks.size():
		var angle := _angle(n, marks.size())
		var out := Vector3(sin(angle), 0, -cos(angle))
		var label := words(str(marks[n]).trim_prefix("0"), 0.0185, out * 0.072 + Vector3(0, 0.0078, 0), Color("2a2420"), "sign", root)
		label.rotation.x = -PI / 2.0
		box(Vector3(0.0022, 0.001, 0.010), out * 0.055 + Vector3(0, 0.0075, 0), "#17307f r0.3", root).rotation.y = -angle
	var title := words(DIALS[i], 0.022, Vector3(0, 0.0035, 0.110), Color("17307f"), "sign", root)
	title.rotation.x = -PI / 2.0
	var knob := pivot(Vector3(0, 0.007, 0), root)
	lathe([Vector2(0.046, 0), Vector2(0.046, 0.008), Vector2(0.034, 0.012), Vector2(0.031, 0.030), Vector2(0.028, 0.034), Vector2(0, 0.034)], Vector3.ZERO, DARK, knob)
	for n: int in 12:
		var ridge := box(Vector3(0.005, 0.018, 0.005), Vector3(sin(n * TAU / 12.0), 0, cos(n * TAU / 12.0)) * 0.032 + Vector3(0, 0.020, 0), DARK, knob)
		ridge.rotation.y = n * TAU / 12.0
	box(Vector3(0.003, 0.003, 0.038), Vector3(0, 0.0345, -0.018), "#f3edda r0.4", knob)
	box(Vector3(0.003, 0.003, 0.014), Vector3(0, 0.009, -0.042), "#f3edda r0.4", knob)
	_knobs.append(knob)
	_jewels.append(_jewel(at + Vector3(0, 0.005, -0.108), "2f6bff", _panel))


func _build_meter(i: int, at: Vector3) -> void:
	var root := pivot(at, _panel)
	rounded(Vector3(0.20, 0.03, 0.115), 0.012, Vector3(0, 0.008, 0), DARK, root)
	rounded(Vector3(0.178, 0.004, 0.092), 0.002, Vector3(0, 0.0225, 0), "#f6e6b8 r0.5 g0.35", root)
	for n: int in 11:
		var angle := lerpf(-0.9, 0.9, n / 10.0)
		box(Vector3(0.0014, 0.001, 0.010 if n % 5 == 0 else 0.006), Vector3(sin(angle) * 0.072, 0.0252, 0.042 - cos(angle) * 0.072), "#2a2420 r0.6" if n < 8 else "#c02a1a r0.5", root).rotation.y = -angle
	var label := words(["KV", "MA"][i], 0.016, Vector3(0, 0.0252, 0.012), Color("2a2420"), "sign", root)
	label.rotation.x = -PI / 2.0
	var needle := pivot(Vector3(0, 0.027, 0.042), root)
	box(Vector3(0.0016, 0.001, 0.074), Vector3(0, 0, -0.037), "#a02014 r0.4", needle)
	cylinder(0.006, 0.004, Vector3.ZERO, DARK, needle)
	needle.rotation.y = 0.9
	_needles.append(needle)
	box(Vector3(0.182, 0.002, 0.096), Vector3(0, 0.0305, 0), "#ffffff r0.04 a0.10", root)


func _jewel(at: Vector3, color: String, parent: Node3D) -> StandardMaterial3D:
	cylinder(0.011, 0.006, at, CHROME, parent)
	var bulb := ball(0.008, at + Vector3(0, 0.004, 0), "#%s r0.2" % color, parent)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color).darkened(0.6)
	paint.roughness = 0.2
	paint.emission = Color(color)
	paint.emission_enabled = true
	paint.emission_energy_multiplier = 0.0
	bulb.material_override = paint
	return paint


static func _angle(n: int, count: int) -> float:
	return lerpf(-2.2, 2.2, n / float(count - 1))


func _setting(i: int) -> int:
	return [_machine.kv, _machine.ma, _machine.seconds][i] if _machine != null else 2


func _show(time: float) -> void:
	for i: int in 3:
		var count: int = [HospitalXrayMachine.KV.size(), HospitalXrayMachine.MA.size(), HospitalXrayMachine.SECONDS.size()][i]
		var goal := -_angle(_setting(i), count)
		if time <= 0.0:
			_knobs[i].rotation.y = goal
		else:
			create_tween().tween_property(_knobs[i], "rotation:y", goal, time)
	_ready_lamp.emission_energy_multiplier = 0.0 if _machine != null and _machine.busy else 2.0


func _mark_chosen(now: bool) -> void:
	for i: int in 3:
		_jewels[i].emission_energy_multiplier = 3.0 if now and i == chosen else 0.0


func _begin() -> void:
	_mark_chosen(true)
	_hint()


func _hint() -> void:
	if _machine == null:
		return
	var over := "the stand" if _machine.target == "stand" else "the plate"
	var what := HospitalXrayFilm.title(_machine.subject())
	_station.say_hint("[A] [D]  Choose a dial     [W] [S]  Turn it     [E]  Squeeze the switch     On %s: %s" % [over, what])


func _key(event: InputEvent) -> void:
	if _machine == null:
		return
	var move := way(event)
	if move.x != 0:
		chosen = posmod(chosen + move.x, 3)
		sound("hospital_xray_tock", Vector3(0, 0.9, 0), -14.0)
		_mark_chosen(true)
	elif move.y != 0:
		turn(chosen, move.y)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		squeeze()


## Turns a dial by so many clicks.
func turn(dial: int, by: int) -> void:
	if _machine.busy:
		return
	var before := _setting(dial)
	match dial:
		0:
			_machine.kv = clampi(_machine.kv + by, 0, HospitalXrayMachine.KV.size() - 1)
		1:
			_machine.ma = clampi(_machine.ma + by, 0, HospitalXrayMachine.MA.size() - 1)
		2:
			_machine.seconds = clampi(_machine.seconds + by, 0, HospitalXrayMachine.SECONDS.size() - 1)
	if _setting(dial) != before:
		sound("hospital_xray_dial", _knobs[dial].position + Vector3(0, 0.9, 0), -4.0, 0.95 + 0.05 * _setting(dial))
	_show(0.12)


func squeeze() -> void:
	if _machine.busy:
		return
	sound("hospital_xray_switch", Vector3(0.6, 0.9, 0.1), -4.0)
	var tween := create_tween()
	tween.tween_property(_switch, "position:y", 0.034, 0.06)
	tween.tween_property(_switch, "position:y", 0.05, 0.3).set_delay(1.6)
	_machine.expose()


func _run_up() -> void:
	_ready_lamp.emission_energy_multiplier = 0.0
	set_process(true)
	create_tween().tween_property(_needles[0], "rotation:y", 0.9 - 1.8 * HospitalXrayMachine.KV[_machine.kv] / 125.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.15, false).timeout
	_beam_lamp.emission_energy_multiplier = 4.0
	create_tween().tween_property(_needles[1], "rotation:y", 0.9 - 1.8 * sqrt(HospitalXrayMachine.MA[_machine.ma] / 260.0), 0.12)
	var glass := (_screen.mesh as QuadMesh).material as ShaderMaterial
	glass.set_shader_parameter(&"tau", HospitalXrayFilm.texture(_machine.subject()))
	glass.set_shader_parameter(&"aim", _machine.aim / 0.4 if _machine.target == "table" else Vector2.ZERO)
	glass.set_shader_parameter(&"level", 1.0)
	_screen.visible = true


func _run_down(_subject: String) -> void:
	_beam_lamp.emission_energy_multiplier = 0.0
	for needle: Node3D in _needles:
		create_tween().tween_property(needle, "rotation:y", 0.9, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var glass := (_screen.mesh as QuadMesh).material as ShaderMaterial
	var tween := create_tween()
	tween.tween_property(glass, "shader_parameter/level", 0.0, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_screen.visible = _machine.busy
		set_process(_machine.busy))
	await get_tree().create_timer(0.8, false).timeout
	_show(0.1)
	if _station.player != null:
		_hint()


## The needles tremble while it runs.
func _process(delta: float) -> void:
	_wiggle += delta
	for i: int in 2:
		_needles[i].rotation.y += sin(_wiggle * (51.0 + i * 13.0)) * 0.004
