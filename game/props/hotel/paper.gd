class_name HotelPaper
## Papers that only exist while they are read, so a rack full of them costs nothing.


## Holds a document up to the player's eyes. `at` is where it lies, from
## `parent`'s origin.
static func show(by: Player, parent: Node3D, text: String, at: Transform3D) -> Document:
	var paper := Document.new()
	paper.text = text
	paper.transform = at
	parent.add_child(paper)
	paper.finished.connect(func() -> void:
		paper.enabled = false
		paper.collision_layer = 0
		paper.get_tree().create_timer(Document.LIFT_SECONDS, false).timeout.connect(paper.queue_free))
	paper.use(by)
	return paper


## Turns something to use on or off without it getting in the way.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## True if the player is on the same storey and within `reach` meters.
static func is_near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return false
	var way := player.global_position - node.global_position
	return absf(way.y) < 3.5 and Vector2(way.x, way.z).length() < reach


## Calls `what` every so often while the prop is there.
static func every(node: Node, seconds: float, what: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.autostart = true
	node.add_child(timer)
	timer.timeout.connect(what)
	return timer


## Joins the still parts directly under a node into one mesh, so that something
## made of many small shapes is one thing to draw. Small things then stop being
## drawn `reach` meters away.
static func merge(root: Node3D, reach := 0.0) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.get_children():
		var piece := node as MeshInstance3D
		if piece == null:
			if node is Label3D and reach > 0.0:
				(node as Label3D).visibility_range_end = reach
			continue
		if piece.get_child_count() > 0 or piece.mesh.get_surface_count() != 1:
			continue
		var material := piece.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := piece.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, piece.transform)
		root.remove_child(piece)
		piece.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	var whole := Blocks.add_mesh(root, "Merged", merged, Vector3.ZERO)
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	whole.visibility_range_end = reach
