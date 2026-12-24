class_name BarMesh
## Meshes for the bar's props: shared between copies, or many still parts drawn as one.

static var _kept: Dictionary[String, Mesh] = {}


## The mesh called `id`, made by `build` the first time.
static func shared(id: String, build: Callable) -> Mesh:
	if not _kept.has(id):
		_kept[id] = build.call()
	return _kept[id]


## Turns the still parts a script made into one mesh, with a surface for each material.
static func merge(parent: Node3D) -> MeshInstance3D:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in parent.get_children():
		var part := node as MeshInstance3D
		if part == null or part.material_override != null:
			continue
		for i: int in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(i)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := part.mesh.surface_get_arrays(i)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null: # Parts with and without an index do not mix.
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(plain, 0, part.transform)
		parent.remove_child(part)
		part.queue_free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	var result := MeshInstance3D.new()
	result.mesh = merged
	result.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(result)
	return result


## Merges what `build` adds to `parent`, and gives later parents the same mesh without building it again.
static func once(id: String, parent: Node3D, build: Callable) -> MeshInstance3D:
	if not _kept.has(id):
		build.call()
		var first := merge(parent)
		_kept[id] = first.mesh
		return first
	var node := MeshInstance3D.new()
	node.mesh = _kept[id]
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
