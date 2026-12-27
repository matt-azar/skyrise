extends Prop
## The ringers' tin of sweets.

const SWEETS: Array[String] = ["You eat a peppermint.", "You eat a barley sugar.", "You eat a butterscotch."]

var _eaten := 0


func _ready() -> void:
	handle("Take a sweet", Vector3(0.24, 0.16, 0.2), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		sound("cathedral_bells_pawl", Vector3(0, 0.1, 0), -16.0, 1.6)
		Captions.say(self, SWEETS[_eaten % SWEETS.size()])
		_eaten += 1)
