class_name RadioParts
## Joins the meshes of moving parts, for props built in code.


## Joins a node's own meshes into one, so moving parts are quick to draw.
static func fuse(node: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for child: Node in node.get_children():
		var piece := child as MeshInstance3D
		if piece == null or piece.get_child_count() > 0:
			continue
		for surface: int in piece.mesh.get_surface_count():
			var material := piece.mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := Shapes.arrays_of(piece.mesh, surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(Shapes.loose(plain), 0, piece.transform)
		node.remove_child(piece)
		piece.free()
	var whole := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(whole)
	var shown := MeshInstance3D.new()
	shown.mesh = whole
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.add_child(shown)
