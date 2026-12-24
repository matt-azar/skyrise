extends Prop
## A pack of cards on the watch room's table. Turn them over one at a time.

const FACES: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const SUITS: Array[String] = ["hearts", "clubs", "diamonds", "spades"]
const PLACE := Vector3(-0.04, 0.0, 0.0)

var turned := 0
var order: Array[int] = []

var _pile: Node3D


func _ready() -> void:
	remember()
	_shuffle()
	_pile = pivot(PLACE)
	handle("Turn a card", Vector3(0.36, 0.1, 0.22), Vector3(0.03, 0.03, 0), func(_player: Player) -> void: turn()).name = "Pack"


func _shuffle() -> void:
	order.assign(range(52))
	order.shuffle()
	turned = 0


func turn() -> void:
	sound("security_watch_paper", PLACE, -10.0, 1.4)
	if turned > order.size(): # After the odd one out.
		_shuffle()
	turned += 1
	_show()
	if turned > order.size():
		Captions.say(self, "A fifty-third card. It is a chair.")


func _show() -> void:
	for old: Node in _pile.get_children():
		old.queue_free()
	for i: int in range(maxi(turned - 3, 0), turned):
		var card := pivot(Vector3(sin(i * 2.3) * 0.012, 0.001 + (i - maxi(turned - 3, 0)) * 0.0014, cos(i * 1.7) * 0.01), _pile)
		card.rotation.y = sin(i * 5.1) * 0.25
		box(Vector3(0.063, 0.001, 0.09), Vector3.ZERO, "#f2eedf r0.6", card)
		var face := "CHAIR" if i >= order.size() else "%s\n%s" % [FACES[order[i] % 13], SUITS[order[i] / 13]]
		var red := i < order.size() and (order[i] / 13) % 2 == 0
		words(face, 0.015, Vector3(0, 0.0009, 0), Color("a03020") if red else Color("1b1e1d"), "serif_bold", card).rotation.x = -PI / 2.0
	Blocks.light_from_probes(_pile)


func capture() -> Dictionary:
	return {"turned": turned, "order": order.duplicate()}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("order", [])
	if was.size() == 52:
		order.assign(was.map(func(card: Variant) -> int: return int(card)))
		turned = clampi(int(state.get("turned", 0)), 0, 53)
	_show()
