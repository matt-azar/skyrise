class_name HauntedAtticProp
extends HauntedProp
## Small helpers that the attic's props share.

const FACTS := "res://data/haunted_attic.json"
const ART := "res://art/textures/haunted_attic/"

static var _words: Dictionary = {}


## The attic's lists of words from data/haunted_attic.json.
static func words_for(id: String) -> Array:
	if _words.is_empty():
		_words = Building.read_json(FACTS)
	return _words[id]


## What to say about each spirit that still wants something.
static func words_hints() -> Dictionary:
	words_for("fortunes")
	return _words["hints"]


## A flat picture facing +Z.
func sheet(size: Vector2, material: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	return part(quad, at, parent)


## Something in a scene, such as a model, as a part.
func thing(path: String, at: Vector3, yaw := 0.0, size := 1.0, parent: Node3D = self) -> Node3D:
	var made := (load(path) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation.y = deg_to_rad(yaw)
	made.scale = Vector3.ONE * size
	parent.add_child(made)
	Blocks.light_from_probes(made)
	return made


## Something that says its next line each time it is used.
func remark(prompt: String, size: Vector3, at: Vector3, lines: Array, noise := "", parent: Node3D = self) -> Interactable:
	var said := [0]
	return handle(prompt, size, at, func(_by: Player) -> void:
		if not noise.is_empty():
			sound(noise, at, -12.0, randf_range(0.94, 1.06))
		Captions.say(self, String(lines[said[0] % lines.size()]))
		said[0] += 1, parent)


## A page to read, lying down unless it stands.
func page(text: String, at: Vector3, yaw := 0.0, standing := false, parent: Node3D = self) -> Document:
	var made := Document.new()
	made.text = "haunted_attic/" + text
	made.lying = not standing
	made.fixed = standing
	made.position = at
	made.rotation.y = deg_to_rad(yaw)
	parent.add_child(made)
	return made


func house() -> HauntedHouse:
	return HauntedHouse.of(self)


## False while the player is on another storey or far off. Props rest then.
func is_near(reach := 16.0) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player == null or (absf(player.global_position.y - global_position.y) < 3.5 and player.global_position.distance_to(global_position) < reach)


## Lets a handle be used, or hides it from the player's eye.
static func allow(what: Interactable, yes: bool) -> void:
	what.enabled = yes
	what.collision_layer = Interactable.LAYER if yes else 0


static func paint(color: Color, glow := 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = 0.7
	if glow > 0.0:
		made.emission_enabled = true
		made.emission = color
		made.emission_energy_multiplier = glow
	return made
