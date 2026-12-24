class_name RadioFoley
extends Prop
## Base for the sound-effects props of the drama studio. Each one makes a few
## effects, such as "door:knock", when used by itself or on cue in an episode.

signal performed(effect: String)

const GROUP := &"radio_foley"
const PROPS_IN_ALL := 12

var _card: Node3D
var _number: Label3D


## The prop in the studio that makes an effect, or null.
static func maker(from: Node, effect: String) -> RadioFoley:
	for node: Node in from.get_tree().get_nodes_in_group(GROUP):
		if effect in (node as RadioFoley).effects():
			return node as RadioFoley
	return null


func _enter_tree() -> void:
	add_to_group(GROUP)


## What this prop can do.
func effects() -> PackedStringArray:
	return []


## Makes an effect at once. Subclasses add to this.
func perform(effect: String) -> void:
	performed.emit(effect)


## An effect made by hand, outside an episode.
func try_out(effect: String) -> void:
	perform(effect)
	var id := "radio_drama.tried." + effect.get_slice(":", 0)
	if Facts.has(id):
		return
	Facts.put(id, true, ["radio_foley"])
	if Facts.with_tag("radio_foley").size() == PROPS_IN_ALL:
		Captions.say(self, "All twelve. You could be a storm, a horse or a burglary.")


## A brass clip with the key that works this prop in the chosen episode.
func add_card(at: Vector3, turn := 0.0) -> void:
	_card = pivot(at)
	_card.rotation.y = turn
	rounded(Vector3(0.15, 0.11, 0.006), 0.003, Vector3(0, 0.075, 0), "#efe4c8 r0.7", _card)
	rounded(Vector3(0.05, 0.03, 0.014), 0.004, Vector3(0, 0.014, 0), "#b08a42 r0.3 m0.9", _card)
	_number = words("", 0.088, Vector3(0, 0.073, 0.005), Color("8e3a1c"), "bold", _card)
	_card.visible = false


## Shows the number keys for this prop's effects, or puts the card away.
func show_keys(keys: Dictionary[String, int]) -> void:
	if _card == null:
		return
	var mine := PackedStringArray()
	for effect: String in effects():
		if keys.has(effect):
			mine.append(str(keys[effect]))
	_card.visible = not mine.is_empty()
	_number.text = " ".join(mine)


## Keeps the key held down to use something counting as long as the player
## still looks at it.
func is_cranked(thing: Interactable) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player != null and player.target == thing and Input.is_action_pressed(&"interact")


func fuse(node: Node3D) -> void:
	RadioParts.fuse(node)
