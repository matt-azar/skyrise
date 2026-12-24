class_name CasinoVowsRedCard
extends CasinoVowsProp
## Red dog, on a private table. Two cards are laid. Bet that a third falls between them.
##
## Dealt from six packs. Even money, better the closer the two are: 5 to 1 for a gap of one,
## 4 to 1 for two, 2 to 1 for three. Neighbors push, and a pair pays 11 to 1 for a third.

enum Phase { BET, BUSY, RAISE }

const TOP := 0.76
const SHOE := Vector3(0.48, TOP + 0.09, -0.12)
const MUCK := Vector3(-0.42, TOP + 0.05, -0.24)
const PAYS: Array[int] = [0, 5, 4, 2, 1]

var phase := Phase.BET
var bet := 10
var deck: Array[int] = []
var cards: Array[HotelPlayingCard] = []
var raised := false

var _station: PropStation
var _pile: HotelChipStack
var _wager: HotelChipStack


func _ready() -> void:
	for line: Array in [["RED DOG", 0.05, -0.33, "deco"], ["THE THIRD CARD MUST FALL BETWEEN", 0.018, -0.285, "sign_light"], ["GAP OF 1 PAYS 5     2 PAYS 4     3 PAYS 2     MORE PAYS EVEN", 0.0155, 0.07, "sign_light"], ["NEIGHBORS PUSH     THREE OF A KIND PAYS 11", 0.0155, 0.095, "sign_light"]]:
		words(line[0], line[1], Vector3(0, TOP + 0.001, line[2]), Color(0.93, 0.78, 0.46), line[3]).rotation.x = -PI / 2.0
	for x: float in [-0.16, 0.0, 0.16]:
		for side: Array in [[Vector3(0.09, 0.0006, 0.002), Vector3(0, 0, 0.06)], [Vector3(0.09, 0.0006, 0.002), Vector3(0, 0, -0.06)], [Vector3(0.002, 0.0006, 0.12), Vector3(0.045, 0, 0)], [Vector3(0.002, 0.0006, 0.12), Vector3(-0.045, 0, 0)]]:
			box(side[0], Vector3(x, TOP + 0.0004, -0.12) + (side[1] as Vector3), GOLD)
	_pile = HotelChipStack.new()
	_pile.position = Vector3(0.24, TOP, 0.3)
	add_child(_pile)
	_wager = HotelChipStack.new()
	_wager.position = Vector3(-0.02, TOP, 0.24)
	add_child(_wager)
	_station = station("Play red dog", "", Vector3(1.0, 0.16, 0.8), Vector3(0, TOP + 0.06, 0.02), Vector3(0, 1.45, 0.66), Vector3(0, TOP, -0.03))
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		Casino.stake(self)
		_ask())
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(_on_pressed)
	when_restored(func() -> void:
		count_again()
		var casino := Casino.of(self)
		if casino != null and not casino.changed.is_connected(count_again):
			casino.changed.connect(count_again))


func count_again() -> void:
	_pile.show_amount(maxi(Casino.chips(self) - _wager.amount, 0))


## Aces are high here.
static func height(code: int) -> int:
	var rank := HotelPlayingCard.rank_of(code)
	return 14 if rank == 1 else rank


## What the third card does: how many times the bet comes back on top, 0 for a push, -1 lost.
static func outcome(a: int, b: int, third: int) -> int:
	var low := mini(height(a), height(b))
	var high := maxi(height(a), height(b))
	if low == high:
		return 11 if height(third) == low else 0
	if high - low == 1:
		return 0
	return PAYS[mini(high - low - 1, 4)] if height(third) > low and height(third) < high else -1


func _ask() -> void:
	if phase == Phase.BET:
		_station.say_hint("Bet %d of %d      [A] [D]  Change      [Space]  Deal" % [mini(bet, Casino.chips(self)), Casino.chips(self)])
	elif phase == Phase.RAISE:
		Captions.offer(self, ["Raise to %d" % (bet * 2), "Let it stand"])
		var gap := absi(height(cards[0].code) - height(cards[1].code)) - 1
		_station.say_hint("%d %s would win, at %d to 1." % [gap, "rank" if gap == 1 else "ranks", PAYS[mini(gap, 4)]])


func _on_pressed(event: InputEvent) -> void:
	if phase == Phase.BET:
		if event.is_action_pressed(&"fire"):
			deal()
			return
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			bet = clampi(bet + step * 5, Casino.LEAST, maxi(Casino.chips(self), Casino.LEAST))
			sound("hotel_chips", _wager.position, -14.0)
			_ask()
	elif phase == Phase.RAISE:
		var which := Captions.picked(event)
		if which == 0 or which == 1:
			raise(which == 0)


func deal() -> void:
	if phase != Phase.BET:
		return
	phase = Phase.BUSY
	Casino.stake(self)
	bet = clampi(bet, Casino.LEAST, Casino.chips(self))
	raised = false
	for card: HotelPlayingCard in cards:
		card.slide(MUCK, false)
	if not cards.is_empty():
		await _pause(0.45)
	for card: HotelPlayingCard in cards:
		card.queue_free()
	cards.clear()
	if deck.size() < 40:
		deck = HotelPlayingCard.shuffled(6)
		sound("hotel_shuffle", SHOE, -12.0)
		await _pause(1.0)
	_wager.show_amount(bet)
	count_again()
	_station.say_hint("")
	_draw(-0.16)
	await _pause(0.45)
	_draw(0.16)
	await _pause(0.75)
	var gap := absi(height(cards[0].code) - height(cards[1].code)) - 1
	if gap == 0:
		_finish(0, "The cards are neighbors. The bet is a push.")
	elif gap < 0:
		Captions.say(self, "You have a pair. A third pays 11 to 1.", 2.0)
		_third()
	elif Casino.chips(self) >= bet * 2:
		phase = Phase.RAISE
		_ask()
	else:
		_third()


func raise(yes: bool) -> void:
	if phase != Phase.RAISE:
		return
	phase = Phase.BUSY
	Captions.offer(self, [])
	_station.say_hint("")
	raised = yes
	if yes:
		_wager.show_amount(bet * 2)
		count_again()
		sound("hotel_chips", _wager.position, -8.0)
	_third()


func _third() -> void:
	await _pause(0.6)
	_draw(0.0)
	await _pause(0.9)
	var times := outcome(cards[0].code, cards[1].code, cards[2].code)
	var stake := bet * (2 if raised else 1)
	var said := "The card falls between. You win at %d to 1." % times if times > 0 else "The third card does not match. The bet is a push." if times == 0 else "The card does not fall between. You lose."
	if times == 11:
		said = "Three of a kind pays 11 to 1."
	_finish(stake * times, said)


func _finish(change: int, said: String) -> void:
	_wager.show_amount(0)
	Casino.pay(self, change)
	if change != 0:
		sound("hotel_chips", _wager.position, -8.0)
	Captions.say(self, said + ("" if change == 0 else "  %+d" % change), 3.5)
	fact("casino_vows_red_dog")
	phase = Phase.BET
	count_again()
	if _station.in_use():
		Casino.stake(self)
		_ask()


func _draw(x: float) -> void:
	var card := HotelPlayingCard.make(deck.pop_back())
	card.position = SHOE
	add_child(card)
	cards.append(card)
	card.slide(Vector3(x, TOP + 0.002, -0.12), true)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
