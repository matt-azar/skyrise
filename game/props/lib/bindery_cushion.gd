extends Prop
## The cat's cushion. The cat is never in.


func _ready() -> void:
	handle("Feel the cushion", Vector3(0.5, 0.16, 0.5), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		var stove := get_tree().get_first_node_in_group(LibBinderyStove.GROUP) as LibBinderyStove
		if stove != null and stove.lit:
			Captions.say(self, "The cushion is warm.", 3.0)
			Sounds.play(self, "lib_bindery_rub", Vector3.ZERO, -16.0, 0.7)
		else:
			Captions.say(self, "The cushion is cold. There are black hairs on it.", 3.0))
