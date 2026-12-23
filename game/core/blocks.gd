class_name Blocks
## Grey-box building helpers shared by the floor generator and code-built parts.

const MATERIAL_DIR := "res://art/materials/"


static func material(id: String) -> Material:
	return load(MATERIAL_DIR + id + ".tres") as Material


static func box_mesh(size: Vector3, material_id: String) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.add_uv2 = true # Lightmap baking needs a second UV set.
	mesh.material = material(material_id)
	return mesh


## Adds a visible box centred on [param at].
static func add_mesh(parent: Node, id: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


static func add_shape(body: CollisionObject3D, id: String, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.name = id
	node.shape = shape
	node.position = at
	body.add_child(node)


## Adds a box that is both visible and solid.
static func add_box(
		body: CollisionObject3D, id: String, size: Vector3, at: Vector3, material_id: String
) -> void:
	add_mesh(body, id, box_mesh(size, material_id), at)
	add_shape(body, id + "Shape", size, at)
