extends Prop
## The safety board: days without an accident, on cards that can be turned.

const SINCE := 412

var days := SINCE

var _cards: Array[Node3D] = []
var _digits: Array[Label3D] = []


func _ready() -> void:
	remember()
	part(LabFrontKit.picture("days"), Vector3(0, 0, 0.017))
	for i: int in 4:
		var card := pivot(Vector3(-0.21 + i * 0.14, 0.095, 0.03))
		part(LabFrontKit.join([[LabFrontKit.soft(Vector3(0.12, 0.165, 0.004), 0.0015, "#26282a r0.5"), LabFrontKit.at(0, -0.0875, 0)],
			[Blocks.box_mesh(Vector3(0.12, 0.002, 0.005), "#0e0f10 r0.9"), LabFrontKit.at(0, -0.0875, 0)]]), Vector3.ZERO, card)
		for x: float in [-0.035, 0.035]:
			part(Shapes.tube(PackedVector3Array([Vector3(x, -0.012, 0.004), Vector3(x, 0.008, 0.006), Vector3(x, 0.012, -0.006), Vector3(x, -0.008, -0.01)]), 0.0025, Blocks.material("#b9bcbd r0.3 m0.9"), 6), Vector3.ZERO, card)
		_digits.append(words("0", 0.17, Vector3(0, -0.0875, 0.0035), Color("efe9d8"), "sign", card))
		_cards.append(card)
	handle("Turn to the next day", Vector3(0.62, 0.24, 0.08), Vector3(0, 0.01, 0.04), func(_player: Player) -> void:
		days = (days + 1) % 10000
		_flip(days))
	_show()


func capture() -> Variant:
	return days


func restore(state: Variant) -> void:
	if state is float or state is int:
		days = int(state)
	_show()


func _show() -> void:
	for i: int in 4:
		_digits[i].text = "%04d" % days
		_digits[i].text = _digits[i].text[i]


func _flip(now: int) -> void:
	var was := ""
	for digit: Label3D in _digits:
		was += digit.text
	var next := "%04d" % now
	sound("lab_front_flip", Vector3.ZERO, -6.0)
	for i: int in 4:
		if was[i] == next[i]:
			continue
		var turn := create_tween()
		turn.tween_property(_cards[i], "rotation:x", -1.5, 0.12)
		turn.tween_callback(func() -> void: _digits[i].text = next[i])
		turn.tween_property(_cards[i], "rotation:x", 0.0, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
