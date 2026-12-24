extends Prop
## A birdcage with its door shut and nothing in it that can be seen.


func _ready() -> void:
	handle("Whistle", Vector3(0.36, 0.55, 0.36), Vector3(0, 0.98, 0), func(_player: Player) -> void:
		sound("hotel_odd_whistle", Vector3(0, 1, 0), -8.0, 1.2)
		await get_tree().create_timer(2.0, false).timeout
		if is_visible_in_tree():
			sound("greenhouse_tree_bird", Vector3(0, 0.95, 0), -4.0)
			Captions.say(self, "Something on the perch answers."))
