extends Prop
## The department's old cameras, 1931 to 1979, on two long shelves. Asking after
## one lights its little lamp for a while.

const STEP := 1.16
const TIERS: Array[float] = [1.72, 0.92]

var _facts: Array = []
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	_facts = Building.read_json("res://data/security/workshop.json").models
	for i: int in _facts.size():
		var at := place(i)
		words(str(int(_facts[i].year)), 0.06, at + Vector3(-0.36, -0.034, 0.215), Color("e0a040"), "sign").visibility_range_end = 12.0
		var title := words(_facts[i].name, 0.032, at + Vector3(-0.27, -0.034, 0.215), Color("e8e0c6"), "sign_light")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.offset = Vector2(20, 0)
		title.visibility_range_end = 7.0
		_lamps.append(ball(0.011, at + Vector3(0.44, -0.034, 0.214), "#5a1a12 r0.3"))
		handle("Ask about the " + String(_facts[i].name), Vector3(0.9, 0.62, 0.42), at + Vector3(0, 0.3, 0.02), _ask.bind(i))


static func place(which: int) -> Vector3:
	return Vector3((which % 5 - 2) * STEP, TIERS[which / 5], 0)


func _ask(_player: Player, which: int) -> void:
	Captions.say(self, _facts[which].say)
	sound("security_workshop_click", place(which), -8.0, 0.8)
	var bulb := _lamps[which]
	bulb.material_override = Blocks.material("#ff3a20 r0.3 g2")
	await get_tree().create_timer(6.0).timeout
	bulb.material_override = null
