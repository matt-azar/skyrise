extends Prop
## A cobweb. The origin is the corner it hangs from, on a wall that faces +Z.

@export var across := 0.7
## Hangs from the right corner instead of the left.
@export var flip := false

static var _threads: StandardMaterial3D


func _ready() -> void:
	if _threads == null:
		_threads = StandardMaterial3D.new()
		_threads.albedo_texture = load("res://art/textures/pier_story/litter.webp")
		_threads.albedo_color = Color(1, 1, 1, 0.55)
		_threads.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_threads.cull_mode = BaseMaterial3D.CULL_DISABLED
		_threads.roughness = 1.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := Vector2(0.5 if hash(global_position) % 2 == 0 else 0.0, 0.5)
	var side := -1.0 if flip else 1.0
	const STEPS := 5
	for i: int in STEPS:
		for j: int in STEPS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var at := Vector2(i + corner.x, j + corner.y) / STEPS
				tool.set_uv(cell + at * 0.496 + Vector2(0.002, 0.002))
				tool.set_normal(Vector3.BACK)
				# It leans out from the wall at the top and sags between its threads.
				tool.add_vertex(Vector3(at.x * side, -at.y, (1.0 - at.y) * at.x * 0.55 + 0.02) * across)
	var node := part(tool.commit(), Vector3.ZERO)
	node.material_override = _threads
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 12.0
