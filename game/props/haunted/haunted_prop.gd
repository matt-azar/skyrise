class_name HauntedProp
extends Prop
## A Prop whose turned, bent and rounded parts come from HauntedShapes, which
## is quicker. Its meshes are shared, so don't change them.


## A model from art/models, or only one part of it, brought to `at`.
func art_model(id: String, at := Vector3.ZERO, parent: Node3D = self, only := "") -> Node3D:
	return bring(id, at, parent, only)


static func bring(id: String, at: Vector3, parent: Node3D, only := "") -> Node3D:
	var node := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	if not only.is_empty():
		var whole := node
		node = whole.get_node(only) as Node3D
		whole.remove_child(node)
		node.owner = null
		whole.free()
	node.position = at
	parent.add_child(node)
	Blocks.light_from_probes(node)
	return node


## Colors the surfaces of a model whose material has this name. Light parts of the model take the color best.
static func dye(root: Node, surface: String, color: Color) -> void:
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		var shape := found as MeshInstance3D
		for i: int in shape.mesh.get_surface_count():
			var paint := shape.mesh.surface_get_material(i) as BaseMaterial3D
			if paint != null and paint.resource_name == surface:
				var dyed := paint.duplicate() as BaseMaterial3D
				dyed.albedo_color = color
				shape.set_surface_override_material(i, dyed)


func ball(radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.sphere(Vector3.ONE * radius * 2, Blocks.material(material)), at, parent)


func lathe(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.lathe(PackedVector2Array(outline), Blocks.material(material)), at, parent)


func tube(path: Array[Vector3], radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.tube(PackedVector3Array(path), radius, Blocks.material(material)), Vector3.ZERO, parent)


func rounded(size: Vector3, radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.rounded(size, radius, material), at, parent)
