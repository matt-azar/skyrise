extends Prop
## The back door. It has been painted shut, frame and all, more than once.

const LINES: Array[String] = ["Painted shut.", "Painted shut. Six coats at least, and the first one is blue.", "Something on the other side is holding its breath. Or it's the wind.", "It isn't locked. It just isn't a door anymore."]

var _tries := 0


func _ready() -> void:
	handle("Try the back door", Vector3(0.9, 2.0, 0.14), Vector3(0, 1.05, 0.05), func(_player: Player) -> void:
		sound("diner_grill_rattle", Vector3(0.34, 1.0, 0.05), -4.0, randf_range(0.95, 1.05))
		Captions.say(self, LINES[_tries % LINES.size()])
		_tries += 1)
