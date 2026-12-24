class_name DinerHopPost
extends Prop
## An order post: a lit menu, a speaker and one button. When a car asks for service,
## its lamp comes on with the number of the space, and the button puts the car through.

const FACE := 0.081
const GROUPS: Array[Array] = [
	["FROM THE GRILL", ["hamburger", "cheeseburger", "comet_burger", "garden_burger", "hot_dog", "grilled_cheese", "eggs_on_toast", "pancakes", "fries", "onion_rings"]],
	["FROM THE FOUNTAIN", ["cola", "cherry_cola", "root_beer_float", "chocolate_shake", "sundae", "banana_split", "coffee", "cherry_pie", "apple_pie", "lemon_pie"]],
]

var _button: Interactable
var _lit: Array[MeshInstance3D] = []
var _number: Label3D
var _idle := 0


func _ready() -> void:
	add_to_group(DinerHopStand.LISTENERS)
	for i: int in GROUPS.size():
		var x := -0.145 + 0.29 * i
		_print(String(GROUPS[i][0]), 0.02, Vector3(x, 1.755, FACE), Color("c4202b"), "sign")
		var names := ""
		var prices := ""
		for id: String in GROUPS[i][1]:
			var about := Diner.item(id)
			names += String(about.title) + "\n"
			prices += Diner.money(int(about.price)) + "\n"
		var left := _print(names, 0.0225, Vector3(x - 0.135, 1.728, FACE), Color("1d2a2c"), "sign_light")
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var right := _print(prices, 0.0225, Vector3(x + 0.135, 1.728, FACE), Color("1d2a2c"), "sign_light")
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for block: Label3D in [left, right]:
			block.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			block.line_spacing = 36.0
	words("Order here", 0.085, Vector3(0, 1.875, FACE + 0.006), Color("f1e7d0"), "script").visibility_range_end = 14.0
	_number = words("", 0.058, Vector3(-0.09, 1.077, FACE + 0.012), Color("ff8a5a"), "sign")
	_number.shaded = false
	var on := ball(0.05, Vector3(0, 2.075, 0), "#ff5a3a r0.3 g3")
	var off := ball(0.049, Vector3(0, 2.075, 0), "#7a1a18 r0.25")
	off.name = "Off"
	_lit.append(on)
	_button = handle("Press to talk", Vector3(0.62, 0.34, 0.12), Vector3(0, 1.07, FACE + 0.03), _press)
	calls_changed()


func _print(text: String, height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var made := words(text, height, at, color, font)
	made.visibility_range_end = 5.0
	return made


## From DinerHopLot, when a car begins or stops asking for service.
func calls_changed() -> void:
	if _button == null:
		return
	var lot := DinerHopLot.of(self)
	var calling := lot.calling if lot != null else 0
	for part_on: MeshInstance3D in _lit:
		part_on.visible = calling > 0
	_number.text = "SPACE %d" % calling if calling > 0 else ""
	_button.prompt = "Answer space %d" % calling if calling > 0 else "Press to talk"


func _press(_player: Player) -> void:
	sound("click", Vector3(0.2, 1.07, FACE), -8.0, 1.1)
	var lot := DinerHopLot.of(self)
	if lot == null:
		return
	var mouth := Vector3(0, 1.1, 0.12)
	sound("diner_hop_crackle", mouth, -14.0)
	if lot.calling > 0:
		lot.answer(self, mouth)
	elif not lot.repeat(self, mouth):
		_idle = _idle % 4 + 1
		lot.say("idle_%d" % _idle, self, mouth)
