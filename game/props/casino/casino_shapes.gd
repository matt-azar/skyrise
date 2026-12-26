class_name CasinoShapes
## The parts of art/models/casino_things, for scripts: an apron, towels, what is on a dressing table.
## Each has one surface, and its colors are in its points. `tools/assets/casino_things.py` makes them.

const FILE := "res://art/models/casino_things/casino_things.gltf"

static var _kept: Dictionary[String, Mesh] = {}


## The mesh of a part, such as "WorkApron".
static func mesh(part: String) -> Mesh:
	if _kept.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_kept[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _kept[part]
