class_name HauntedJoin
## Joins the meshes under a node as HotelPaper.merge does. That loses shapes
## without an index list when they share a material with ones that have it, so
## every shape is given one first.


static func merge(root: Node3D, reach := 0.0) -> void:
	for node: Node in root.get_children():
		var piece := node as MeshInstance3D
		if piece == null or piece.mesh == null or piece.mesh.get_surface_count() != 1 or piece.get_child_count() > 0:
			continue
		if piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null:
			continue
		var tool := SurfaceTool.new()
		tool.create_from(piece.mesh, 0)
		tool.set_material(piece.mesh.surface_get_material(0))
		tool.index()
		piece.mesh = tool.commit()
	HotelPaper.merge(root, reach)
