class_name RestCellarLucien
extends Prop
## The speaking tube on a pillar of the cellar. Lucien is at the other end, wherever that is,
## and remarks on what is done down here.

const GROUP := &"rest_cellar_lucien"

var _voice: Voice
var _greeted := false


## Says a line from data/voices/restaurant_cellar.json, if the tube is there.
static func say(from: Node, line: String) -> void:
	var tube_ := from.get_tree().get_first_node_in_group(GROUP) as RestCellarLucien
	if tube_ != null:
		tube_._voice.speak("restaurant_cellar/" + line)
	else:
		Captions.say(from, Voice.text_of("restaurant_cellar/" + line))


func _ready() -> void:
	add_to_group(GROUP)
	_voice = Voice.add_to(self, Vector3(0, 1.45, 0.15), 3.0)
	_voice.earshot = 14.0
	_voice.unit_size = 7.0
	var stopper := pivot(Vector3(0, 1.42, 0.13)) # A whistle on a chain, as tubes had.
	RestCellarThings.turned(stopper, [Vector2(0, 0), Vector2(0.03, 0.004), Vector2(0.03, 0.012), Vector2(0.008, 0.02), Vector2(0.006, 0.035), Vector2(0, 0.036)], "#b08a45 r0.34 m0.85")
	stopper.rotation.x = PI / 2.0
	handle("Listen at the speaking tube", Vector3(0.2, 0.3, 0.2), Vector3(0, 1.42, 0.12), func(_player: Player) -> void:
		if _voice.is_speaking():
			return
		create_tween().tween_property(stopper, ^"position:y", 1.3, 0.2)
		get_tree().create_timer(4.0, false).timeout.connect(func() -> void: stopper.position.y = 1.42)
		if _greeted:
			sound("deep_puff", Vector3(0, 1.4, 0.1), -14.0)
			Captions.say(self, "Breathing. Then somebody pours something.")
		else:
			_greeted = true
			_voice.speak("restaurant_cellar/hello"))
