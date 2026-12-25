class_name P84Prints
extends MultiMeshInstance3D
## The player's footprints in the dust. The oldest give way to new ones.

const COUNT := 180
const SIZE := Vector2(0.125, 0.30)

var _next := 0
var _left := 1.0


func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var sole := PlaneMesh.new()
	sole.size = SIZE
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/finale/purgatorio/p84_print.gdshader") as Shader
	sole.material = material
	multimesh.mesh = sole
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -1, -14), Vector3(60, 4, 30))


func _ready() -> void:
	(get_tree().get_first_node_in_group(&"player") as Player).stepped.connect(_step)


func _step(_speed: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := to_local(player.global_position)
	var ground := P84Ground.of()
	if absf(at.y - ground.height(at.x, at.z)) > 0.14 or at.x < -18.0 or at.x > 34.0:
		return
	var way := Vector3(player.velocity.x, 0, player.velocity.z)
	if way.length() < 0.2:
		return
	way = way.normalized()
	_left = -_left
	var spot := at + way.cross(Vector3.UP) * 0.10 * _left
	var e := 0.12
	var up := Vector3(ground.height(spot.x - e, spot.z) - ground.height(spot.x + e, spot.z), 2.0 * e, ground.height(spot.x, spot.z - e) - ground.height(spot.x, spot.z + e)).normalized()
	var right := way.cross(up).normalized()
	multimesh.set_instance_transform(_next, Transform3D(Basis(right, up, right.cross(up)), ground.on(spot.x, spot.z, 0.014)))
	multimesh.set_instance_custom_data(_next, Color(_left, 0, 0, 0))
	_next = (_next + 1) % COUNT
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next if _next > 0 else COUNT)
