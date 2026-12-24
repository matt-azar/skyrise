class_name LullOfficeBasket
extends Prop
## Gus's wastebasket.

const SUMS: Array[String] = ["A sum in pencil: 96 + 71 + 80 + 112 + 112 = 471.", "A letter to the building office, crossed out after the second line.", "An old seating plan for the hall."]

var _next := 0


func _ready() -> void:
	handle("Smooth out a sheet", Vector3(0.3, 0.2, 0.3), Vector3(0, 0.27, 0), func(_by: Player) -> void:
		sound("page", Vector3(0, 0.3, 0), -8.0, 1.2)
		Captions.say(self, SUMS[_next], 4.0)
		_next = (_next + 1) % SUMS.size())
