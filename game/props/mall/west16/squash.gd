extends RefCounted
## Turns the many small painted parts that a script has put on a node into one
## mesh, so that a till with twenty keys is drawn once.

static var _paint: StandardMaterial3D


## Merges the plain parts directly under `node`, leaving out those in `keep`.
## Anything that glows, is clear, hidden or has a picture stays as it is.
static func parts(node: Node3D, keep: Array = []) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var used: Array[MeshInstance3D] = []
	for child: Node in node.get_children():
		var part := child as MeshInstance3D
		if part == null or part in keep or not part.visible or part.mesh == null or part.get_child_count() > 0 or part.mesh.get_surface_count() != 1:
			continue
		var look := (part.material_override if part.material_override != null else part.mesh.surface_get_material(0)) as StandardMaterial3D
		if look == null or look.emission_enabled or look.albedo_texture != null or look.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var from := part.mesh.surface_get_arrays(0)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
		arrays[Mesh.ARRAY_NORMAL] = from[Mesh.ARRAY_NORMAL]
		arrays[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
		var tint := PackedColorArray()
		tint.resize((from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		tint.fill(look.albedo_color)
		arrays[Mesh.ARRAY_COLOR] = tint
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tool.append_from(Shapes.loose(plain), 0, part.transform)
		used.append(part)
	if used.size() < 2:
		return
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.42
	tool.set_material(_paint)
	var whole := MeshInstance3D.new()
	whole.name = "Painted"
	whole.mesh = tool.commit()
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if whole.mesh.get_aabb().get_longest_axis_size() < 0.25:
		whole.visibility_range_end = 14.0
	for part: MeshInstance3D in used:
		node.remove_child(part)
		part.queue_free()
	node.add_child(whole)
