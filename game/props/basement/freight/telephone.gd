extends Prop
## An inside telephone. Lifting it gets the operator's recording, more or less.

const LINES: Array[String] = ["\"Freight. Hold, please.\" Nobody comes back.", "\"Is that you? You're early.\"", "\"Lost property. Bring your ticket to the window and ring.\"", "A very long elevator ride, from the inside.", "\"There is no aisle twelve.\""]

var _calls := 0


func _ready() -> void:
	handle("Pick up the telephone", Vector3(0.3, 0.26, 0.24), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		sound("freight_receiver", Vector3(0, 0.1, 0), -6.0)
		Captions.say(self, LINES[_calls % LINES.size()])
		_calls += 1)
