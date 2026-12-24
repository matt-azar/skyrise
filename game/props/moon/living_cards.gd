extends Prop
## A pack of cards and a paper-clipped rule: high card does the washing up. There are fifty-one.

const VALUES: Array[String] = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
const MISSING := 5 * 4 + 1 # The seven of hearts.

var _deck: Array[int] = []
var _shown: Array[Node3D] = []
var _faces: Array[Label3D] = []
var _suits: Array[MeshInstance3D] = []
var _stack: MeshInstance3D
var _use: Interactable
var _busy := false


func _ready() -> void:
	_stack = rounded(Vector3(0.063, 0.016, 0.089), 0.002, Vector3(-0.1, 0.009, 0), "#a84e2a r0.6")
	box(Vector3(0.052, 0.0006, 0.078), Vector3(-0.1, 0.0175, 0), "#e9e2cc r0.6")
	box(Vector3(0.044, 0.0006, 0.07), Vector3(-0.1, 0.018, 0), "#a84e2a r0.6")
	for i: int in 2:
		var card := pivot(Vector3(-0.1, 0.02, 0))
		rounded(Vector3(0.063, 0.0008, 0.089), 0.0003, Vector3.ZERO, "#f4efe0 r0.6", card)
		var face := words("", 0.034, Vector3(0, 0.001, 0), Color.BLACK, "serif_bold", card)
		face.rotation.x = -PI / 2.0
		face.position.x = -0.013
		var suit := part(null, Vector3(0.016, 0.0012, 0), card)
		suit.rotation.x = -PI / 2.0
		_suits.append(suit)
		card.hide()
		_shown.append(card)
		_faces.append(face)
	_use = handle("Cut the cards", Vector3(0.34, 0.08, 0.16), Vector3(0.02, 0.03, 0), func(_player: Player) -> void: _cut())
	_shuffle()


func _shuffle() -> void:
	_deck.clear()
	for card: int in 52:
		if card != MISSING:
			_deck.append(card)
	_deck.shuffle()


func _cut() -> void:
	if _busy:
		return
	_busy = true
	if _deck.size() < 2:
		_shuffle()
		sound("card", Vector3.ZERO, -6.0, 0.8)
		Captions.say(self, "Fifty-one cards. The seven of hearts isn't here.")
		for card: Node3D in _shown:
			card.hide()
		_busy = false
		return
	var drawn: Array[int] = [_deck.pop_back(), _deck.pop_back()]
	for i: int in 2:
		var card := _shown[i]
		_faces[i].text = VALUES[drawn[i] / 4]
		_suits[i].mesh = _suit(drawn[i] % 4)
		_faces[i].modulate = Color("a8281c") if drawn[i] % 2 == 1 else Color("1c1c1e")
		card.show()
		card.position = Vector3(-0.1, 0.02, 0)
		card.rotation = Vector3(0, 0, PI)
		sound("card", Vector3.ZERO, -8.0, randf_range(0.95, 1.1))
		var over := create_tween()
		over.tween_property(card, "position", Vector3(-0.02 + i * 0.05, 0.1, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		over.parallel().tween_property(card, "rotation:z", 0.0, 0.55)
		over.tween_property(card, "position", Vector3(0.0 + i * 0.075, 0.002, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await over.finished
	var you := drawn[0] / 4
	var house := drawn[1] / 4
	Captions.say(self, "You wash up." if you > house else "The station washes up." if house > you else "A tie. Leave the dishes.")
	_busy = false


## Spade, heart, club or diamond, since the fonts have none.
func _suit(which: int) -> Mesh:
	var shape := PackedVector2Array()
	if which == 3:
		shape = [Vector2(0, -0.013), Vector2(0.009, 0), Vector2(0, 0.013), Vector2(-0.009, 0)]
	elif which == 2:
		for i: int in 36:
			var turn := i * TAU / 36.0
			shape.append(Vector2(sin(turn), cos(turn)) * (0.0085 + 0.0035 * cos(turn * 3.0)))
	else:
		var up := 1.0 if which == 1 else -1.0
		for i: int in 28:
			var turn := i * TAU / 28.0
			shape.append(Vector2(16.0 * pow(sin(turn), 3), up * (13.0 * cos(turn) - 5.0 * cos(2.0 * turn) - 2.0 * cos(3.0 * turn) - cos(4.0 * turn))) * 0.00068)
	return Shapes.prism(shape, 0.0004, Blocks.material("#a8281c r0.7" if which % 2 == 1 else "#1c1c1e r0.7"))
