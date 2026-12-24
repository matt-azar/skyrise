class_name HotelCardCut
extends Prop
## A deck to cut for high card. The house turns up the other card.

const TOP := 0.765

var you := 0
var them := 0

var _busy := false
var _pack: Node3D
var _cards: Array[HotelPlayingCard] = []
var _score: Label3D


func _ready() -> void:
	remember()
	_block(Vector3(0, TOP, -0.03), 0.009, self)
	_pack = _block(Vector3(0, TOP + 0.0092, -0.03), 0.009, self)
	_score = words("", 0.026, Vector3(0, TOP + 0.002, 0.17), Color("d8b46a"), "deco")
	_score.rotation.x = -PI / 2.0
	_show()
	handle("Cut the deck", Vector3(0.12, 0.08, 0.15), Vector3(0, TOP + 0.03, -0.03), func(_player: Player) -> void: cut())


func capture() -> Variant:
	return [you, them]


func restore(state: Variant) -> void:
	you = int(state[0])
	them = int(state[1])
	_show()


func cut() -> void:
	if _busy:
		return
	_busy = true
	for card: HotelPlayingCard in _cards:
		card.queue_free()
	_cards.clear()
	var codes := HotelPlayingCard.shuffled()
	sound("hotel_card", Vector3(0, TOP, 0), -10.0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_pack, "position", Vector3(0.13, TOP + 0.05, 0), 0.3)
	move.tween_property(_pack, "position", Vector3(0.0, TOP + 0.0092, -0.03), 0.3).set_delay(0.1)
	_turn_up(codes[0], Vector3(0.15, TOP + 0.002, 0.03))
	await get_tree().create_timer(1.5, false).timeout
	_turn_up(codes[1], Vector3(-0.15, TOP + 0.002, 0.03))
	await get_tree().create_timer(0.9, false).timeout
	var mine := (codes[0] % 13 + 12) % 13 # Aces are high.
	var other := (codes[1] % 13 + 12) % 13
	var line := "It is a tie. "
	if mine > other:
		you += 1
		line = "You win. "
	elif mine < other:
		them += 1
		line = "You lose. "
	Captions.say(self, line + "%s to %s." % [_name(codes[0]), _name(codes[1]).to_lower()])
	_show()
	_busy = false


func _name(code: int) -> String:
	return HotelPlayingCard.NAMES[code % 13].capitalize()


func _turn_up(code: int, at: Vector3) -> void:
	var card := HotelPlayingCard.make(code)
	card.position = Vector3(0, TOP + 0.02, -0.03)
	add_child(card)
	card.slide(at, true)
	_cards.append(card)


func _show() -> void:
	_score.text = "HOUSE %d     YOU %d" % [them, you]


func _block(at: Vector3, high: float, parent: Node3D) -> Node3D:
	var root := pivot(at, parent)
	box(Vector3(HotelPlayingCard.SIZE.x, high, HotelPlayingCard.SIZE.y), Vector3(0, high / 2.0, 0), "#e8dfc8 r0.7", root)
	var top := HotelPlayingCard.make(0)
	top.position.y = high + 0.0006
	root.add_child(top)
	return root
