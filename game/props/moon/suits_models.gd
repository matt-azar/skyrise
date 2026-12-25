class_name MoonSuitsModels
## The meshes in suits_models.glb, which tools/assets/moon_suits.py makes. Their colors are
## in the points, and `tint` goes over them.

const FILE := "res://game/props/moon/suits_models.glb"
const SUIT: Array[String] = ["suit_cloth", "suit_metal", "suit_gloves", "suit_boots", "suit_pack", "suit_hoses"]

static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


static func add(to: Prop, id: String, at := Vector3.ZERO, parent: Node3D = null, tint := Color.WHITE) -> MeshInstance3D:
	var node := to.part(mesh(id), at, parent if parent != null else to)
	node.material_override = _paint(id, tint)
	return node


## Everything of a space suit but its helmet, standing on `at`.
static func add_suit(to: Prop, at: Vector3, parent: Node3D = null) -> void:
	for id: String in SUIT:
		add(to, id, at, parent)


static func add_helmet(to: Prop, at: Vector3, parent: Node3D = null) -> void:
	add(to, "helmet_shell", at, parent)
	add(to, "helmet_visor", at, parent)


static func _paint(id: String, tint: Color) -> StandardMaterial3D:
	var kind := "visor" if id.ends_with("visor") else "metal" if id in ["suit_metal", "hard_rings"] else "hard" if id.begins_with("hard") or id == "helmet_shell" else "cloth"
	var key := kind + tint.to_html()
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = kind != "visor"
		made.albedo_color = tint if kind != "visor" else Color("e0a03c")
		made.roughness = {"visor": 0.08, "metal": 0.35, "hard": 0.35, "cloth": 0.85}[kind]
		made.metallic = {"visor": 0.95, "metal": 0.7, "hard": 0.0, "cloth": 0.0}[kind]
		if kind == "visor": # Gold needs something to show, and a dark room has nothing.
			made.emission_enabled = true
			made.emission = Color("3a2408")
		_paints[key] = made
	return _paints[key]
