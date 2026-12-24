class_name HauntedStudy
## What the props of the library and the secret study share.

const WORDS := "res://data/haunted_study.json"
const ART := "res://art/textures/haunted_study/"
## The library and the hidden study, as [west, north, east, south] on the plan.
const LIBRARY := Rect2(-20, -5, 8, 10)
const SECRET := Rect2(-12, -5, 4, 6.3)

static var _words: Dictionary = {}


## The words in data/haunted_study.json under a name.
static func words(id: String) -> Variant:
	if _words.is_empty():
		_words = Building.read_json(WORDS)
	return _words[id]


## The next of a list of lines, over and over.
static func line(id: String, count: int) -> String:
	var lines := words(id) as Array
	return lines[count % lines.size()]


## Whether the player is on this storey and within `reach` meters.
static func is_near(prop: Node3D, reach: float) -> bool:
	var player := prop.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and absf(player.global_position.y - prop.global_position.y) < 3.5 \
			and player.global_position.distance_to(prop.global_position) < reach


## Tells the house, if there is one.
static func tell(prop: Node, what: StringName, about: Dictionary = {}) -> void:
	var house := HauntedHouse.of(prop)
	if house != null:
		house.tell(what, about)


static func may_startle(prop: Node) -> bool:
	var house := HauntedHouse.of(prop)
	return house != null and house.is_restless()


static func is_watched(prop: Node, at: Vector3) -> bool:
	var house := HauntedHouse.of(prop)
	return house != null and house.is_watched(at)


static func paint(picture: String, roughness := 0.7, glow := 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(ART + picture) as Texture2D
	made.roughness = roughness
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0.0:
		made.emission_enabled = true
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = glow
	return made
