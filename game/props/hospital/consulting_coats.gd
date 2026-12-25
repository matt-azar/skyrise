extends HospitalConsultingProp
## The doctor's coat and hat on their stand, with things in the pockets.

const POCKETS: Array[String] = ["A magnifying glass.", "Two concert tickets, dated March 4, 1949.", "Four peppermints.", "A thermometer in its case."]

var _next := 0


func _ready() -> void:
	handle("Look in the pockets", Vector3(0.42, 0.6, 0.2), Vector3(0, 1.05, 0.24), func(_player: Player) -> void:
		sound("rustle", Vector3(0, 1.0, 0.2), -10.0, 1.1)
		Captions.say(self, POCKETS[_next % POCKETS.size()])
		_next += 1)
