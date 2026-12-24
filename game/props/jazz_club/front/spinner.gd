class_name LullFrontSpinner
extends Prop
## A wire rack of button cards that spins on the counter. The cards can be taken.

const TINTS: Array[String] = ["#d9694f r0.35", "#3b4d86 r0.35", "#c9a24a r0.3 m0.6", "#20201f r0.3", "#e9dfc6 r0.35", "#6f8a6a r0.35", "#8a4330 r0.4", "#a5b4c4 r0.25"]
const SAYINGS: Array[String] = ["Six for ten cents. One is already missing.", "Mother of pearl. Mother is not saying.", "Coat buttons. The coat is sold separately, and gone.", "Brass, from a uniform nobody can place."]

var taken: Array[int] = []

var _rack: Node3D
var _cards: Array[Node3D] = []
var _take: Interactable
var _speed := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.012), Vector2(0.03, 0.022), Vector2(0.008, 0.03), Vector2(0.007, 0.58), Vector2(0.012, 0.59), Vector2(0, 0.605)], Vector3.ZERO, LullFront.BLACK)
	_rack = pivot(Vector3.ZERO)
	var still := pivot(Vector3.ZERO, _rack)
	for y: float in [0.12, 0.3, 0.48]:
		var ring: Array[Vector3] = []
		for i: int in 17:
			ring.append(Vector3(cos(TAU * i / 16.0) * 0.1, y, sin(TAU * i / 16.0) * 0.1))
		tube(ring, 0.0022, LullFront.NICKEL, still)
		for i: int in 4:
			tube([Vector3(0, y, 0), Vector3(cos(PI * i / 2.0) * 0.1, y, sin(PI * i / 2.0) * 0.1)], 0.002, LullFront.NICKEL, still)
	LullFront.merge(still)
	for i: int in 16:
		var card := pivot(Vector3.ZERO, _rack)
		card.rotation.y = TAU * (i % 8) / 8.0
		var body := pivot(Vector3(0, 0.12 + floori(i / 8.0) * 0.18, 0.106), card)
		body.rotation.x = -0.12
		_card(body, i)
		_cards.append(card)
	handle("Spin the rack", Vector3(0.32, 0.36, 0.32), Vector3(0, 0.44, 0), func(_player: Player) -> void:
		_speed = 9.0
		sound("jazz_front_spin", Vector3(0, 0.3, 0), -8.0)
		set_process(true))
	_take = handle("Take a card of buttons", Vector3(0.32, 0.2, 0.32), Vector3(0, 0.14, 0), _use)
	set_process(false)


func _card(root: Node3D, i: int) -> void:
	box(Vector3(0.066, 0.13, 0.0014), Vector3(0, 0.0, 0), "#ece3cb r0.9" if i % 3 else "#c9d2d8 r0.9", root)
	box(Vector3(0.056, 0.024, 0.0006), Vector3(0, 0.048, 0.001), ["#18203f r0.7", "#a8483a r0.7", "#4a6349 r0.7"][i % 3], root)
	for n: int in 6:
		var button := cylinder(0.0085, 0.003, Vector3(-0.014 + (n % 2) * 0.028, 0.02 - floori(n / 2.0) * 0.03, 0.0022), TINTS[(i * 3) % TINTS.size()], root)
		button.rotation.x = PI / 2.0
	LullFront.merge(root)


func _process(delta: float) -> void:
	_rack.rotation.y += _speed * delta
	_speed = move_toward(_speed, 0.0, delta * (1.2 + _speed * 1.1))
	if _speed <= 0.0:
		set_process(false)


func _use(player: Player) -> void:
	if Hands.has(self, "jazz_buttons"):
		var back: int = Hands.carried(self).data.number
		Hands.of(player).discard()
		taken.erase(back)
		_cards[back].show()
		return
	var best := -1
	for i: int in 8: # The nearest one on the lower ring.
		if not taken.has(i) and (best < 0 or _facing(i, player) > _facing(best, player)):
			best = i
	if best < 0:
		Captions.say(self, "That is all of them. He will notice.")
		return
	taken.append(best)
	_cards[best].hide()
	sound("page", Vector3(0, 0.15, 0.1), -10.0, 1.4)
	var held := Held.new(&"jazz_buttons", "Card of buttons", Vector3(0.066, 0.13, 0.01))
	_card(pivot(Vector3(0, 0.065, 0), held), best)
	held.data = {"number": best}
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, 0.15, 0)), Vector3(0.13, -0.18, -0.34))
	held.mass = 0.02
	held.verb = "Count them"
	held.on_use = func(by: Player) -> void: Captions.say(by, SAYINGS[best % SAYINGS.size()])
	Hands.of(player).take(held)


func _facing(i: int, player: Player) -> float:
	return _cards[i].global_basis.z.dot(player.global_position - global_position)


func capture() -> Array:
	return taken


func restore(state: Array) -> void:
	taken.assign(state.map(func(n: Variant) -> int: return int(n)))
	for i: int in _cards.size():
		_cards[i].visible = not taken.has(i)
