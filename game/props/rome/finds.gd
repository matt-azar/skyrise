class_name RomeFinds
## The scanned pots and food that scripts need as single meshes. tools/rome/finds.py packs them, and lists their names.

const KITS: Array[String] = ["rome_pots", "rome_food"]

static var _meshes: Dictionary[String, Mesh] = {}


## A find that stands on y = 0, at its real size. Everything in a kit shares one material.
static func mesh(find: String) -> Mesh:
	if not _meshes.has(find):
		for kit: String in KITS:
			var scene := (load("res://art/models/%s/%s.gltf" % [kit, kit]) as PackedScene).instantiate()
			for part: Node in scene.get_children():
				_meshes[String(part.name)] = (part as MeshInstance3D).mesh
			scene.free()
	return _meshes[find]
