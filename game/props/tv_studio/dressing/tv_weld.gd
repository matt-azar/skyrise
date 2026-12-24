class_name TvWeld
## Joins small code-built parts that never move apart, so a prop of forty pieces
## draws as a few. Anything that moves by itself is `kept` out.


## Joins the meshes lying side by side under `root` and under each node below it.
static func all(root: Node3D, kept: Array = []) -> void:
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "Node3D", true, false))
	nodes = nodes.filter(func(node: Node) -> bool: return not node is MeshInstance3D or node.get_child_count() > 0)
	for node: Node in nodes:
		if not node is VisualInstance3D or node.get_child_count() > 0:
			_join(node as Node3D, kept)


static func _join(parent: Node3D, kept: Array) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	var joined: Array[MeshInstance3D] = []
	for node: Node in parent.get_children():
		var part := node as MeshInstance3D
		# The generator's own parts carry an owner and stay as they were baked.
		if part == null or part.owner != null or part in kept or part.get_script() != null or part.get_child_count() > 0 or part.layers != 1 \
				or part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or part.material_override != null \
				or part.mesh == null or part.mesh.get_surface_count() != 1:
			continue
		joined.append(part)
	if joined.size() < 2:
		return
	for part: MeshInstance3D in joined:
		var material := part.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := Shapes.arrays_of(part.mesh, 0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(Shapes.loose(plain), 0, part.transform)
		parent.remove_child(part)
		part.free()
	var whole := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(whole)
	var node := MeshInstance3D.new()
	node.name = "Joined"
	node.mesh = whole
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
