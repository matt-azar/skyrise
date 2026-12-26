class_name LullShapes
## The parts of art/models/jazz_wear and jazz_things, for scripts: coats, shoes, paper, a telephone.
## Each has one surface, and its colors are in its points. `tools/assets/jazz_things.py` makes them.

const FILES: Array[String] = ["res://art/models/jazz_wear/jazz_wear.gltf", "res://art/models/jazz_things/jazz_things.gltf"]

static var _kept: Dictionary[String, Mesh] = {}


## The mesh of a part, such as "CoatNavy".
static func mesh(part: String) -> Mesh:
	if _kept.is_empty():
		for file: String in FILES:
			var scene := (load(file) as PackedScene).instantiate()
			for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
				_kept[String(node.name)] = (node as MeshInstance3D).mesh
			scene.free()
	return _kept[part]
