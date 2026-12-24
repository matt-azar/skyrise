extends Prop
## A card file of everyone worth calling. Turn it and read the next card.

const CARDS: Array[Array] = [["ABLE, NORMA", "Makeup, level 45\n\"Works from memory now\""], ["BUTTON HOUR", "Puppets answer after 3\nAsk for the left one"], ["CITY DESK", "Rings through to\nan empty newsroom"],
		["ELEVATOR", "It will come.\nDo not call twice"], ["IVY", "No number.\nShe calls us"], ["MERIDIAN TV", "Reply to card?\nWhere is Meridian?"], ["PEEL, A.", "Weather. Says dusk.\nWas right again"],
		["SKYLINE CATERING", "Table for one,\nstanding order"], ["TOWER, 46TH FL.", "Our own number.\nBusy since 5:59"], ["YOU", "Extension 45\nPlease pick up"]]

var card := 0

var _drum: Node3D
var _name: Label3D
var _line: Label3D


func _ready() -> void:
	remember()
	_drum = pivot(Vector3(0, 0.1, 0))
	for i: int in 30:
		var leaf := pivot(Vector3.ZERO, _drum)
		leaf.rotation.x = TAU * i / 30.0
		box(Vector3(0.095, 0.045, 0.0012), Vector3(0, 0.062, 0), "#e2d8c2 r0.8" if i % 6 else "#c9652a r0.7", leaf)
	for x: float in [-0.065, 0.065]:
		cylinder(0.028, 0.02, Vector3(x, 0, 0), "#0f1013 r0.4", _drum).rotation.z = PI / 2.0
	var face := pivot(Vector3(0, 0.16, 0.052))
	face.rotation.x = -0.5
	rounded(Vector3(0.13, 0.078, 0.002), 0.001, Vector3.ZERO, "#e2d8c2 r0.8", face)
	box(Vector3(0.13, 0.004, 0.001), Vector3(0, 0.014, 0.0015), "#c9652a r0.6", face)
	_name = words("", 0.0115, Vector3(0, 0.026, 0.003), Color("#14213d"), "typed", face)
	_line = words("", 0.0115, Vector3(0, -0.012, 0.003), Color("#25356b"), "hand", face)
	_line.line_spacing = -12.0
	var place := station("Flip through the cards", "[A] [D]  Turn      [Esc]  Step away", Vector3(0.24, 0.24, 0.2), Vector3(0, 0.12, 0.02), Vector3(0, 0.32, 0.3), Vector3(0, 0.15, 0.04))
	place.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right", true) or event.is_action_pressed(&"interact"):
			_turn(1)
		elif event.is_action_pressed(&"left", true):
			_turn(-1))
	_show()


func capture() -> Variant:
	return card


func restore(state: Variant) -> void:
	card = posmod(int(state), CARDS.size())
	_show()


func _turn(step: int) -> void:
	card = posmod(card + step, CARDS.size())
	sound("page", Vector3(0, 0.12, 0), -16.0, 1.6)
	create_tween().tween_property(_drum, "rotation:x", _drum.rotation.x + step * 0.9, 0.18)
	_show()


func _show() -> void:
	_name.text = CARDS[card][0]
	_line.text = CARDS[card][1]
