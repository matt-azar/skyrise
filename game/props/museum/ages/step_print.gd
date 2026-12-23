extends Prop
## A dinosaur's footprint that visitors may put a shoe beside.

const LINES: Array[String] = ["It fits. It more than fits.", "Three toes to your none. It weighed about half a ton.",
	"The edges are worn. Everybody tries this."]

var _said := 0


func _ready() -> void:
	handle("Compare your shoe", Vector3(0.5, 0.24, 0.44), Vector3(0, 0.16, 0), func(_player: Player) -> void:
		sound("step_hard_3", Vector3(0, 0.2, 0), -6.0, 0.9)
		Captions.say(self, LINES[_said % LINES.size()])
		_said += 1)
