extends Prop
## The snow in the shaft, from B10 down to the lake, and the light it makes there. It costs one draw each, and only
## near enough to be seen.

const GRAINS := 2600
const TALL := 46.0


func _ready() -> void:
	var grains := MultiMesh.new()
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.use_custom_data = true
	var quad := QuadMesh.new()
	quad.material = _paint("res://game/props/inferno/b18_snow.gdshader")
	(quad.material as ShaderMaterial).set_shader_parameter(&"middle", Vector3(0, global_position.y + TALL / 2.0, 15))
	(quad.material as ShaderMaterial).set_shader_parameter(&"room", Vector3(15, TALL, 15))
	grains.mesh = quad
	grains.instance_count = GRAINS
	var random := RandomNumberGenerator.new()
	random.seed = 18
	for i: int in GRAINS:
		grains.set_instance_custom_data(i, Color(random.randf(), pow(random.randf(), 1.5), random.randf(), random.randf()))
		grains.set_instance_transform(i, Transform3D.IDENTITY)
	var snow := MultiMeshInstance3D.new()
	snow.name = "Snow"
	snow.multimesh = grains
	snow.custom_aabb = AABB(Vector3(-16, 0, -16), Vector3(32, TALL, 32))
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)
	var column := CylinderMesh.new()
	column.top_radius = 6.9
	column.bottom_radius = 6.9
	column.height = 30.0
	column.radial_segments = 24
	column.rings = 1
	column.cap_top = false
	column.cap_bottom = false
	column.material = _paint("res://game/props/inferno/b18_beam.gdshader")
	(column.material as ShaderMaterial).set_shader_parameter(&"low", global_position.y)
	(column.material as ShaderMaterial).set_shader_parameter(&"high", global_position.y + 31.0)
	var beam := part(column, Vector3(0, 15.2, 0))
	beam.name = "Beam"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _paint(path: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load(path) as Shader
	return paint
