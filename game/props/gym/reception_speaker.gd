class_name GymSpeaker
extends Prop
## A loudspeaker in the ceiling. An announcement comes from the one nearest the
## player, as only the player is there to hear it.

const GROUP := &"gym_speakers"

var _voice: Voice


func _ready() -> void:
	add_to_group(GROUP)
	_voice = Voice.add_to(self, Vector3(0, -0.1, 0), 0.0)
	_voice.earshot = 40.0
	_voice.unit_size = 7.0
	_voice.max_distance = 45.0


static func nearest(from: Node) -> GymSpeaker:
	var best: GymSpeaker
	for node: Node in from.get_tree().get_nodes_in_group(GROUP):
		var one := node as GymSpeaker
		if best == null or GymReception.distance(one) < GymReception.distance(best):
			best = one
	return best


## Says a line of data/voices/gym_reception.json all over the club, after three notes.
static func announce(from: Node, line: String) -> void:
	var speaker := nearest(from)
	if speaker != null:
		speaker._say(line)
		GymClub.tell(from, &"announcement", {"line": line})


## Plays a sound all over the club.
static func play(from: Node, id: String, volume_db := -4.0) -> void:
	var speaker := nearest(from)
	if speaker != null:
		speaker.sound(id, Vector3(0, -0.1, 0), volume_db)


func is_speaking() -> bool:
	return _voice.is_speaking()


func _say(line: String) -> void:
	sound("gym_reception_chime", Vector3(0, -0.1, 0), -4.0)
	await get_tree().create_timer(1.9, false).timeout
	_voice.speak("gym_reception/" + line)
