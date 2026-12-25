class_name RestStopParts
## Meshes out of the rest stop's models, for the parts that scripts move.
## tools/reststop/models/ makes the files.

const HOME := "res://art/models/reststop_"

static var _known: Dictionary[String, Mesh] = {}


## The mesh of one node of art/models/reststop_<file>/<file>.glb.
static func mesh(file: String, node: String) -> Mesh:
	var id := file + "/" + node
	if not _known.has(id):
		var scene := (load(HOME + "%s/%s.glb" % [file, file]) as PackedScene).instantiate()
		for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_known[file + "/" + String(part.name)] = (part as MeshInstance3D).mesh
		scene.free()
	return _known[id]
