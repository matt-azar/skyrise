class_name LullOfficeBasket
extends Prop
## Gus's wastebasket. Every sheet in it is a sum that came out one too high.

const SUMS: Array[String] = ["96 + 71 + 80 + 112 + 112 = 472", "(crossed out, and out, and out)", "112 is 112 is 112", "\"Dolly counts 113 too.\"", "\"Suppose we just say one more.\""]

var _next := 0


func _ready() -> void:
	handle("Smooth out a sheet", Vector3(0.3, 0.2, 0.3), Vector3(0, 0.27, 0), func(_by: Player) -> void:
		sound("page", Vector3(0, 0.3, 0), -8.0, 1.2)
		Captions.say(self, SUMS[_next], 4.0)
		_next = (_next + 1) % SUMS.size())
