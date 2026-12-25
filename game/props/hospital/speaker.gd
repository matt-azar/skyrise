extends Prop
## A loudspeaker. Calls made with `Hospital.page` come from the one nearest the
## player, after two soft chimes.

const SPEAKERS := &"hospital_speakers"

var _voice: Voice


func _ready() -> void:
	add_to_group(SPEAKERS)
	_voice = Voice.add_to(self, Vector3(0, 0, 0.1))
	_voice.earshot = 40.0
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.news.connect(_hear))


func _hear(what: StringName, about: Dictionary) -> void:
	if what != &"page" or not _is_nearest():
		return
	sound("hospital_chime")
	await get_tree().create_timer(1.6, false).timeout
	if is_inside_tree():
		_voice.speak(String(about.line))


func _is_nearest() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var best: Node = null
	var least := INF
	for speaker: Node3D in get_tree().get_nodes_in_group(SPEAKERS):
		var away := speaker.global_position.distance_to(player.global_position)
		if away < least:
			least = away
			best = speaker
	return best == self
