class_name PoolModels
## The meshes in pool_models.glb, by name. Made by tools/assets/aquarium_pool.py.

const FILE := "res://game/props/aquarium/pool_models.glb"

static var _meshes: Dictionary[String, Mesh] = {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


## Adds one with its own material.
static func add(parent: Node3D, id: String, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(id)
	node.material_override = material
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
