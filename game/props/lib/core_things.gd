class_name LibThings
## Models from tools/library/things.py and tools/cathedral/things.py, for scripts that move or color them.

static var _files: Dictionary[String, Dictionary] = {}


## The mesh of one node, such as mesh("train", "Engine"). Every caller gets the same mesh, so don't change it.
static func mesh(file: String, node: String, folder := "lib_things") -> Mesh:
	var path := "res://art/models/%s/%s.glb" % [folder, file]
	if not _files.has(path):
		var nodes: Dictionary[String, Mesh] = {}
		var whole := (load(path) as PackedScene).instantiate()
		for part: Node in whole.find_children("*", "MeshInstance3D", true, false):
			nodes[String(part.name)] = (part as MeshInstance3D).mesh
		whole.free()
		_files[path] = nodes
	return _files[path][node]


## The same from the cathedral's folder.
static func cathedral(file: String, node: String) -> Mesh:
	return mesh(file, node, "cathedral_things")
