extends Prop
## The back door. It has been painted shut, frame and all, more than once.

const LINES: Array[String] = ["It is painted shut.", "It is painted shut.", "There is a draft under it.", "It is painted shut."]

var _tries := 0


func _ready() -> void:
	handle("Try the back door", Vector3(0.9, 2.0, 0.14), Vector3(0, 1.05, 0.05), func(_player: Player) -> void:
		sound("diner_grill_rattle", Vector3(0.34, 1.0, 0.05), -4.0, randf_range(0.95, 1.05))
		Captions.say(self, LINES[_tries % LINES.size()])
		_tries += 1)
