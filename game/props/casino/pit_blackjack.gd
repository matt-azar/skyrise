class_name CasinoPitBlackjack
extends Prop
## A blackjack table that deals to one player. Each table has its own rules: how many decks, the
## limits, and what the dealer does with a soft 17. Lena looks under an ace or a ten first, so
## a double or a split never loses to a blackjack. Chips change hands only when a round ends.

enum Phase { BET, BUSY, PLAY, INSURE }

const TOP := 0.922
const DISCARDS := Vector3(-0.72, TOP + 0.03, -0.24)
const BEAT := 0.36

@export var picture := "long"
@export var decks := 6
@export var least := 5
@export var most := 100
@export var step := 5
@export var hits_soft_17 := false
@export var double_any_two := true ## Or only on 10 and 11.
@export var double_after_split := true

var phase := Phase.BET
var bet := 0
var deck: Array[int] = []
var dealer: Array[HotelPlayingCard] = []
var hands: Array[Dictionary] = [] # cards, bet, done
var active := 0
var insurance := 0
var last_change := 0

var _station: PropStation
var _lena: CasinoPitHouse
var _pile: HotelChipStack
var _wager: Array[HotelChipStack] = []
var _side: HotelChipStack
var _frame: CasinoPitFrame
var _counts: Label3D
var _mine: Array[Label3D] = [] # What each of the player's hands comes to.
var _done: MeshInstance3D
var _gone := 0 # Cards in the discard tray.


func _ready() -> void:
	remember()
	bet = least
	part(CasinoPitHouse.cloth("blackjack_" + picture, Vector2(2.0, 1.12), _outline()), Vector3(0, TOP, 0))
	_pile = _stack(Vector3(0.24, TOP, 0.33))
	_side = _stack(Vector3(-0.02, TOP, 0.09))
	for i: int in 4:
		_wager.append(_stack(Vector3.ZERO))
	_frame = CasinoPitFrame.new()
	_frame.position.y = TOP
	add_child(_frame)
	_counts = _count_label()
	for i: int in 4:
		_mine.append(_count_label())
	_done = box(Vector3(0.075, 0.001, 0.104), DISCARDS, "#efe6d0 r0.6")
	_done.hide()
	_lena = CasinoPitHouse.at(self, Vector3(0, TOP + 0.05, -0.42))
	_station = station("Play blackjack", "", Vector3(1.7, 0.2, 0.9), Vector3(0, TOP + 0.05, 0.05), Vector3(0, 1.72, 0.74), Vector3(0, TOP, 0.03))
	_station.field_of_view = 47.0
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(func() -> void:
		var house := Casino.of(self)
		if house != null:
			house.changed.connect(count_again)
		count_again())


func _count_label() -> Label3D:
	var label := words("", 0.032, Vector3(0, TOP + 0.09, -0.04), Color("ffe2a4"), "sign")
	label.rotation.x = -0.9
	label.outline_size = 12
	return label


## The cloth's edge: straight for the dealer and round for the players.
static func _outline() -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(-0.93, -0.5), Vector2(0.93, -0.5)])
	for i: int in 25:
		points.append(Vector2(0.93 * cos(PI * i / 24.0), -0.28 + 0.78 * sin(PI * i / 24.0)))
	return points


func capture() -> Variant:
	return {"bet": bet}


func restore(state: Variant) -> void:
	bet = clampi(int((state as Dictionary).get("bet", least)), least, most)


static func value(codes: Array[int]) -> int:
	var total := hard_value(codes)
	return total + 10 if is_soft(codes) else total


## True if an ace counts as eleven.
static func is_soft(codes: Array[int]) -> bool:
	return codes.any(func(code: int) -> bool: return HotelPlayingCard.rank_of(code) == 1) and hard_value(codes) <= 11


static func hard_value(codes: Array[int]) -> int:
	return codes.reduce(func(sum: int, code: int) -> int: return sum + mini(HotelPlayingCard.rank_of(code), 10), 0)


func choices() -> Array[String]:
	if phase == Phase.INSURE:
		return ["Take insurance", "No, thank you"]
	if phase != Phase.PLAY:
		return []
	var result: Array[String] = ["Hit", "Stand"]
	var hand := hands[active]
	var codes := _codes(active)
	if codes.size() == 2 and Casino.chips(self) - _staked() >= int(hand.bet):
		if (double_any_two or value(codes) in [10, 11]) and (double_after_split or hands.size() == 1):
			result.append("Double")
		if hands.size() < 4 and mini(HotelPlayingCard.rank_of(codes[0]), 10) == mini(HotelPlayingCard.rank_of(codes[1]), 10):
			result.append("Split")
	return result


## Plays a choice by its name.
func choose(what: String) -> void:
	if not choices().has(what):
		return
	match what:
		"Hit":
			await _hit()
		"Stand":
			_stand()
		"Double":
			await _double()
		"Split":
			await _split()
		"Take insurance":
			insurance = int(hands[0].bet) / 2
			sound("hotel_chips", _side.position, -10.0)
			_show_bets()
			await _peek()
		"No, thank you":
			await _peek()


func deal() -> void:
	if phase != Phase.BET:
		return
	Casino.stake(self)
	if Casino.chips(self) < least:
		Captions.say(self, "This table starts at %d." % least, 3.0)
		return
	bet = clampi(bet, least, mini(most, Casino.chips(self)))
	phase = Phase.BUSY
	Captions.offer(self, [])
	await _clear()
	if deck.size() < decks * 13 + 6: # The cut card
		await shuffle()
	hands = [{"cards": [], "bet": bet, "done": false}]
	active = 0
	insurance = 0
	_show_bets()
	for i: int in 2:
		_draw(0)
		await _pause(BEAT)
		_draw_dealer(i == 0)
		await _pause(BEAT)
	var up := HotelPlayingCard.rank_of(dealer[1].code)
	if up == 1 and Casino.chips(self) - _staked() >= maxi(bet / 2, 1) and bet > 1:
		_lena.call_out(["bj_insurance"] as Array[String], "Insurance?", 3.0)
		phase = Phase.INSURE
		_offer()
	else:
		await _peek()


func shuffle() -> void:
	deck = HotelPlayingCard.shuffled(decks)
	_gone = 0
	_show_discards()
	_lena.call_out(["bj_shuffle"] as Array[String], "Shuffling.", 2.0)
	sound("hotel_shuffle", Vector3(0.7, TOP, -0.25), -8.0)
	await _pause(1.5)


## The dealer looks under an ace or a ten, and the round ends at once if there is a blackjack.
func _peek() -> void:
	phase = Phase.BUSY
	Captions.offer(self, [])
	var up := HotelPlayingCard.rank_of(dealer[1].code)
	if up == 1 or up >= 10:
		var under := dealer[0]
		var look := create_tween()
		look.tween_property(under, "rotation:x", 0.18, 0.18)
		look.tween_property(under, "rotation:x", 0.0, 0.18)
		await _pause(0.5)
	var theirs := value(_dealer_codes()) == 21
	if insurance > 0 and not theirs:
		Captions.say(self, "No blackjack. You lose the insurance bet.", 3.0)
		_side.show_amount(0)
	if theirs or value(_codes(0)) == 21:
		await _pause(0.3)
		await _finish_round()
		return
	phase = Phase.PLAY
	_offer()


func _hit() -> void:
	phase = Phase.BUSY
	_draw(active)
	await _pause(BEAT + 0.12)
	_show_counts()
	phase = Phase.PLAY
	if value(_codes(active)) >= 21:
		_stand()
	else:
		_offer()


func _stand() -> void:
	hands[active].done = true
	for i: int in hands.size():
		if not hands[i].done:
			active = i
			if value(_codes(i)) == 21:
				_stand()
			else:
				_offer()
			return
	_play_dealer()


func _double() -> void:
	hands[active].bet = int(hands[active].bet) * 2
	_show_bets()
	sound("hotel_chips", _pile.position, -10.0)
	phase = Phase.BUSY
	_draw(active)
	await _pause(BEAT + 0.2)
	_show_counts()
	phase = Phase.PLAY
	_stand()


## Both hands get their second card at once. Split aces get no more than that.
func _split() -> void:
	phase = Phase.BUSY
	var hand := hands[active]
	var aces := HotelPlayingCard.rank_of(_codes(active)[0]) == 1
	var moved: HotelPlayingCard = (hand.cards as Array).pop_back()
	hands.insert(active + 1, {"cards": [moved], "bet": hand.bet, "done": aces})
	sound("hotel_chips", _pile.position, -10.0)
	_lay_hands()
	_show_counts()
	_show_bets()
	await _pause(BEAT)
	_draw(active)
	await _pause(BEAT)
	_draw(active + 1)
	await _pause(BEAT + 0.12)
	phase = Phase.PLAY
	if aces or value(_codes(active)) == 21:
		_stand()
	else:
		_offer()


func _sit() -> void:
	Casino.stake(self)
	var held := Hands.carried(self)
	if held != null and held.id == &"casino_pit_deck" and phase == Phase.BET:
		if decks == 1:
			Hands.of(_station.player).discard()
			Captions.say(self, "The table deals from your deck.", 3.0)
			phase = Phase.BUSY
			await _clear()
			await shuffle()
			phase = Phase.BET
		else:
			Captions.say(self, "This table deals from a shoe. You can use the deck at the one-deck table.", 4.0)
	match phase:
		Phase.BET:
			_hint_bet()
		Phase.PLAY, Phase.INSURE:
			_offer()


func _on_pressed(event: InputEvent) -> void:
	match phase:
		Phase.BET:
			if event.is_action_pressed(&"right", true) or event.is_action_pressed(&"forward", true):
				_change_bet(step)
			elif event.is_action_pressed(&"left", true) or event.is_action_pressed(&"back", true):
				_change_bet(-step)
			elif event.is_action_pressed(&"fire"):
				deal()
		Phase.PLAY, Phase.INSURE:
			var picked := Captions.picked(event)
			var able := choices()
			if picked >= 0 and picked < able.size():
				choose(able[picked])


func _change_bet(by: int) -> void:
	var before := bet
	bet = clampi(bet + by, least, maxi(mini(most, Casino.chips(self)), least))
	if bet != before:
		sound("hotel_chips", _pile.position, -14.0, randf_range(0.9, 1.1))
	_hint_bet()


func _hint_bet() -> void:
	if hands.is_empty():
		_wager[0].position = _bet_at(0, 1)
		_wager[0].show_amount(bet)
	if _station.in_use():
		_station.say_hint("%d to %d.   Bet %d of %d\n[A] [D]  Change     [Space]  Deal" % [least, most, bet, Casino.chips(self)])


func _offer() -> void:
	_show_counts()
	var spot := _hand_at(active)
	var around: Array[Rect2] = []
	if hands.size() > 1:
		around.append(Rect2(spot.x - 0.075, spot.z - 0.07, 0.15, 0.14))
	_frame.outline(around)
	if not _station.in_use():
		return
	Captions.offer(self, choices())
	if phase == Phase.INSURE:
		_station.say_hint("The dealer shows an ace. Insurance costs %d and pays 2 to 1 if there is a ten under it." % (bet / 2))
	else:
		var codes := _codes(active)
		_station.say_hint("You have %s%d.   The dealer shows %d." % ["a soft " if is_soft(codes) else "", value(codes), value([dealer[1].code] as Array[int])])


func _play_dealer() -> void:
	phase = Phase.BUSY
	Captions.offer(self, [])
	_frame.outline([] as Array[Rect2])
	var alive := range(hands.size()).any(func(i: int) -> bool: return value(_codes(i)) <= 21)
	dealer[0].slide(dealer[0].position, true)
	await _pause(0.6)
	_show_counts()
	while alive and _dealer_draws():
		_draw_dealer(false)
		await _pause(0.65)
		_show_counts()
	await _finish_round()


func _dealer_draws() -> bool:
	var codes := _dealer_codes()
	return value(codes) < 17 or hits_soft_17 and value(codes) == 17 and is_soft(codes)


func _finish_round() -> void:
	phase = Phase.BUSY
	Captions.offer(self, [])
	if not dealer[0].face_up:
		dealer[0].slide(dealer[0].position, true)
		await _pause(0.55)
	_show_counts()
	var house := value(_dealer_codes())
	var theirs := dealer.size() == 2 and house == 21
	var change := 0
	var words_: Array[String] = []
	var call_ := ""
	if insurance > 0:
		change += insurance * 2 if theirs else -insurance
		if theirs:
			words_.append("The insurance pays.")
	for i: int in hands.size():
		var mine := value(_codes(i))
		var stake := int(hands[i].bet)
		var natural := hands.size() == 1 and _codes(i).size() == 2 and mine == 21
		var won := 0
		CasinoPitHouse.count(self, "hands")
		if mine > 21:
			won = -stake
			words_.append("%d. You go over." % mine)
			call_ = "bj_bust"
		elif natural and not theirs:
			won = floori(stake * 1.5)
			words_.append("Blackjack.")
			call_ = "bj_blackjack"
		elif theirs and not natural:
			won = -stake
			words_.append("The dealer has blackjack.")
			call_ = "bj_house"
		elif house > 21 or mine > house:
			won = stake
			words_.append("The dealer goes over." if house > 21 else "%d beats %d." % [mine, house])
			call_ = "bj_dealer_bust" if house > 21 else ""
		elif mine == house:
			words_.append("%d each. A push." % mine)
			call_ = "bj_push"
		else:
			won = -stake
			words_.append("%d loses to %d." % [mine, house])
			call_ = ""
		if won > 0:
			CasinoPitHouse.count(self, "hands_won")
		change += won
	last_change = change
	for hand: Dictionary in hands:
		hand.bet = 0
	insurance = 0
	_side.show_amount(0)
	for stack: HotelChipStack in _wager:
		stack.show_amount(0)
	Casino.pay(self, change)
	if change != 0:
		sound("hotel_chips", _pile.position, -6.0)
	var said: Array[String] = []
	if not call_.is_empty() and hands.size() == 1:
		said.append(call_)
	_lena.call_out(said, " ".join(words_) + ("" if change == 0 else "   %+d" % change), 4.0)
	if change > 0:
		Casino.win(self, "blackjack", change)
	fact("casino_pit_blackjack")
	phase = Phase.BET
	if _station.in_use():
		Casino.stake(self)
		_hint_bet()


func _clear() -> void:
	var old: Array[HotelPlayingCard] = dealer.duplicate()
	for hand: Dictionary in hands:
		for card: HotelPlayingCard in hand.cards:
			old.append(card)
	dealer.clear()
	hands.clear()
	_counts.text = ""
	for label: Label3D in _mine:
		label.text = ""
	_frame.outline([] as Array[Rect2])
	for card: HotelPlayingCard in old:
		card.slide(DISCARDS + Vector3.UP * _gone * HotelPlayingCard.THICK, false, 0.0, 0.0, card != old[0])
	if not old.is_empty():
		await _pause(0.5)
	_gone += old.size()
	_show_discards()
	for card: HotelPlayingCard in old:
		card.queue_free()


func _show_discards() -> void:
	_done.visible = _gone > 0
	_done.scale.y = maxf(_gone * HotelPlayingCard.THICK / 0.001, 0.01)
	_done.position.y = DISCARDS.y + _gone * HotelPlayingCard.THICK / 2.0


func _show_counts() -> void:
	for i: int in _mine.size():
		var held := (hands[i].cards as Array).size() if i < hands.size() else 0
		_mine[i].text = "%s%d" % ["Soft " if is_soft(_codes(i)) and value(_codes(i)) < 21 else "", value(_codes(i))] if held > 1 else ""
		if held > 1:
			_mine[i].position = _hand_at(i) + Vector3(0.062 + held * 0.016 + _mine[i].text.length() * 0.007, 0.03, 0.0)
	if dealer.is_empty() or hands.is_empty():
		return
	_counts.text = "%d" % value(_dealer_codes()) if dealer[0].face_up else ""
	_counts.position = Vector3(0.13 + dealer.size() * 0.04, TOP + 0.03, -0.17)


func _draw(hand: int) -> void:
	(hands[hand].cards as Array).append(_new_card())
	_lay_hands()


func _draw_dealer(hidden: bool) -> void:
	var card := _new_card()
	dealer.append(card)
	for i: int in dealer.size():
		dealer[i].slide(Vector3((i - (dealer.size() - 1) / 2.0) * 0.08, TOP + 0.002 + i * 0.001, -0.2), dealer[i].face_up if dealer[i] != card else not hidden, 0.0, 0.0, dealer[i] != card)


func _new_card() -> HotelPlayingCard:
	if deck.is_empty():
		deck = HotelPlayingCard.shuffled(decks)
	var card := HotelPlayingCard.make(deck.pop_back())
	card.position = Vector3(0.62, TOP + 0.05, -0.2)
	add_child(card)
	return card


func _lay_hands() -> void:
	for i: int in hands.size():
		var cards: Array = hands[i].cards
		for j: int in cards.size():
			var card: HotelPlayingCard = cards[j]
			var at := _hand_at(i) + Vector3((j - (cards.size() - 1) / 2.0) * 0.032, j * 0.0012, -j * 0.012)
			card.slide(at, true, 0.0, 0.0, card.position.distance_to(at) < 0.1)


func _hand_at(i: int) -> Vector3:
	return Vector3((i - (hands.size() - 1) / 2.0) * 0.24 + (0.1 if hands.size() > 1 else 0.0), TOP + 0.002, 0.2)


func _bet_at(i: int, all: int) -> Vector3:
	return Vector3((i - (all - 1) / 2.0) * 0.24 + (0.09 if all > 1 else -0.01), TOP, 0.37 if all == 1 else 0.33)


func _show_bets() -> void:
	for i: int in _wager.size():
		_wager[i].show_amount(int(hands[i].bet) if i < hands.size() else 0)
		if i < hands.size():
			_wager[i].position = _bet_at(i, hands.size())
	_side.show_amount(insurance)
	count_again()


func count_again() -> void:
	_pile.position = Vector3(0.24, TOP, 0.33) if hands.size() < 2 else Vector3(-0.68, TOP, 0.06) # Out of the way of split hands.
	_pile.show_amount(clampi(Casino.chips(self) - _staked(), 0, 1000))


func _staked() -> int:
	return insurance + hands.reduce(func(sum: int, hand: Dictionary) -> int: return sum + int(hand.bet), 0)


func _codes(hand: int) -> Array[int]:
	var result: Array[int] = []
	for card: HotelPlayingCard in hands[hand].cards:
		result.append(card.code)
	return result


func _dealer_codes() -> Array[int]:
	var result: Array[int] = []
	for card: HotelPlayingCard in dealer:
		result.append(card.code)
	return result


func _stack(at: Vector3) -> HotelChipStack:
	var stack := HotelChipStack.new()
	stack.position = at
	add_child(stack)
	return stack


func _pause(seconds: float) -> void:
	await get_tree().create_timer(CasinoPitHouse.paced(self, seconds), false).timeout
