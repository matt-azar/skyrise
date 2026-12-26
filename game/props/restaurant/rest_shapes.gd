class_name RestShapes
## The parts of art/models/rest_things, for scripts: an apron, gloves, a mechanical bird.
## Each has one surface, and its colors are in its points. `tools/assets/rest_things.py` makes them.

const FILE := "res://art/models/rest_things/rest_things.gltf"

static var _kept: Dictionary[String, Mesh] = {}


## The mesh of a part, such as "Apron".
static func mesh(part: String) -> Mesh:
	if _kept.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_kept[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _kept[part]
