class_name CasinoPokerStud
extends CasinoPokerCardTable
## A table of seven-card stud that got up to stretch. Four hands are still laid out, three
## cards of each face down. The player can turn them and see who should have won.

const SEATS: Array[Vector2] = [Vector2(0, 0.5), Vector2(-0.5, 0), Vector2(0, -0.5), Vector2(0.5, 0)]
const SIDES: Array[String] = ["south", "west", "north", "east"]
const HIDDEN: Array[int] = [0, 1, 6]

var hands: Array[Array] = []
var open: Array[bool] = [false, false, false, false]

var _cards: Array[Array] = [[], [], [], []]
var _busy := false


func _ready() -> void:
	for i: int in 4:
		handle("Turn the cards", Vector3(0.4, 0.05, 0.2) if i % 2 == 0 else Vector3(0.2, 0.05, 0.4), Vector3(SEATS[i].x, TOP + 0.02, SEATS[i].y), func(_player: Player) -> void: turn(i))
	handle("Deal again", Vector3(0.16, 0.07, 0.16), Vector3(0, TOP + 0.03, 0), func(_player: Player) -> void: deal())
	box(Vector3(0.074, 0.016, 0.103), Vector3(0, TOP + 0.008, 0), "#f3ecd9 r0.7")
	var top := HotelPlayingCard.make(0)
	top.position = Vector3(0, TOP + 0.0168, 0)
	add_child(top)
	for i: int in 4:
		chips_at(Vector3(SEATS[i].x * 1.42 + (0.1 if i % 2 == 0 else 0.0), TOP, SEATS[i].y * 1.42 + (0.1 if i % 2 == 1 else 0.0))).show_amount([137, 64, 88, 216][i])
	chips_at(Vector3(0.13, TOP, -0.06)).show_amount(48)
	remember()
	_new_hands()
	_lay_out(false)


func capture() -> Dictionary:
	return {"hands": hands.duplicate(true), "open": open.duplicate()}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("hands", [])
	if kept.size() == 4:
		for i: int in 4:
			var codes: Array[int] = []
			for code: Variant in kept[i]:
				codes.append(int(code))
			hands[i] = codes
			open[i] = bool(state.open[i])
	_lay_out(false)


func turn(seat: int) -> void:
	if open[seat] or _busy:
		return
	open[seat] = true
	for i: int in HIDDEN:
		var card: HotelPlayingCard = _cards[seat][i]
		card.slide(card.position, true, i * 0.08, card.rotation.y)
	var line := "%s: %s." % [SIDES[seat].capitalize(), CasinoPokerHand.title(_worth(seat))]
	if not open.has(false):
		var best := 0
		for i: int in 4:
			best = i if _worth(i) > _worth(best) else best
		line += " The 48 in the middle were %s's." % SIDES[best]
	Captions.say(self, line, 4.0)


func deal() -> void:
	if _busy:
		return
	_busy = true
	for hand: Array in _cards:
		muck(hand, Vector3(0, TOP + 0.02, 0))
	_cards = [[], [], [], []]
	sound("hotel_shuffle", Vector3(0, TOP, 0), -10.0)
	await pause(1.5)
	_new_hands()
	_lay_out(true)
	await pause(2.2)
	_busy = false


func _new_hands() -> void:
	var deck := HotelPlayingCard.shuffled()
	hands.clear()
	for i: int in 4:
		hands.append(deck.slice(i * 7, i * 7 + 7))
		open[i] = false


func _worth(seat: int) -> int:
	var codes: Array[int] = []
	codes.assign(hands[seat])
	return CasinoPokerHand.score(codes)


func _lay_out(slowly: bool) -> void:
	for hand: Array in _cards:
		hand.map(func(card: HotelPlayingCard) -> void: card.queue_free())
	_cards = [[], [], [], []]
	for i: int in 7:
		for seat: int in 4:
			var up: bool = open[seat] or not HIDDEN.has(i)
			var facing := PI / 2.0 * -seat
			var turned := Basis(Vector3.UP, facing)
			var at := Vector3(SEATS[seat].x, TOP + 0.002 + i * 0.0009, SEATS[seat].y) + turned * Vector3((i - 3) * 0.045, 0, 0)
			var card := HotelPlayingCard.make(hands[seat][i], up and not slowly)
			_cards[seat].append(card)
			if slowly:
				card.position = Vector3(0, TOP + 0.02, 0)
				add_child(card)
				card.slide(at, up, i * 0.2 + seat * 0.05, facing, seat > 0)
			else:
				card.position = at
				card.rotation.y = facing
				add_child(card)
