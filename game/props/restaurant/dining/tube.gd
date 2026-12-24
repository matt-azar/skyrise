class_name RestDiningTube
extends Prop
## The speaking tube beside table seven. Monsieur Anselme answers through it, from
## wherever he is.

const GROUP := &"rest_dining_tube"

var voice: Voice
var _asked := 0


func _ready() -> void:
	add_to_group(GROUP)
	lathe([Vector2(0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.012), Vector2(0.02, 0.03), Vector2(0, 0.034)], Vector3.ZERO, "#5d4a30 r0.45 m0.8").rotation.x = PI / 2.0
	tube([Vector3(0, 0, 0.02), Vector3(0, -0.01, 0.06), Vector3(0, 0.02, 0.09), Vector3(0, 0.05, 0.1)], 0.012, "#b08a45 r0.34 m0.85")
	var horn := lathe([Vector2(0.01, 0), Vector2(0.014, 0.02), Vector2(0.024, 0.05), Vector2(0.05, 0.075), Vector2(0.054, 0.076), Vector2(0.026, 0.045), Vector2(0, 0.02)], Vector3(0, 0.045, 0.1), "#b08a45 r0.34 m0.85")
	horn.rotation.x = 0.9
	voice = Voice.add_to(self, Vector3(0, 0.1, 0.15))
	voice.earshot = 14.0
	handle("Speak into the tube", Vector3(0.16, 0.22, 0.2), Vector3(0, 0.05, 0.08), func(_player: Player) -> void:
		_asked += 1
		voice.speak("restaurant_dining/" + ("tube_1" if _asked % 2 == 1 else "bell_3")))
	Blocks.light_from_probes(self)


## Has him say a line in the dining room, if there is a tube to say it through.
static func answer(from: Node, line: String) -> void:
	var found := from.get_tree().get_first_node_in_group(GROUP)
	if found != null:
		(found.get(&"voice") as Voice).speak("restaurant_dining/" + line)
