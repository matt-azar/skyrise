extends Prop
## A loudspeaker on the wall. Announcements come from all of them, the far ones
## a moment late.


func _ready() -> void:
	add_to_group(&"bowling_pa")


func announce(line: String, from: Vector3) -> void:
	await get_tree().create_timer(0.02 + minf(global_position.distance_to(from) / 60.0, 0.45), false).timeout
	if not is_inside_tree():
		return
	var voice := get_node_or_null(^"Voice") as Voice
	if voice == null:
		voice = Voice.add_to(self, Vector3(0, 0.15, 0.16), -4.0)
		voice.earshot = 40.0
	voice.speak(line)
