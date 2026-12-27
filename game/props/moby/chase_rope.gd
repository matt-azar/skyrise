class_name MobyChaseRope
extends MeshInstance3D
## A length of whale line hung between two places in its parent's space.

static var _bars: Dictionary[float, Mesh] = {}

var _look := ShaderMaterial.new()
var _clock := 0.0
var _run := 0.0


func _init(radius := 0.0095, color := Color("a08850")) -> void:
	name = "Rope"
	if not _bars.has(radius):
		var bar := CylinderMesh.new()
		bar.top_radius = radius
		bar.bottom_radius = radius
		bar.height = 1.0
		bar.radial_segments = 6
		bar.rings = 47
		bar.cap_top = false
		bar.cap_bottom = false
		var tool := SurfaceTool.new()
		tool.append_from(Shapes.loose(bar), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
		_bars[radius] = tool.commit()
	mesh = _bars[radius]
	_look.shader = load("res://game/props/moby/chase_rope.gdshader")
	_look.set_shader_parameter(&"color", color)
	material_override = _look
	custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func lay(from: Vector3, to: Vector3, hang := 0.0) -> void:
	_look.set_shader_parameter(&"from", from)
	_look.set_shader_parameter(&"to", to)
	_look.set_shader_parameter(&"sag", hang)


func sag(by: float) -> void:
	_look.set_shader_parameter(&"sag", by)


func move(delta: float, speed: float, hum: float) -> void:
	_clock += delta
	_run = fposmod(_run + speed * delta, 10.0)
	_look.set_shader_parameter(&"clock", fposmod(_clock, 100.0))
	_look.set_shader_parameter(&"run", _run)
	_look.set_shader_parameter(&"hum", hum)
