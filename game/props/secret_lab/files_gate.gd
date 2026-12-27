extends Prop
## The way through to the other aisles. It is locked.

var _view: ShaderMaterial
var _bars: Node3D
var _busy := false


func _ready() -> void:
	const WIDE := 1.23
	const HIGH := 2.22
	_view = ShaderMaterial.new()
	_view.shader = load("res://game/props/secret_lab/files_far_aisle.gdshader") as Shader
	_view.set_shader_parameter("low", -HIGH / 2)
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, HIGH)
	quad.material = _view
	part(quad, Vector3(0, HIGH / 2 + 0.005, 0.012)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bars = pivot(Vector3(0, 0, 0.085))
	part(LabFrontKit.model("gate_bars", "lab_files"), Vector3.ZERO, _bars)
	words("AISLES 3 TO 12", 0.105, Vector3(0, 2.57, 0.048), Color("2a231d"), "sign").shaded = true
	handle("Shake the gate", Vector3(WIDE, 1.5, 0.1), Vector3(0, 1.1, 0.13), _shake).name = "Gate"
	Blocks.light_from_probes(self)


func _shake(_player: Player) -> void:
	if _busy:
		sound("lab_files_gate", Vector3(0, 1.1, 0.1), -10.0, 1.1)
		return
	_busy = true
	sound("lab_files_gate", Vector3(0, 1.1, 0.1), -4.0)
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_bars, "position:x", 0.012 * (1 if i % 2 else -1), 0.06)
	tween.tween_property(_bars, "position:x", 0.0, 0.06)
	await tween.finished
	_busy = false
