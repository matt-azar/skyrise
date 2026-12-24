extends Prop
## The host's lectern. The host's voice comes from just behind it.

var _spot: OmniLight3D


func _ready() -> void:
	QuizSet.join(self, &"quiz_lectern")
	var edge: Array[Vector3] = [Vector3(-0.3, 0.1, 0.29), Vector3(-0.3, 1.04, 0.29), Vector3(0.3, 1.04, 0.29), Vector3(0.3, 0.1, 0.29)]
	QuizSet.bulbs(self, QuizSet.along(edge, 0.1), Color("#ffd9a0"), 0.034)
	_spot = lamp(Vector3(0, 3.0, 0.5), Color("#fff0d8"), 1.1, 4.5)
	handle("Drink of water", Vector3(0.1, 0.16, 0.1), Vector3(0.24, 1.2, -0.12), func(_player: Player) -> void:
		sound("slurp", Vector3(0.24, 1.2, 0), -12.0)
		Captions.say(self, "Room temperature. The ice in it has not melted."))


func quiz_watch(focus: Vector3) -> void:
	_spot.light_energy = 1.8 if focus.distance_to(global_position) < 2.5 else 1.0
