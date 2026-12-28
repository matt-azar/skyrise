extends Prop
## The air of B17: flakes of its gold leaf, and what can be heard. Somewhere behind the next ring people are typing.

const LEVEL := -17
const FLAKES := 420
const ROOM := Vector3(35, 4.2, 33)
const MIDDLE := Vector3(0, 2.15, 12)

var _wait := 5.0


func _ready() -> void:
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.use_custom_data = true
	var quad := QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/inferno/b17_flakes.gdshader") as Shader
	paint.set_shader_parameter(&"middle", global_position + MIDDLE)
	paint.set_shader_parameter(&"room", ROOM)
	quad.material = paint
	flakes.mesh = quad
	flakes.instance_count = FLAKES
	var random := RandomNumberGenerator.new()
	random.seed = 17
	for i: int in FLAKES:
		flakes.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), random.randf()))
		flakes.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = flakes
	node.custom_aabb = AABB(MIDDLE - ROOM / 2.0, ROOM)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	for x: float in [-13.0, 13.0]:
		loop("loop_inferno_b17_office", Vector3(x, 2.4, 14), -10.0, 17.0).play(8.0 if x > 0.0 else 0.0)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_second)
	add_child(timer)


func _on_second() -> void: # Now and then the leaf stirs.
	_wait -= 1.0
	if _wait <= 0.0 and InfernoParts.is_near(self, LEVEL, 0):
		_wait = randf_range(8.0, 22.0)
		sound("inferno_b17_leaf_%d" % randi_range(1, 3), Vector3([-12.0, 12.0].pick_random(), 4.0, randf_range(6, 26)), -14.0, randf_range(0.9, 1.1))
