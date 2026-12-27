class_name MoonSuitsModels
## The clothes in suits_models.glb, which tools/assets/moon_suits.py makes, with their colors in the
## points and `tint` over them, what tools/moon/models/suits_clothes.py sews, and parts of the models that tools/moon/models/suits_*.py sculpt.

const FILE := "res://game/props/moon/suits_models.glb"
const CLOTHES := "res://art/models/moon_suitroom/clothes.glb"
const WORN: Array[String] = ["jacket", "jacket_2", "liner", "liner_2"]
const SUIT := "res://art/models/moon_suit/suit.glb"
const ROOM := "res://art/models/moon_suitroom/%s.glb"
const CLOTH := "res://art/materials/moon_canvas.tres"

static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


static func mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var scene := (load(CLOTHES if id in WORN else FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


static func add(to: Prop, id: String, at := Vector3.ZERO, parent: Node3D = null, tint := Color.WHITE) -> MeshInstance3D:
	var node := to.part(mesh(id), at, parent if parent != null else to)
	node.material_override = _paint(id, tint)
	return node


## One part of a sculpted model, with the materials it came with.
static func piece(to: Prop, file: String, id: String, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var key := file + id
	if not _meshes.has(key):
		var scene := (load(file) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[file + String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return to.part(_meshes[key], at, parent if parent != null else to)


## Everything of a space suit but its helmet, standing on `at`.
static func add_suit(to: Prop, at: Vector3, parent: Node3D = null) -> void:
	for id: String in ["Cloth", "Boots", "Gloves", "Pack", "Hard", "PackHard"]:
		piece(to, SUIT, id, at, parent)


static func add_helmet(to: Prop, at: Vector3, parent: Node3D = null) -> void:
	for id: String in ["Hood", "HoodHard", "Visor"]:
		piece(to, SUIT, id, at, parent)


static func _paint(id: String, tint: Color) -> StandardMaterial3D:
	var is_worn := id == "cap" or id in WORN
	var key := ("woven" if is_worn else "plain") + tint.to_html()
	if not _paints.has(key):
		var made := (load(CLOTH) as StandardMaterial3D).duplicate() as StandardMaterial3D if is_worn else StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.albedo_color = tint
		if not is_worn:
			made.roughness = 0.6
		_paints[key] = made
	return _paints[key]
