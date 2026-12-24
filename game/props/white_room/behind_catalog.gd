extends Prop
## The makers' card catalog of household things. Every drawer opens, and A and D
## turn over the cards, which say what each thing was thought to be for.

const COLUMNS := 4
const STEP := Vector2(0.29, 0.22)
const FIRST := Vector2(-0.435, 1.27)
const FRONT := 0.222
const OPEN := 0.32
const CARD := Vector2(0.19, 0.118)

var drawer := -1
var card := 0

var _drawers: Array[Node3D] = []
var _stations: Array[PropStation] = []
var _card: Node3D
var _thing: Label3D
var _purpose: Label3D
var _count: Label3D


func _ready() -> void:
	var all: Array = WhiteRoomKit.data().drawers
	for i: int in all.size():
		var at := Vector3(FIRST.x + i % COLUMNS * STEP.x, FIRST.y - i / COLUMNS * STEP.y, FRONT)
		var made := pivot(at)
		_drawers.append(made)
		rounded(Vector3(STEP.x - 0.014, STEP.y - 0.014, 0.02), 0.005, Vector3.ZERO, WhiteRoomKit.PALE, made)
		box(Vector3(0.24, 0.01, 0.34), Vector3(0, -0.08, -0.18), WhiteRoomKit.MIDDLE, made)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.01, 0.12, 0.34), Vector3(side * 0.12, -0.03, -0.18), WhiteRoomKit.MIDDLE, made)
		box(Vector3(0.19, 0.085, 0.25), Vector3(0, -0.035, -0.2), WhiteRoomKit.PAPER, made)
		box(Vector3(0.15, 0.046, 0.002), Vector3(0, 0.04, 0.0105), "#e6e3d6 r0.9 g0.15", made)
		words(String(all[i][0]).to_upper(), 0.036, Vector3(0, 0.04, 0.0125), WhiteRoomKit.INK, "sign", made).visibility_range_end = 6.0
		# Two pulls, for more than one hand.
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(0.045, 0.012, 0.024), 0.005, Vector3(side * 0.05, -0.035, 0.02), WhiteRoomKit.GOLD, made)
		var place := station("Open " + String(all[i][0]), "[A] [D]  Turn the cards      [Esc]  Close the drawer", Vector3(STEP.x - 0.02, STEP.y - 0.02, 0.06), at,
				at + Vector3(0, 0.2, OPEN + 0.1), at + Vector3(0, 0.07, OPEN - 0.15))
		place.name = "Drawer%d" % (i + 1)
		place.field_of_view = 52.0
		place.began.connect(_pull.bind(i))
		place.finished.connect(_push.bind(i), CONNECT_DEFERRED)
		place.pressed.connect(_on_pressed)
		_stations.append(place)
	_card = pivot(Vector3.ZERO)
	box(Vector3(CARD.x, CARD.y, 0.0012), Vector3.ZERO, "#efebdc r0.9 g0.22", _card)
	box(Vector3(CARD.x - 0.02, 0.0008, 0.0014), Vector3(0, 0.026, 0), "#a8402c r0.9", _card)
	_thing = _text(0.02, Vector3(0, 0.041, 0.001), "typed")
	_purpose = _text(0.0135, Vector3(0, -0.006, 0.001), "typed")
	_count = _text(0.008, Vector3(0, -0.05, 0.001), "sign_light")
	_card.hide()


func _text(height: float, at: Vector3, font: String) -> Label3D:
	var label := words("", height, at, WhiteRoomKit.INK, font, _card)
	label.width = (CARD.x - 0.018) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _pull(i: int) -> void:
	drawer = i
	card = 0
	sound("drawer_open", _drawers[i].position, -10.0, 1.1)
	_slide(i, OPEN)
	_card.reparent(_drawers[i], false)
	_card.show()
	_write()
	fact("white_room_catalog")


func _push(i: int) -> void:
	if not is_inside_tree():
		return
	if drawer == i:
		drawer = -1
		_card.hide()
	sound("drawer_close", _drawers[i].position, -12.0, 1.15)
	_slide(i, 0.0)


func _slide(i: int, out: float) -> void:
	create_tween().tween_property(_drawers[i], "position:z", FRONT + out, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire") and _stations[drawer].is_held():
		flip(1)
	elif event.is_action_pressed(&"left"):
		flip(-1)


func flip(step: int) -> void:
	var count: int = (WhiteRoomKit.data().drawers[drawer][1] as Array).size()
	card = posmod(card + step, count)
	sound("page", _drawers[drawer].position, -14.0, 1.4)
	_write()


func _write() -> void:
	var cards: Array = WhiteRoomKit.data().drawers[drawer][1]
	_thing.text = String(cards[card][0]).to_upper()
	_purpose.text = cards[card][1]
	_count.text = "%d of %d.  Guessed." % [card + 1, cards.size()]
	_card.transform = Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.075, -0.13))
	create_tween().tween_property(_card, "position:y", 0.075, 0.16).from(0.03).set_trans(Tween.TRANS_SINE)
