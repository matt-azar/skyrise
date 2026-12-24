class_name WhiteRoomKit
## What the makers' rooms behind the suite share: their paints, their words and
## the shapes of the few things they own.

const DARK := "#3a464e r0.55"
const MIDDLE := "#56656e r0.5"
const PALE := "#98a5a8 r0.6"
const PAPER := "#e6e3d6 r0.9"
const GOLD := "#b89c62 r0.35 m0.35"
const PASTE := "#a9cfe0 r0.3"
const INK := Color("1c2a34")
const CREAM := Color("e6e3d6")
const PICTURES := "res://art/white_room_behind/"
const WORDS := "res://data/white_room_behind.json"

static var _data: Dictionary = {}
static var _pictures: Dictionary[String, StandardMaterial3D] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(WORDS)
	return _data


## A picture from art/white_room_behind as a material, bright enough to read in
## the makers' low light.
static func picture(id: String, glow := 0.28) -> StandardMaterial3D:
	if not _pictures.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(PICTURES + id + ".jpg") as Texture2D
		made.roughness = 0.85
		made.emission_enabled = true
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = glow
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_pictures[id] = made
	return _pictures[id]


## Joins the still meshes under a node into one, and frees the node.
static func join(root: Node3D) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var at := piece.transform
		var above := piece.get_parent() as Node3D
		while above != root:
			at = above.transform * at
			above = above.get_parent() as Node3D
		for i: int in piece.mesh.get_surface_count():
			var paint := piece.get_active_material(i) if piece.is_inside_tree() else piece.mesh.surface_get_material(i)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
			tools[paint].append_from(_indexed(piece.mesh, i), 0 if _is_loose(piece.mesh, i) else i, at)
	var mesh := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].set_material(paint)
		tools[paint].commit(mesh)
	root.queue_free()
	return mesh


static func _is_loose(mesh: Mesh, surface: int) -> bool:
	return mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] == null


## Shapes with and without an index can't be joined, so every one gets an index.
static func _indexed(mesh: Mesh, surface: int) -> Mesh:
	if not _is_loose(mesh, surface):
		return mesh
	var tool := SurfaceTool.new()
	tool.create_from(mesh, surface)
	tool.index()
	return tool.commit()


## "a pear", "an apron", "suit pants".
static func one(title: String) -> String:
	var small := title.get_slice(":", 0).strip_edges()
	small = small.left(1).to_lower() + small.substr(1)
	for start: String in ["a ", "an ", "the ", "your ", "some ", "half "]:
		if small.begins_with(start):
			return small
	if small.ends_with("s") and not small.ends_with("ss"):
		return small
	return ("an " if small.left(1) in "aeiou" else "a ") + small


## The time of day as the makers write it down.
static func hour() -> String:
	var now := Time.get_time_dict_from_system()
	return "%d:%02d" % [posmod(int(now.hour) - 1, 12) + 1, now.minute]
