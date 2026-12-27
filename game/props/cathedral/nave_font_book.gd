class_name CathedralNaveFontBook
extends Prop
## The register of baptisms by the font. The cards for the first six baptisms lie in it out of
## order, and the player sorts them by date. They run down the left page and then the right.

const DATA := "res://data/cathedral/nave_font.json"
const INK := Color("2a2a48")
const ROWS := 3 ## Cards on a page.

var cards: Array = [] ## In order of date.
var order: Array[int] = [] ## Which card lies at each place.
var place := 0
var held := false

var _station: PropStation
var _leaves: CathedralNaveLeaves


func _ready() -> void:
	remember()
	var data := Building.read_json(DATA)
	cards = data.cards
	for i: Variant in data.start:
		order.append(int(i))
	var slope := pivot(Vector3(0, 1.043, 0))
	slope.rotation_degrees.x = 22.0
	_leaves = CathedralNaveLeaves.make(slope, Vector3.ZERO, Vector2(0.56, 0.40), _paint, "#4a2c1e r0.6")
	_station = station("Sort the baptism cards", "[W] [A] [S] [D]  Choose a card, or move the one you lifted    [Space]  Lift it or set it down    [Esc]  Step away",
			Vector3(0.6, 0.35, 0.5), Vector3(0, 1.12, 0.0), Vector3(0, 1.60, 0.36), Vector3(0, 1.055, 0.015))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void:
		if is_sorted():
			Captions.say(self, "The baptism cards are in order of date.", 3.0)
		_leaves.redraw())
	_station.finished.connect(func() -> void:
		held = false
		_leaves.redraw())
	_station.pressed.connect(_on_pressed)


func is_sorted() -> bool:
	return range(order.size()).all(func(i: int) -> bool: return order[i] == i)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		step(ROWS)
	elif event.is_action_pressed(&"left"):
		step(-ROWS)
	elif event.is_action_pressed(&"back"):
		step(1)
	elif event.is_action_pressed(&"forward"):
		step(-1)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		lift()


## Moves to another place, and takes the lifted card with it: the two change places.
func step(by: int) -> void:
	var to := place + by
	if to < 0 or to >= order.size():
		return
	if held:
		var card := order[place]
		order[place] = order[to]
		order[to] = card
	place = to
	sound("page", _station.position, -20.0, 1.4)
	_leaves.redraw()


func lift() -> void:
	if is_sorted() and not held:
		return
	held = not held
	sound("cathedral_nave_card", _station.position, -8.0, 1.2 if held else 0.95)
	if not held:
		remember()
		if is_sorted():
			Captions.say(self, "The baptism cards are in order of date.", 4.0)
			Cathedral.keep(self, "font")
	_leaves.redraw()


func _paint(on: Control) -> void:
	CathedralNaveLeaves.fill(on)
	var half := on.size.x / 2.0
	CathedralNaveLeaves.write(on, "Register of Baptisms", Vector2(60, 28), half - 120, "serif_bold", 42, Color("7a2a22"), HORIZONTAL_ALIGNMENT_CENTER)
	CathedralNaveLeaves.write(on, "The earliest date goes first.", Vector2(half + 60, 34), half - 120, "serif_italic", 36, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var using := _station != null and _station.in_use()
	for i: int in order.size():
		if not (using and held and i == place):
			_paint_card(on, i, using and i == place, false)
	if using and held:
		_paint_card(on, place, true, true)


func _paint_card(on: Control, i: int, chosen: bool, up: bool) -> void:
	var card: Dictionary = cards[order[i]]
	var half := on.size.x / 2.0
	var box_ := Rect2((58.0 if i < ROWS else half + 58.0), 106.0 + (i % ROWS) * 290.0, half - 116.0, 268.0)
	var shade := 4.0
	if up:
		box_.position += Vector2(-10, -16)
		shade = 20.0
	on.draw_rect(Rect2(box_.position + Vector2(shade, shade), box_.size), Color(0.15, 0.1, 0.05, 0.28))
	on.draw_rect(box_, Color("f3ecd8"))
	on.draw_rect(box_.grow(-10.0), Color("a98f5c"), false, 2.0)
	if chosen:
		on.draw_rect(box_, Color("1f3f94"), false, 8.0)
	var wide := box_.size.x - 60.0
	var at := box_.position + Vector2(30, 22)
	CathedralNaveLeaves.write(on, card.date, at, wide, "serif_bold", 46, Color("7a2a22"), HORIZONTAL_ALIGNMENT_CENTER)
	CathedralNaveLeaves.write(on, card.name, at + Vector2(0, 72), wide, "hand", 62, INK, HORIZONTAL_ALIGNMENT_CENTER)
	CathedralNaveLeaves.write(on, "Child of " + String(card.parents), at + Vector2(0, 162), wide, "serif", 32, Color("3a322a"), HORIZONTAL_ALIGNMENT_CENTER)


func capture() -> Variant:
	return {"order": order}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("order", [])
	var sorted: Array = saved.map(func(i: Variant) -> int: return int(i))
	sorted.sort()
	if sorted == range(cards.size()):
		for i: int in order.size():
			order[i] = int(saved[i])
	_leaves.redraw()
