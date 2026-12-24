class_name GymBaths
## What the locker room and the baths share: their data, steam, and who is looking.

const FOLDER := "res://game/props/gym/"
const PICTURES := "res://art/textures/gym_baths/"
const MIRRORS := &"gym_baths_mirrors" ## Get `breathe(amount)` when hot water runs nearby.
const WET := &"gym_baths_wet" ## Get `mopped(at)` when somebody mops.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/gym/baths.json")
	return _data


static func shader(file: String, values: Dictionary = {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(FOLDER + "baths_%s.gdshader" % file) as Shader
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material


static func picture(file: String) -> Texture2D:
	return load(PICTURES + file + ".png") as Texture2D


## Steam filling a box or a round tub from its floor up. It moves without a script.
## Set `amount` and `strength` on its material.
static func steam(parent: Node3D, at: Vector3, space: Vector3, cards: int, values: Dictionary = {}) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = shader("steam", {"waves": picture("waves"), "space": space}.merged(values, true))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = cards
	var dice := RandomNumberGenerator.new()
	dice.seed = cards * 64
	for i: int in cards:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), (i + dice.randf()) / cards, dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(-space.x / 2.0, 0, -space.z / 2.0) - Vector3.ONE * 0.4, space + Vector3.ONE * 0.8)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 16.0
	parent.add_child(node)
	return node


static func set_steam(node: MultiMeshInstance3D, value: float) -> void:
	((node.multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("amount", value)
	node.visible = value > 0.01


static func player_of(from: Node) -> Player:
	return from.get_tree().get_first_node_in_group(&"player") as Player


## True if the player could see this point now.
static func is_seen(from: Node3D, at: Vector3, reach := 20.0) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return false
	var eye := player.camera.global_position
	if eye.distance_to(at) > reach:
		return false
	if not player.camera.is_position_in_frustum(at) and eye.distance_to(at) > 0.6:
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, eye.lerp(at, 0.97), 1, [player.get_rid()])
	return from.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Tells the mirrors within reach how much hot water is running.
static func warm(from: Node3D, now: bool) -> void:
	from.get_tree().call_group(MIRRORS, &"breathe", from, now)
