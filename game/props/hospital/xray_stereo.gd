extends HospitalXrayProp
## A stereo viewer. Through the hood, X-rays taken from both sides have depth: lean left
## or right and the bones turn.

const VIEWS := ["hand", "shell", "clock", "ship"]
const FRAMES := 12

var shown := 0

var _station: PropStation
var _screen: MeshInstance3D
var _paint: ShaderMaterial
var _hood: Node3D
var _lean := 0.0
var _goal := 0.0


func _ready() -> void:
	# A walnut box on a turned foot, with a hood of black leather and two lenses.
	lathe([Vector2(0.10, 0), Vector2(0.10, 0.012), Vector2(0.05, 0.03), Vector2(0.024, 0.06), Vector2(0.022, 0.16), Vector2(0.05, 0.19), Vector2(0, 0.19)], Vector3.ZERO, "#5a3420 r0.4")
	rounded(Vector3(0.25, 0.20, 0.24), 0.008, Vector3(0, 0.29, -0.05), "#5a3420 r0.4")
	for y: float in [0.20, 0.38]:
		rounded(Vector3(0.255, 0.008, 0.245), 0.003, Vector3(0, y, -0.05), "#b58a3e r0.32 m0.85")
	rounded(Vector3(0.21, 0.13, 0.06), 0.02, Vector3(0, 0.30, 0.09), DARK)
	for side: float in [-1.0, 1.0]:
		var ring := cylinder(0.032, 0.02, Vector3(side * 0.048, 0.305, 0.122), "#b58a3e r0.32 m0.85")
		ring.rotation.x = PI / 2.0
		var lens := cylinder(0.026, 0.021, Vector3(side * 0.048, 0.305, 0.123), "#1b3fb0 r0.02")
		lens.rotation.x = PI / 2.0
		cylinder(0.018, 0.03, Vector3(side * 0.137, 0.29, -0.05), "#b58a3e r0.32 m0.85").rotation.z = PI / 2.0
	rounded(Vector3(0.12, 0.032, 0.002), 0.001, Vector3(0, 0.225, 0.0715), "#ece4cc r0.9")
	words("BOTH EYES, PLEASE", 0.011, Vector3(0, 0.225, 0.0732), Color("2a2420"), "sign")
	Blocks.add_shape(self, "Solid", Vector3(0.25, 0.4, 0.26), Vector3(0, 0.2, -0.03))
	# What is seen inside, far from everything, only while someone looks
	_hood = pivot(Vector3(0, 0.30, -0.05))
	_hood.visible = false
	var wall := box(Vector3(1.2, 1.2, 0.002), Vector3(0, 0, -0.004), "#000000 r1", _hood)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color("030303")
	wall.material_override = black
	_paint = HospitalXrayFilm.material("hand")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.20)
	_screen = part(quad, Vector3.ZERO, _hood)
	_screen.material_override = _paint
	_hood.top_level = false
	_station = station("Look into the viewer", "[A] [D]  Lean     [W] [S]  The next picture", Vector3(0.26, 0.26, 0.24), Vector3(0, 0.29, 0.02), Vector3(0, 0.30, 0.13), Vector3(0, 0.30, -0.05))
	_station.field_of_view = 66.0
	_station.pressed.connect(_key)
	_station.began.connect(func() -> void:
		_hood.visible = true
		_hood.position = Vector3(0, 0.30, 0.30) # In front of the glass, so nothing is between.
		_station.view.position = Vector3(0, 0.005, 0.455)
		_load()
		set_process(true))
	_station.finished.connect(func() -> void:
		_hood.visible = false
		set_process(false))
	set_process(false)


func _load() -> void:
	_paint.set_shader_parameter(&"tau", HospitalXrayFilm.texture("stereo_" + VIEWS[shown]))
	_station.say_hint(["A hand, with a ring", "A shell, with nobody in it", "An alarm clock", "A ship in a bottle"][shown] + "     [A] [D]  Lean     [W] [S]  The next picture")


func _key(event: InputEvent) -> void:
	var move := way(event)
	if move.y != 0:
		shown = posmod(shown + move.y, VIEWS.size())
		sound("hospital_xray_clip", Vector3(0, 0.3, 0.1), -8.0)
		_load()


func _process(delta: float) -> void:
	_goal = clampf(_goal + _station.stick().x * delta * 1.1, -1.0, 1.0)
	if _station.stick().x == 0.0: # A little sway, as heads have.
		_goal = lerpf(_goal, sin(Time.get_ticks_msec() * 0.0007) * 0.55, 1.0 - exp(-0.8 * delta))
	_lean = lerpf(_lean, _goal, 1.0 - exp(-6.0 * delta))
	var at := (_lean * 0.5 + 0.5) * (FRAMES - 1)
	var first := clampi(floori(at), 0, FRAMES - 2)
	_paint.set_shader_parameter(&"part", _part(first))
	_paint.set_shader_parameter(&"part_next", _part(first + 1))
	_paint.set_shader_parameter(&"blend", maxf(smoothstep(0.25, 0.75, at - first), 0.001))


static func _part(frame: int) -> Vector4:
	return Vector4(frame % 4 / 4.0 + 0.001, frame / 4 / 3.0 + 0.001, 0.248, 0.3313)
