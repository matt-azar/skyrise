extends Prop
## The front desk's card file: one card for each window or service.

const CARD := Vector2(0.115, 0.07)

var _at := 0
var _station: PropStation
var _card: WaitingPanel
var _paper: Card
var _wheel: Node3D


class Card extends Control:
	var title := ""
	var text := ""

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("efe8d4"))
		draw_string(Lettering.font("typed"), Vector2(36, 72), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color("a8481f"))
		draw_line(Vector2(30, 92), Vector2(size.x - 30, 92), Color("a8481f"), 3.0)
		draw_multiline_string(Lettering.font("typed"), Vector2(36, 146), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 72, 36, 6, WaitingKit.INK)


func _ready() -> void:
	_wheel = pivot(Vector3(0, 0.08, 0))
	var cards: Array = []
	for i: int in 26:
		var way := TAU * i / 26.0
		if i in [0, 25, 1]: # Room for the open one.
			continue
		cards.append([Blocks.box_mesh(Vector3(0.11, 0.062, 0.0008), WaitingKit.PAPER), Transform3D(Basis(Vector3.RIGHT, way), Basis(Vector3.RIGHT, way) * Vector3(0, 0.044, 0))])
	part(WaitingKit.join(cards), Vector3.ZERO, _wheel)
	_paper = Card.new()
	_card = WaitingPanel.make(_paper, Vector2i(690, 420), CARD, 0.15)
	_card.position = Vector3(0, 0.148, 0.012)
	_card.rotation.x = -0.35
	add_child(_card)
	_station = station("Look through the cards", "[A] [D]  Turn      [Esc]  Leave", Vector3(0.24, 0.24, 0.2), Vector3(0, 0.1, 0), Vector3(0, 0.27, 0.24), Vector3(0, 0.14, 0))
	_station.field_of_view = 42.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
			_turn(1)
		elif event.is_action_pressed(&"left"):
			_turn(-1))
	_turn(0)


func _turn(by: int) -> void:
	var all: Array = WaitingKit.data().rolodex
	_at = wrapi(_at + by, 0, all.size())
	_paper.title = all[_at][0]
	_paper.text = all[_at][1]
	_card.redraw()
	if by != 0:
		sound("waiting_flip", Vector3(0, 0.1, 0), -10.0, randf_range(0.92, 1.1))
		create_tween().tween_property(_wheel, "rotation:x", _wheel.rotation.x - by * TAU / 13.0, 0.16)
