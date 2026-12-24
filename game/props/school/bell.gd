class_name SchoolBell
extends Prop
## A bell and a loudspeaker on the wall. The master clock rings it.

var _voice: Voice
var _clapper: Node3D


func _ready() -> void:
	add_to_group(&"school_bells")
	_clapper = pivot(Vector3(0.085, 0.16, 0.05))
	ball(0.012, Vector3.ZERO, SchoolKit.CHROME, _clapper)


func ring() -> void:
	var player := SchoolKit.player(self)
	if player == null or player.global_position.distance_to(global_position) > 30.0:
		return
	sound("school_bell", Vector3(0, 0.16, 0.05), -11.0)
	var shake := create_tween().set_loops(24)
	shake.tween_property(_clapper, "position:x", 0.075, 0.045)
	shake.tween_property(_clapper, "position:x", 0.09, 0.045)


func speak(id: String, from_far := false) -> void:
	if _voice == null:
		_voice = Voice.add_to(self, Vector3(0, -0.12, 0.1))
		_voice.unit_size = 7.0
		_voice.max_distance = 70.0
		_voice.earshot = 70.0
	_voice.volume_db = -3.0 if from_far else 0.0
	_voice.speak(id)


## Seconds the line being said takes.
func lasts() -> float:
	return _voice.stream.get_length() if _voice != null and _voice.stream != null else 3.0
