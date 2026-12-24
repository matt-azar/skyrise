extends Prop
## The cobbler's leather apron and somebody's rule, on their pegs.

const LINES: Array[String] = [
	"“Where is thy leather apron and thy rule?” Here, and here. He went out without them.",
	"It’s stiff as a board and smells of wax. It has knelt at more feet than any senator.",
	"The rule is a foot long. Everyone’s foot, apparently.",
]

var _next := 0


func _ready() -> void:
	handle("Look at the apron", Vector3(0.8, 1.0, 0.16), Vector3(0.08, 1.3, 0.08), func(_player: Player) -> void:
		sound("rome_street_leather", Vector3(0, 1.3, 0), -12.0)
		Captions.say(self, LINES[_next % LINES.size()], 4.5)
		_next += 1)
