class_name MobyChapelSnow
extends Prop
## Snow falling past the tall windows, between the glass and the city. The origin is
## at the foot of the wall, outside, in the middle.

const FLAKES := 420
const SHADER := "res://game/props/moby/chapel_snow.gdshader"


func _ready() -> void:
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE * 0.022
	var white := ShaderMaterial.new()
	white.shader = load(SHADER) as Shader
	flake.material = white
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = flake
	many.instance_count = FLAKES
	var dice := RandomNumberGenerator.new()
	dice.seed = 1851
	for i: int in FLAKES:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(-8.5, 0, -1.0), Vector3(17, 9.6, 2))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
