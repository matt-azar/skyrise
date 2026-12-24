extends Prop
## The shelter's periscope. It shows the avenue in a blue hour that does not pass.
## Every time you look, one more window is lit.

const SPREAD := 0.24 # How much of the way round is in view.

var looks := 0
var facing := 0.32

var _station: PropStation
var _head: Node3D
var _view: Node3D
var _paper: StandardMaterial3D
var _windows: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	cylinder(0.09, 4.0, Vector3(0, 3.9, 0), "steel")
	cylinder(0.13, 0.08, Vector3(0, 2.0, 0), "vault_bronze")
	_head = pivot(Vector3(0, 1.55, 0))
	cylinder(0.1, 0.5, Vector3(0, 0.1, 0), "#3c443c r0.4 m0.4", _head)
	rounded(Vector3(0.2, 0.16, 0.14), 0.03, Vector3(0, 0.05, 0.1), "#3c443c r0.4 m0.4", _head)
	for side: float in [-1.0, 1.0]:
		cylinder(0.03, 0.05, Vector3(side * 0.045, 0.06, 0.18), "#16171a r0.6", _head).rotation.x = PI / 2.0
		tube([Vector3(side * 0.08, -0.06, 0), Vector3(side * 0.3, -0.08, 0.02)], 0.014, "steel", _head)
		cylinder(0.02, 0.11, Vector3(side * 0.34, -0.08, 0.02), "#16171a r0.6", _head).rotation.z = PI / 2.0
	BarMesh.merge(_head)
	Blocks.add_shape(self, "Solid", Vector3(0.24, 2.6, 0.24), Vector3(0, 1.3, 0))
	# What it shows hangs in the dark far below the ground, seen only by the station's camera.
	_view = pivot(Vector3(0, -8.0, 0))
	_paper = VaultKit.paper("street.jpg", Rect2(0, 0, SPREAD, 1), 0.75).duplicate() as StandardMaterial3D
	_paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_paper.texture_repeat = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.44, 1.0)
	quad.material = _paper
	part(quad, Vector3(0, 0, -1.0), _view)
	var mask := QuadMesh.new()
	mask.size = Vector2(4.0, 2.4)
	var cover := ShaderMaterial.new()
	cover.shader = Shader.new()
	cover.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid fragment() {\n\tvec2 p = (UV - 0.5) * vec2(4.0, 2.4);\n\tfloat r = length(p);\n\tfloat edge = smoothstep(0.4, 0.44, r);\n\tfloat cross_hair = max(step(abs(p.x), 0.0012), step(abs(p.y), 0.0012)) * step(0.05, r);\n\tfloat marks = step(abs(p.y), 0.012) * step(abs(fract(p.x * 12.0 + 0.5) - 0.5), 0.02);\n\tALBEDO = vec3(0.0);\n\tALPHA = max(max(edge, 0.35 * smoothstep(0.15, 0.44, r)), max(cross_hair, marks) * 0.6);\n}\n"
	mask.material = cover
	part(mask, Vector3(0, 0, -0.98), _view)
	for i: int in 24:
		_windows.append(box(Vector3(0.008, 0.013, 0.001), Vector3.ZERO, "#ffd98a r0.5 g2.5", _view))
	_view.hide()
	_station = station("Look up the periscope", "[A] [D]  Turn it      [Esc]  Step back", Vector3(0.75, 0.5, 0.4), Vector3(0, 1.55, 0.06), Vector3.ZERO, Vector3(0, 0, -1))
	_station.view.position = Vector3(0, -8.0, 0) - _station.position
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		looks += 1
		_view.show()
		sound("greenhouse_creak", Vector3(0, 1.6, 0), -12.0)
		Captions.say(self, "The avenue. The lamps are on. Nobody." if looks == 1 else "One more window is lit than last time.")
		_show())
	_station.finished.connect(_view.hide)
	Blocks.light_from_probes(_head)
	_show()


func capture() -> Variant:
	return {"looks": looks, "facing": facing}


func restore(state: Variant) -> void:
	looks = int((state as Dictionary).get("looks", 0))
	facing = float((state as Dictionary).get("facing", 0.32))
	_show()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var way := _station.stick().x
	if way != 0.0:
		facing = wrapf(facing + way * delta * 0.07, 0.0, 1.0)
		_show()


func _show() -> void:
	_paper.uv1_offset.x = facing
	_head.rotation.y = -facing * TAU if _station != null and _station.in_use() else 0.0
	for i: int in _windows.size():
		var at := fposmod(fposmod(i * 0.61803 + 0.4, 1.0) - facing, 1.0) / SPREAD
		_windows[i].visible = i < looks and at < 1.0
		_windows[i].position = Vector3(-0.72 + at * 1.44, 0.02 - fposmod(i * 0.37, 1.0) * 0.16, -0.99)
