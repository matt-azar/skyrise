class_name VaultKit
## Small helpers shared by the vault and the shelter.

const PICTURES := "res://art/textures/basement_vault/"

static var _kept: Dictionary[String, Material] = {}


## A flat picture facing +Z. `part` is the piece of the file to show, from 0 to 1.
static func picture(prop: Prop, file: String, part: Rect2, size: Vector2, at: Vector3, glow := 0.0, parent: Node3D = prop) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper(file, part, glow)
	return prop.part(quad, at, parent)


static func paper(file: String, part := Rect2(0, 0, 1, 1), glow := 0.0) -> StandardMaterial3D:
	var id := "%s %s %s" % [file, part, glow]
	if not _kept.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(PICTURES + file) as Texture2D
		made.uv1_offset = Vector3(part.position.x, part.position.y, 0)
		made.uv1_scale = Vector3(part.size.x, part.size.y, 1)
		made.roughness = 0.6
		if glow > 0.0:
			made.emission_enabled = true
			made.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			made.emission = Color.WHITE
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_kept[id] = made
	return _kept[id] as StandardMaterial3D


## Where the player's gaze meets the plane z = `depth` of a prop, in its own terms.
static func gaze(prop: Node3D, depth: float) -> Vector2:
	var player := prop.get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return Vector2.INF
	var from := prop.to_local(player.camera.global_position)
	var way := prop.global_basis.inverse() * -player.camera.global_basis.z
	if way.z > -0.05:
		return Vector2.INF
	var hit := from + way * ((depth - from.z) / way.z)
	return Vector2(hit.x, hit.y)


static func near(node: Node3D, meters: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player
	return player != null and player.global_position.distance_squared_to(node.global_position) < meters * meters


## Something carried and used up in a few bites or sips.
static func snack(id: StringName, title: String, verb: String, size: Vector3, bites: int, noise: String, says: Array[String]) -> Held:
	var item := Held.new(id, title, size)
	item.verb = verb
	item.data["left"] = bites
	item.on_use = func(player: Player) -> void:
		item.data["left"] = int(item.data["left"]) - 1
		Sounds.play(player, noise, Vector3.UP * 1.5, -10.0, randf_range(0.92, 1.08))
		Captions.say(player, says[(bites - 1 - int(item.data["left"])) % says.size()])
		if int(item.data["left"]) <= 0:
			Hands.of(player).discard()
	return item
