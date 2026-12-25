class_name FinaleMotes
extends MultiMeshInstance3D
## Specks of light in the air of Paradiso. They drift toward `Finale.focus()`, as the lamp's
## flame leaned toward it before. Add one to a level: `add_child(FinaleMotes.new())`.

const SPECK := preload("res://game/finale/finale_mote.gdshader")
const COUNT := 420
const SPEED := 0.55

var color := Color(1.0, 0.86, 0.55)
var energy := 0.9

var _paint := ShaderMaterial.new()
var _went := Vector3.ZERO
var _way := Vector3.UP


func _ready() -> void:
	_paint.shader = SPECK
	_paint.set_shader_parameter(&"color", color)
	_paint.set_shader_parameter(&"energy", energy)
	var dice := RandomNumberGenerator.new()
	dice.seed = 87
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var focus := Finale.of(self).focus()
	var way := (focus - eye.global_position).normalized() if focus != Vector3.INF else Vector3.UP
	_way = _way.lerp(way, 1.0 - exp(-1.5 * delta))
	_went += _way * SPEED * delta
	_paint.set_shader_parameter(&"went", _went)
	_paint.set_shader_parameter(&"way", _way)
