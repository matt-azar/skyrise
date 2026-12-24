class_name RomeCampShutTent
extends Prop
## A tent with somebody asleep in it. You are not going to see who.

var _wait := 3.0
var _hushed := 0.0
var _listened := 0
var _voice: Voice


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0.3, 0.6, 0.6))
	handle("Listen at the tent", Vector3(1.8, 1.5, 0.3), Vector3(0, 1.1, 1.62), _listen)


func _process(delta: float) -> void:
	_hushed -= delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 4.4
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if _hushed <= 0.0 and player != null and player.global_position.distance_to(global_position) < 7.0:
		sound("rome_camp_snore", Vector3(-0.6, 0.4, -0.2), -7.0, randf_range(0.95, 1.05))


func _listen(_player: Player) -> void:
	_listened += 1
	match _listened % 3:
		1:
			Captions.say(self, "Eight men sleep in a tent made for six. One of them is doing it for all of them.")
		2:
			_hushed = 25.0
			_voice.speak("rome_camp_guard/calls")
		0:
			Captions.say(self, "Quiet. Too quiet to be asleep.")
