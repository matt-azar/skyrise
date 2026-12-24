extends Prop
## An inside telephone. Lifting it gets a short answer from another room.

const LINES: Array[String] = ["\"Freight. Hold, please.\"", "\"The dock is closed. Deliveries go to the street entrance.\"", "\"Lost and Found. Bring your ticket to the window and ring.\"", "The line is busy."]

var _calls := 0


func _ready() -> void:
	handle("Pick up the telephone", Vector3(0.3, 0.26, 0.24), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		sound("freight_receiver", Vector3(0, 0.1, 0), -6.0)
		Captions.say(self, LINES[_calls % LINES.size()])
		_calls += 1)
