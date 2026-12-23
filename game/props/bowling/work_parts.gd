extends Prop
## Walt's shelves: every part for six machines, and one or two for a seventh.

const FINDS: Array[String] = [
	"Washers, by size.",
	"Springs, sorted by how tired they are.",
	"Fuses. One of them says GOOD in pencil.",
	"A drawer of sixes. Just the numeral.",
	"Cotter pins, and a movie ticket. Admit one.",
	"Bulbs for the foul light. Never needed on four.",
	"Lane screws. A note says: do not use on lane six.",
	"Birthday candles. Nine.",
	"Empty. The label says EXTRA.",
]

var _next := 0


func _ready() -> void:
	handle("Look through the little drawers", Vector3(0.72, 0.38, 0.1), Vector3(-0.16, 1.31, 0.15), func(_player: Player) -> void:
		sound("bowling_drawer", Vector3(-0.16, 1.3, 0.16), -14.0, 1.6)
		Captions.say(self, FINDS[_next % FINDS.size()])
		_next += 1)
	handle("Look at the green ball", Vector3(0.24, 0.24, 0.24), Vector3(0.12, 0.28, 0.06), func(_player: Player) -> void:
		Captions.say(self, "Twelve pounds, dark green, on a clean towel. It is warm."))
