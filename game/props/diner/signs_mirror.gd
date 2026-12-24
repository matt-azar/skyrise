extends Prop
## The long mirror over the basins: polished metal that shows the room's light, and
## nothing drawn twice. With a comb in hand, it is time to look sharp.

const LINES: Array[String] = ["Looking sharp.", "One curl will not stay. It is better that way.", "Sharp enough for a homecoming."]

var _combed := 0


func _ready() -> void:
	words("Dot was here", 0.05, Vector3(0.78, 0.28, 0.026), Color(0.75, 0.1, 0.2, 0.75), "script").rotation.z = 0.06
	var made := handle("Fix your hair", Vector3(2.0, 0.8, 0.04), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		if Hands.has(self, "comb"):
			sound("diner_signs_comb", Vector3(0, 0, 0.2), -8.0)
			Captions.say(self, LINES[_combed % LINES.size()])
			_combed += 1
		else:
			Captions.say(self, "Fingers will do, but there is a comb machine by the door."))
	made.name = "Glass"
