extends Prop
## High card. The house's score counts too.

const RANKS := "2 3 4 5 6 7 8 9 10 J Q K A"
const SUITS: Array[Array] = [["Spades", "#1a1a1c"], ["Hearts", "#a01c1c"], ["Clubs", "#1a1a1c"], ["Diamonds", "#a01c1c"]]

var mine := 0
var theirs := 3

var _cards: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _busy := false


func _ready() -> void:
	remember()
	var deck := BowlingAssembly.new()
	for i: int in 9:
		deck.box(Vector3(0.063, 0.002, 0.088), Vector3(0, 0.001 + i * 0.0021, 0), "#7a1d18 r0.6", Vector3(0, sin(i * 2.0) * 3.0, 0))
	for i: int in 5: # The other hand, face down.
		deck.box(Vector3(0.063, 0.001, 0.088), Vector3(0.12 + i * 0.018, 0.001 + i * 0.001, -0.2), "#7a1d18 r0.6", Vector3(0, 14 - i * 7, 0))
	part(deck.build(), Vector3.ZERO)
	for i: int in 2:
		var card := pivot(Vector3(-0.1, 0.003, -0.08 + i * 0.16))
		box(Vector3(0.063, 0.001, 0.088), Vector3.ZERO, "#f0ead8 r0.6", card)
		var label := words("", 0.045, Vector3(0, 0.0012, 0), Color.BLACK, "serif_bold", card)
		label.rotation.x = -PI / 2.0
		card.hide()
		_cards.append(card)
		_labels.append(label)
	handle("Cut the cards", Vector3(0.3, 0.14, 0.4), Vector3(0, 0.05, 0), _on_used)


func capture() -> Variant:
	return [mine, theirs]


func restore(state: Variant) -> void:
	mine = int(state[0])
	theirs = int(state[1])


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var ranks := RANKS.split(" ")
	var drawn: Array[int] = [randi() % 13, randi() % 13] # Theirs, then yours.
	for i: int in 2:
		var suit: Array = SUITS.pick_random()
		_labels[i].text = ranks[drawn[i]] + "\n" + String(suit[0]).left(1)
		_labels[i].modulate = Color(String(suit[1]))
		_cards[i].hide()
	for i: int in [1, 0]:
		await get_tree().create_timer(0.7, false).timeout
		_cards[i].show()
		sound("card", _cards[i].position, -8.0, randf_range(0.9, 1.1))
	await get_tree().create_timer(0.4, false).timeout
	var won := drawn[1] > drawn[0] # The house takes ties.
	if won:
		mine += 1
	else:
		theirs += 1
	Captions.say(self, "%s You have won %d, the house %d." % ["Yours is higher." if won else "The house wins.", mine, theirs])
	_busy = false
