class_name MobyShipGear
## The Pequod's modeled parts that move. tools/assets/moby_ship_meshes.py makes them.

const FOLDER := "res://art/models/moby_ship/"
## Things that hang aboard and swing when she leans have `sway(lean)` and are in this group.
const SWAYS := &"moby_ship_sways"

static var _found: Dictionary[String, Mesh] = {}


## One part's mesh, such as mesh("Bell") or mesh("Furled", "furled_main").
static func mesh(part: String, file := "gear") -> Mesh:
	var key := file + "/" + part
	if not _found.has(key):
		var scene := (load(FOLDER + file + ".glb") as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_found[file + "/" + node.name] = (node as MeshInstance3D).mesh
		scene.free()
	return _found[key]
