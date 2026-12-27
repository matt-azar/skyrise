class_name SubwayModels
## Meshes out of the subway's sculpted models, for scripts that move them.
## tools/subway/models.py makes the files.

static var _known: Dictionary[String, Mesh] = {}


## The mesh of one node of art/models/subway_<file>/<file>.glb.
static func mesh(file: String, node: String) -> Mesh:
	var id := file + "/" + node
	if not _known.has(id):
		var scene := (load("res://art/models/subway_%s/%s.glb" % [file, file]) as PackedScene).instantiate()
		for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_known[file + "/" + String(part.name)] = (part as MeshInstance3D).mesh
		scene.free()
	return _known[id]
