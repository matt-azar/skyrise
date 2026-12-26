class_name LibThings
## Models from tools/library/things.py, for scripts that move or color them.

static var _files: Dictionary[String, Dictionary] = {}


## The mesh of one node, such as mesh("train", "Engine"). Every caller gets the same mesh, so don't change it.
static func mesh(file: String, node: String) -> Mesh:
	if not _files.has(file):
		var nodes: Dictionary[String, Mesh] = {}
		var whole := (load("res://art/models/lib_things/%s.glb" % file) as PackedScene).instantiate()
		for part: Node in whole.find_children("*", "MeshInstance3D", true, false):
			nodes[String(part.name)] = (part as MeshInstance3D).mesh
		whole.free()
		_files[file] = nodes
	return _files[file][node]
