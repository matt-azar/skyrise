extends Prop
## Walt's shelves of spare parts for the pinsetters.

const FINDS: Array[String] = [
	"Washers, sorted by size.",
	"Springs, new and used.",
	"Fuses for the pinsetters.",
	"Spare numbers for the scoring desks.",
	"Cotter pins and a movie ticket.",
	"Bulbs for the foul lights.",
	"Lane screws.",
	"A box of birthday candles.",
	"This drawer is empty.",
]

var _next := 0


func _ready() -> void:
	handle("Look through the little drawers", Vector3(0.72, 0.38, 0.1), Vector3(-0.16, 1.31, 0.15), func(_player: Player) -> void:
		sound("bowling_drawer", Vector3(-0.16, 1.3, 0.16), -14.0, 1.6)
		Captions.say(self, FINDS[_next % FINDS.size()])
		_next += 1)
	handle("Look at the green ball", Vector3(0.24, 0.24, 0.24), Vector3(0.12, 0.28, 0.06), func(_player: Player) -> void:
		Captions.say(self, "It is a green 12 lb ball, drilled for a small hand."))
