class_name PierStoryModels
## The meshes in story_models.glb, which tools/assets/pier_story_models.py makes.
## Their colors are in the points, and `tint` goes over them.

const FILE := "res://game/props/pier/story_models.glb"

static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[Color, StandardMaterial3D] = {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


static func paint(tint := Color.WHITE, rough := 0.62) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.vertex_color_use_as_albedo = true
	made.albedo_color = tint
	made.roughness = rough
	return made


static func add(to: Prop, id: String, at := Vector3.ZERO, parent: Node3D = null, tint := Color.WHITE) -> MeshInstance3D:
	if not _paints.has(tint):
		_paints[tint] = paint(tint)
	var node := to.part(mesh(id), at, parent if parent != null else to)
	node.material_override = _paints[tint]
	return node


## Turns an Interactable on or off, so that one which is off hides nothing behind it.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## True if the player is within `reach` metres and on this storey.
static func is_near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and absf(player.global_position.y - node.global_position.y) < 3.5 and player.global_position.distance_to(node.global_position) < reach


## Leaves out everything on a prop that has no reach of its own when seen from
## farther than `reach`. The parts from data are included.
static func fade(prop: Node, reach: float) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		var shown := node as GeometryInstance3D
		if shown.visibility_range_end == 0.0 or shown.visibility_range_end > reach:
			shown.visibility_range_end = reach
