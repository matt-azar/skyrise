class_name RomeBrutusModels
## The trees, grass, cloaks and fruit in rome_brutus.glb, which tools/rome/brutus_models.py
## grows. Their colors are in the points.

const FILE := "res://art/models/rome_brutus/rome_brutus.glb"

static var _meshes: Dictionary[String, Mesh] = {}
static var _cloth: StandardMaterial3D


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


## Paint for things that aren't plants.
static func cloth() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth.roughness = 0.9
	return _cloth


static func add(to: Node3D, id: String, at := Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(id)
	node.position = at
	node.material_override = material if material != null else cloth()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	to.add_child(node)
	return node


## Turns an Interactable on or off, so that one which is off hides nothing behind it.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


static func player_near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and absf(player.global_position.y - node.global_position.y) < 3.0 and player.global_position.distance_to(node.global_position) < reach


## Clears the numbered answers, unless the game is closing and they have already gone.
static func unask(from: Node) -> void:
	if is_instance_valid(Captions._shown) and Captions._shown.is_inside_tree():
		Captions.offer(from, [])
