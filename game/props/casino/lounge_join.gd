class_name CasinoLoungeJoin
## Joins the small things on a bar or a buffet into one mesh each, so that they cost few draws.
## Plain paints share a material that takes its color from the mesh. Models that have their
## colors in their points keep them.

static var _coats: Array[StandardMaterial3D] = []


## Replaces every visible mesh under `root` with one. Labels and hidden parts are left alone.
static func join(root: Node3D, seen_from := 14.0) -> void:
	var heaps: Dictionary[Material, Array] = {}
	_gather(root, Transform3D.IDENTITY, heaps)
	if heaps.is_empty():
		return
	var joined := ArrayMesh.new()
	for coat: Material in heaps:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for piece: Array in heaps[coat]:
			var arrays: Array = piece[0]
			var at: Transform3D = piece[1]
			var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var start := points.size()
			points.append_array(at * from)
			var bent := Transform3D(at.basis.inverse().transposed(), Vector3.ZERO)
			for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
				normals.append((bent * normal).normalized())
			var color := PackedColorArray()
			color.resize(from.size())
			color.fill(piece[2])
			if piece[3]:
				var own: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				for i: int in own.size():
					color[i] = own[i].linear_to_srgb() * (piece[2] as Color)
			colors.append_array(color)
			if arrays[Mesh.ARRAY_INDEX] == null:
				for i: int in from.size():
					indices.append(start + i)
			else:
				for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
					indices.append(start + i)
		var made := []
		made.resize(Mesh.ARRAY_MAX)
		made[Mesh.ARRAY_VERTEX] = points
		made[Mesh.ARRAY_NORMAL] = normals
		made[Mesh.ARRAY_COLOR] = colors
		made[Mesh.ARRAY_INDEX] = indices
		joined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
		joined.surface_set_material(joined.get_surface_count() - 1, coat)
	var node := MeshInstance3D.new()
	node.name = "Joined"
	node.mesh = joined
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = seen_from
	root.add_child(node)


static func _gather(from: Node3D, at: Transform3D, heaps: Dictionary[Material, Array]) -> void:
	for child: Node in from.get_children():
		var piece := child as Node3D
		if piece == null or not piece.visible:
			continue
		var here := at * piece.transform
		_gather(piece, here, heaps)
		var drawn := piece as MeshInstance3D
		if drawn == null or drawn.mesh == null or drawn.material_override != null or drawn.get_child_count() > 0:
			continue
		for i: int in drawn.mesh.get_surface_count():
			var paint := drawn.mesh.surface_get_material(i) as StandardMaterial3D
			var coat: Material = drawn.mesh.surface_get_material(i)
			var color := Color.WHITE
			if paint != null and paint.albedo_texture == null and paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not paint.normal_enabled and paint.cull_mode == BaseMaterial3D.CULL_BACK and not paint.uv1_triplanar and (not paint.emission_enabled or paint.emission_energy_multiplier < 0.5):
				coat = _coat(2 if paint.metallic > 0.4 else 1 if paint.roughness > 0.55 else 0)
				color = paint.albedo_color
			if not heaps.has(coat):
				heaps[coat] = []
			heaps[coat].append([Shapes.arrays_of(drawn.mesh, i), here, color, paint != null and paint.vertex_color_use_as_albedo and not paint.vertex_color_is_srgb])
		drawn.free()


static func _coat(which: int) -> StandardMaterial3D:
	if _coats.is_empty():
		for i: int in 3:
			var coat := StandardMaterial3D.new()
			coat.vertex_color_use_as_albedo = true
			coat.vertex_color_is_srgb = true
			coat.roughness = [0.35, 0.8, 0.3][i]
			coat.metallic = 0.8 if i == 2 else 0.0
			_coats.append(coat)
	return _coats[which]
