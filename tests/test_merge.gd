extends TestSuite
## Props drawn as one mesh keep every shape they are made of.

const SHAPES: Dictionary[String, Dictionary] = {
	"box": {},
	"rounded": {"radius": 0.02},
	"cylinder": {"shape": "cylinder"},
	"sphere": {"shape": "sphere"},
	"lathe": {"shape": "lathe", "points": [[0.1, 0.0], [0.05, 0.2]]},
	"tube": {"shape": "tube", "points": [[0, 0, 0], [0, 0.2, 0]], "radius": 0.02},
	"prism": {"shape": "prism", "points": [[0, 0], [0.2, 0], [0, 0.2]]},
}


func test_merged_props_keep_every_shape() -> void:
	var generator := FloorGenerator.new()
	for first: String in SHAPES:
		for second: String in SHAPES:
			var boxes: Array = [_shape(first, 0.0), _shape(second, 1.0)]
			var apart := generator._build_prop("apart", {"boxes": boxes})
			var merged := generator._build_prop("merged", {"boxes": boxes, "merge": true})
			equal(_triangles(merged), _triangles(apart), "triangles in a %s then a %s" % [first, second])
			apart.free()
			merged.free()


## A shape with no index list used to vanish beside one that has it.
func test_shapes_without_an_index_are_kept() -> void:
	var paint := Blocks.material("#808080")
	for lathe_first: bool in [true, false]:
		var root := Node3D.new()
		var lathe := Shapes.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.05, 0.2)]), paint)
		for turned: bool in [lathe_first, not lathe_first]:
			var mesh: Mesh = lathe if turned else Blocks.box_mesh(Vector3.ONE * 0.2, "#808080") as Mesh
			Blocks.add_mesh(root, "Part%d" % root.get_child_count(), mesh, Vector3(root.get_child_count(), 0, 0))
		var before := _triangles(root)
		FloorGenerator.new()._merge(root, "test")
		equal(_triangles(root), before, "triangles with the lathe %s" % ("first" if lathe_first else "last"))
		root.free()


## Unwrapping for baked light drops very short edges, and once took a clock's chains.
func test_thin_parts_are_kept() -> void:
	var wire := {"size": [0.003, 0.6, 0.003], "at": [0, 0, 0], "material": "#808080", "shape": "cylinder"}
	var thread := {"size": [0.001, 0.6, 0.001], "at": [0.1, 0, 0], "material": "#808080", "shape": "tube",
			"points": [[0, 0, 0], [0, 0.6, 0]], "radius": 0.0004}
	var generator := FloorGenerator.new()
	var merged := generator._build_prop("thin", {"boxes": [_shape("box", 1.0), wire, thread], "merge": true})
	equal(_triangles(merged), 12 + 128 + 32, "triangles in a box, a wire and a thread")
	merged.free()


func test_plainer_versions_leave_the_near_one_alone() -> void:
	var generator := FloorGenerator.new()
	var boxes: Array = [_shape("sphere", 0.0), _shape("cylinder", 1.0)]
	var plain := generator._build_prop("plain", {"boxes": boxes, "merge": true})
	var made := generator._build_prop("made", {"boxes": boxes, "merge": true, "lods": true})
	equal(_triangles(made), _triangles(plain), "triangles up close")
	var mesh := (made.get_node("Model") as MeshInstance3D).mesh as ArrayMesh
	var surface: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	check(not (surface.get("lods", []) as Array).is_empty(), "no plainer versions were made")
	plain.free()
	made.free()


func _shape(id: String, x: float) -> Dictionary:
	var made := {"size": [0.2, 0.2, 0.2], "at": [x, 0, 0], "material": "#808080"}
	made.merge(SHAPES[id])
	return made


func _triangles(prop: Node3D) -> int:
	var count := 0
	for child: Node in prop.get_children():
		if child is MeshInstance3D:
			count += (child as MeshInstance3D).mesh.get_faces().size() / 3
	return count
