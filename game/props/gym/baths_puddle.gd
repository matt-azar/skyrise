extends Prop
## The puddle under number 64. It can be mopped up. It is there again when you look back.

var fresh := true

var _pool: MeshInstance3D


func _ready() -> void:
	add_to_group(GymBaths.WET)
	var outline := PackedVector2Array()
	for i: int in 40:
		var turn := TAU * i / 40.0
		var out := 0.2 + 0.045 * sin(turn * 2.0 + 0.6) + 0.03 * sin(turn * 3.0 + 2.0) + 0.012 * sin(turn * 7.0)
		outline.append(Vector2(cos(turn) * out * 1.35, sin(turn) * out))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_water())
	for i: int in 40:
		for corner: Vector2 in [Vector2.ZERO, outline[i], outline[(i + 1) % 40]]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(corner.x, 0, corner.y))
	_pool = part(tool.commit(), Vector3(0, 0.003, 0))
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	handle("Touch the water", Vector3(0.5, 0.06, 0.36), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		sound("gym_baths_drip", Vector3.ZERO, -10.0)
		Captions.say(self, GymBaths.data().says.puddle))


func _water() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(0.32, 0.4, 0.4, 0.45)
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.roughness = 0.02
	made.metallic_specular = 1.0
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


func mopped(at: Vector3) -> void:
	if not fresh or global_position.distance_to(at) > 0.9:
		return
	fresh = false
	var tween := create_tween()
	tween.tween_property(_pool, "scale", Vector3(0.01, 1, 0.01), 0.5)
	tween.tween_callback(_pool.hide)
	while is_inside_tree():
		await get_tree().create_timer(2.0, false).timeout
		if is_inside_tree() and not GymBaths.is_seen(self, global_position + Vector3.UP * 0.05):
			break
	fresh = true
	_pool.scale = Vector3.ONE
	_pool.show()
