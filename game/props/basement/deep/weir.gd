class_name DeepWeir
extends Prop
## Where the Long Canal spills over into the sump. It runs stronger while the
## beam engine keeps the canals topped up.

const EDGE := 3.22
const FALL := 1.92

var _waters: DeepWaters
var _sheet: ShaderMaterial
var _roar: AudioStreamPlayer3D
var _strength := 0.45
var _foam: ShaderMaterial


func _ready() -> void:
	_waters = DeepWaters.of(self)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := Vector3.ZERO
	var last_way := 0.0
	for i: int in 13: # Out over the edge, then down.
		var part := i / 12.0
		var at := Vector3(0, -0.36 - FALL * pow(part, 1.7), EDGE - 0.12 + 0.62 * pow(part, 0.6))
		if i > 0:
			for corner: Array in [[-1, last, last_way], [1, last, last_way], [1, at, part], [-1, last, last_way], [1, at, part], [-1, at, part]]:
				tool.set_uv(Vector2(corner[0] * 0.5 + 0.5, corner[2]))
				tool.set_normal(Vector3(0, 0.3, 0.95))
				tool.add_vertex(Vector3(corner[0] * 1.49, corner[1].y, corner[1].z))
		last = at
		last_way = part
	_sheet = ShaderMaterial.new()
	_sheet.shader = load("res://game/props/basement/deep/fall.gdshader") as Shader
	tool.set_material(_sheet)
	var fall := part(tool.commit(), Vector3.ZERO)
	fall.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var plane := PlaneMesh.new()
	plane.size = Vector2(4.4, 3.2)
	_foam = ShaderMaterial.new()
	_foam.shader = load("res://game/props/basement/deep/foam.gdshader") as Shader
	plane.material = _foam
	part(plane, Vector3(0, DeepWaters.LOW + 0.012, EDGE + 1.5)).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_roar = loop("loop_deep_fall", Vector3(0, -1.6, EDGE + 0.6), -4.0, 42.0)
	_roar.play()
	_waters.changed.connect(func(_what: StringName) -> void: _show())
	_show()


func _show() -> void:
	_strength = 1.0 if _waters.engine_running else 0.45
	_sheet.set_shader_parameter(&"strength", _strength)
	_foam.set_shader_parameter(&"strength", _strength)
	_roar.volume_db = -1.0 if _waters.engine_running else -8.0
