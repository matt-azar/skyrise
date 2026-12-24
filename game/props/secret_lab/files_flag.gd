extends Prop
## The Annex's flag: plain sand, with a door and a light. Nobody has ever saluted it on purpose.

var _cloth: Node3D


func _ready() -> void:
	_cloth = pivot(Vector3(0, 2.02, 0))
	const ACROSS := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i: int in ACROSS: # It hangs in folds from the pole
		for j: int in 6:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := float(i + corner.x) / ACROSS
				var down := float(j + corner.y) / 6.0
				var full := 0.3 + 0.7 * down
				tool.set_color(Color("c2ae84") if i % 14 not in [6, 7] else Color("d8c79c"))
				tool.add_vertex(Vector3(0.02 + a * 0.36 * full, -down * 1.15 - a * 0.22 * (1.0 - down * 0.4), sin(a * 17.0) * 0.045 * full))
	tool.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.95
	tool.set_material(paint)
	part(tool.commit(), Vector3.ZERO, _cloth)
	handle("Straighten the flag", Vector3(0.45, 1.1, 0.24), Vector3(0.18, 1.45, 0), func(_player: Player) -> void:
		sound("page", Vector3(0, 1.5, 0), -8.0, 0.6)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_cloth, "rotation:y", 0.5, 0.35)
		tween.tween_property(_cloth, "rotation:y", -0.25, 0.5)
		tween.tween_property(_cloth, "rotation:y", 0.0, 0.6)
		Captions.say(self, "A door, and a light beside it. There is no country on it.")).name = "Cloth"
