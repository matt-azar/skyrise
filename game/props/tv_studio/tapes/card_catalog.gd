extends Prop
## The card catalog. Each drawer slides out with a card standing up to be read.

const CARDS: Array[Array] = [["A", "card_a"], ["B-C", "card_b"], ["D-E", "card_e"], ["F-H", "card_h"], ["I", "card_i"], ["J-M", "card_m"],
		["N-P", "card_n"], ["Q-R", "card_q"], ["S", "card_s"], ["T-V", "card_t"], ["W", "card_w"], ["45", "card_45"]]
const ACROSS := 4
const DRAWER := Vector3(0.235, 0.19, 0.4)

var _open := -1
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _card: Document


func _ready() -> void:
	for i: int in CARDS.size():
		var at := Vector3((i % ACROSS - 1.5) * 0.25, 1.21 - (i / ACROSS) * 0.21, 0.215)
		var drawer := pivot(at)
		_drawers.append(drawer)
		rounded(Vector3(DRAWER.x, DRAWER.y, 0.02), 0.005, Vector3.ZERO, "#a87044 r0.45", drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, 0.12, 0.38), Vector3(side * 0.11, -0.03, -0.2), "#7a4c2c r0.6", drawer)
		box(Vector3(0.21, 0.008, 0.38), Vector3(0, -0.085, -0.2), "#7a4c2c r0.6", drawer)
		box(Vector3(0.18, 0.1, 0.26), Vector3(0, -0.03, -0.235), "#e2d8c2 r0.9", drawer)
		box(Vector3(0.09, 0.05, 0.004), Vector3(0, 0.035, 0.012), "#b08a45 r0.3 m1", drawer)
		box(Vector3(0.078, 0.038, 0.005), Vector3(0, 0.035, 0.0125), "#e2d8c2 r0.8", drawer)
		words(CARDS[i][0], 0.03, Vector3(0, 0.035, 0.0155), Color("#14213d"), "typed", drawer)
		part(Shapes.tube(PackedVector3Array([Vector3(-0.022, -0.02, 0.01), Vector3(-0.015, -0.035, 0.03), Vector3(0.015, -0.035, 0.03), Vector3(0.022, -0.02, 0.01)]), 0.005, Blocks.material("#b08a45 r0.3 m1"), 6), Vector3.ZERO, drawer)
		_handles.append(handle("Open drawer " + String(CARDS[i][0]), Vector3(DRAWER.x, DRAWER.y, 0.06), Vector3(0, 0, 0.02), _use.bind(i), drawer))


func _use(_player: Player, which: int) -> void:
	var same := which == _open
	if _open >= 0:
		_slide(_open, 0.0)
		_handles[_open].prompt = "Open drawer " + String(CARDS[_open][0])
		_open = -1
	if _card != null:
		_card.queue_free()
		_card = null
	if same:
		return
	_open = which
	_handles[which].prompt = "Close drawer " + String(CARDS[which][0])
	_slide(which, 0.3)
	_card = Document.new()
	_card.name = "Card"
	_card.text = "tv_tapes/" + String(CARDS[which][1])
	_card.lying = false
	_card.position = Vector3(0, 0.075, -0.09)
	_card.rotation.x = -0.6
	_drawers[which].add_child(_card)


func _slide(which: int, out: float) -> void:
	sound("tv_drawer", _drawers[which].position, -10.0, 1.2 if out > 0.0 else 1.0)
	create_tween().tween_property(_drawers[which], "position:z", 0.215 + out, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
