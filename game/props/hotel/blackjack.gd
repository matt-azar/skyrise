class_name HotelBlackjack
extends Prop
## Blackjack against a dealer who isn't there. The cards deal themselves.
##
## The dealer stands on 17. A blackjack pays three to two. Chips only change
## hands when a round ends, so leaving in the middle costs nothing.

enum Phase { BET, BUSY, PLAY }

const TOP := 0.785
const SHOE := Vector3(0.72, TOP + 0.05, -0.22)
const DISCARDS := Vector3(-0.72, TOP + 0.004, -0.22)
const BEAT := 0.42

var phase := Phase.BET
var bet := 10
var deck: Array[int] = []
var dealer: Array[HotelPlayingCard] = []
var hands: Array[Dictionary] = [] # cards, bet, done
var active := 0

var _station: PropStation
var _pile: HotelChipStack
var _wager: Array[HotelChipStack] = []
var _marker: MeshInstance3D
var _round := 0


func _ready() -> void:
	add_to_group(&"hotel_chips")
	_pile = _stack(Vector3(0.3, TOP, 0.34))
	for i: int in 4:
		_wager.append(_stack(Vector3.ZERO))
	for line: Array in [["BLACKJACK PAYS 3 TO 2", 0.034, -0.035], ["The dealer stands on 17", 0.02, 0.0]]:
		words(line[0], line[1], Vector3(0, TOP + 0.002, line[2]), Color(0.85, 0.72, 0.42, 0.85), "deco" if line[2] < 0.0 else "serif").rotation.x = -PI / 2.0
	_marker = ball(0.008, Vector3.ZERO, "#ffd27a g3")
	_marker.visible = false
	_station = station("Play blackjack", "", Vector3(1.7, 0.2, 0.9), Vector3(0, 0.82, 0.08), Vector3(0, 1.62, 0.78), Vector3(0, TOP, 0.02))
	_station.field_of_view = 58.0
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(count_again)


func count_again() -> void:
	var out := 0
	for hand: Dictionary in hands:
		out += int(hand.bet)
	_pile.show_amount(maxi(HotelChipStack.owned(self) - out, 0))


static func value(codes: Array[int]) -> int:
	var total := 0
	var aces := 0
	for code: int in codes:
		var rank := HotelPlayingCard.rank_of(code)
		aces += 1 if rank == 1 else 0
		total += mini(rank, 10)
	return total + 10 if aces > 0 and total <= 11 else total


## What the player may do now: "Hit", "Stand", "Double", "Split".
func choices() -> Array[String]:
	if phase != Phase.PLAY:
		return []
	var result: Array[String] = ["Hit", "Stand"]
	var hand := hands[active]
	var cards: Array = hand.cards
	var free := HotelChipStack.owned(self) - _staked() >= int(hand.bet)
	if cards.size() == 2 and free:
		result.append("Double")
		if hands.size() < 4 and mini(HotelPlayingCard.rank_of(cards[0].code), 10) == mini(HotelPlayingCard.rank_of(cards[1].code), 10):
			result.append("Split")
	return result


func deal() -> void:
	if phase != Phase.BET:
		return
	HotelChipStack.stake(self)
	bet = clampi(bet, HotelChipStack.LEAST, HotelChipStack.owned(self))
	phase = Phase.BUSY
	_round += 1
	var mine := _round
	Captions.offer(self, [])
	await _clear()
	if deck.size() < 20:
		deck = HotelPlayingCard.shuffled(2)
		sound("hotel_shuffle", SHOE, -10.0)
		await _pause(1.5)
	hands = [{"cards": [], "bet": bet, "done": false}]
	active = 0
	_show_bets()
	for i: int in 2:
		_draw(0)
		await _pause(BEAT)
		_draw_dealer(i == 0)
		await _pause(BEAT)
	if mine != _round:
		return
	if value(_codes(0)) == 21 or value(_dealer_codes()) == 21:
		await _pause(0.3)
		_finish_round()
		return
	phase = Phase.PLAY
	_offer()


func hit() -> void:
	if phase != Phase.PLAY:
		return
	phase = Phase.BUSY
	_draw(active)
	await _pause(BEAT + 0.15)
	phase = Phase.PLAY
	if value(_codes(active)) >= 21:
		stand()
	else:
		_offer()


func stand() -> void:
	if phase != Phase.PLAY:
		return
	hands[active].done = true
	for i: int in hands.size():
		if not hands[i].done:
			active = i
			if (hands[i].cards as Array).size() < 2:
				phase = Phase.BUSY
				_draw(i)
				await _pause(BEAT + 0.15)
				phase = Phase.PLAY
			if value(_codes(i)) == 21:
				stand()
			else:
				_offer()
			return
	_play_dealer()


func double() -> void:
	if not choices().has("Double"):
		return
	hands[active].bet = int(hands[active].bet) * 2
	_show_bets()
	sound("hotel_chips", Vector3(0, TOP, 0.35), -10.0)
	phase = Phase.BUSY
	_draw(active)
	await _pause(BEAT + 0.15)
	phase = Phase.PLAY
	stand()


func split() -> void:
	if not choices().has("Split"):
		return
	phase = Phase.BUSY
	var hand := hands[active]
	var moved: HotelPlayingCard = (hand.cards as Array).pop_back()
	hands.insert(active + 1, {"cards": [moved], "bet": hand.bet, "done": false})
	sound("hotel_chips", Vector3(0, TOP, 0.35), -10.0)
	_lay_hands()
	_show_bets()
	await _pause(BEAT)
	_draw(active)
	await _pause(BEAT + 0.15)
	phase = Phase.PLAY
	if value(_codes(active)) == 21:
		stand()
	else:
		_offer()


func _sit() -> void:
	HotelChipStack.stake(self)
	if phase == Phase.BET:
		_hint_bet()
	elif phase == Phase.PLAY:
		_offer()


func _on_pressed(event: InputEvent) -> void:
	match phase:
		Phase.BET:
			if event.is_action_pressed(&"right") or event.is_action_pressed(&"forward"):
				_change_bet(5)
			elif event.is_action_pressed(&"left") or event.is_action_pressed(&"back"):
				_change_bet(-5)
			elif event.is_action_pressed(&"fire"):
				deal()
		Phase.PLAY:
			var picked := Captions.picked(event)
			var able := choices()
			if picked < 0 or picked >= able.size():
				return
			match able[picked]:
				"Hit":
					hit()
				"Stand":
					stand()
				"Double":
					double()
				"Split":
					split()


func _change_bet(by: int) -> void:
	bet = clampi(bet + by, HotelChipStack.LEAST, maxi(HotelChipStack.owned(self), HotelChipStack.LEAST))
	sound("hotel_chips", Vector3(0, TOP, 0.4), -14.0, randf_range(0.9, 1.1))
	_hint_bet()


func _hint_bet() -> void:
	if hands.is_empty():
		_wager[0].position = Vector3(-0.02, TOP, 0.34)
		_wager[0].show_amount(bet)
	_station.say_hint("Bet %d of %d      [A] [D]  Change      [Space]  Deal" % [bet, HotelChipStack.owned(self)])


func _offer() -> void:
	_marker.visible = hands.size() > 1
	_marker.position = _hand_at(active) + Vector3(0, 0.01, 0.075)
	if not _station.in_use():
		return
	Captions.offer(self, choices())
	_station.say_hint("You have %d.   The dealer shows %d." % [value(_codes(active)), value([dealer[1].code] as Array[int])])


func _play_dealer() -> void:
	phase = Phase.BUSY
	Captions.offer(self, [])
	var alive := range(hands.size()).any(func(i: int) -> bool: return value(_codes(i)) <= 21)
	dealer[0].slide(dealer[0].position, true)
	await _pause(0.7)
	while alive and value(_dealer_codes()) < 17:
		_draw_dealer(false)
		await _pause(0.75)
	_finish_round()


func _finish_round() -> void:
	phase = Phase.BUSY
	Captions.offer(self, [])
	_marker.visible = false
	if not dealer[0].face_up:
		dealer[0].slide(dealer[0].position, true)
		await _pause(0.6)
	var house := value(_dealer_codes())
	var change := 0
	var words_: Array[String] = []
	var notes := HotelChipStack.book(self)
	for i: int in hands.size():
		var mine := value(_codes(i))
		var stake := int(hands[i].bet)
		var natural := hands.size() == 1 and (hands[i].cards as Array).size() == 2 and mine == 21
		var theirs := dealer.size() == 2 and house == 21
		notes.hands = int(notes.hands) + 1
		if mine > 21:
			change -= stake
			words_.append("%d. Too many." % mine)
		elif natural and not theirs:
			change += ceili(stake * 1.5)
			notes.won = int(notes.won) + 1
			words_.append("Blackjack.")
		elif theirs and not natural:
			change -= stake
			words_.append("The dealer has blackjack.")
		elif house > 21 or mine > house:
			change += stake
			notes.won = int(notes.won) + 1
			words_.append("The dealer goes over." if house > 21 else "%d beats %d." % [mine, house])
		elif mine == house:
			words_.append("%d each. Nobody wins." % mine)
		else:
			change -= stake
			words_.append("%d loses to %d." % [mine, house])
	hands.map(func(hand: Dictionary) -> void: hand.bet = 0)
	HotelChipStack.add(self, change)
	for stack: HotelChipStack in _wager:
		stack.show_amount(0)
	if change != 0:
		sound("hotel_chips", Vector3(0, TOP, 0.4), -8.0)
	Captions.say(self, " ".join(words_) + ("" if change == 0 else "  %+d" % change), 4.0)
	fact("hotel_blackjack")
	phase = Phase.BET
	if _station.in_use():
		HotelChipStack.stake(self)
		_station.say_hint("Bet %d of %d      [A] [D]  Change      [Space]  Deal" % [mini(bet, HotelChipStack.owned(self)), HotelChipStack.owned(self)])


func _clear() -> void:
	var old: Array[HotelPlayingCard] = dealer.duplicate()
	for hand: Dictionary in hands:
		for card: HotelPlayingCard in hand.cards:
			old.append(card)
	dealer.clear()
	hands.clear()
	for card: HotelPlayingCard in old:
		card.slide(DISCARDS, false, 0.0, 0.0, card != old[0])
	if not old.is_empty():
		await _pause(0.5)
	for card: HotelPlayingCard in old:
		card.queue_free()


func _draw(hand: int) -> void:
	(hands[hand].cards as Array).append(_new_card())
	_lay_hands()


func _draw_dealer(hidden: bool) -> void:
	var card := _new_card()
	dealer.append(card)
	for i: int in dealer.size():
		dealer[i].slide(Vector3((i - (dealer.size() - 1) / 2.0) * 0.085, TOP + 0.002 + i * 0.001, -0.2), dealer[i].face_up if dealer[i] != card else not hidden, 0.0, 0.0, dealer[i] != card)


func _new_card() -> HotelPlayingCard:
	var card := HotelPlayingCard.make(deck.pop_back())
	card.position = SHOE
	add_child(card)
	return card


func _lay_hands() -> void:
	for i: int in hands.size():
		var cards: Array = hands[i].cards
		for j: int in cards.size():
			var card: HotelPlayingCard = cards[j]
			var at := _hand_at(i) + Vector3((j - (cards.size() - 1) / 2.0) * 0.034, j * 0.0012, -j * 0.012)
			card.slide(at, true, 0.0, 0.0, card.position.distance_to(at) < 0.1)


func _hand_at(i: int) -> Vector3:
	return Vector3((i - (hands.size() - 1) / 2.0) * 0.26, TOP + 0.002, 0.13)


func _show_bets() -> void:
	for i: int in _wager.size():
		_wager[i].show_amount(int(hands[i].bet) if i < hands.size() else 0)
		if i < hands.size():
			_wager[i].position = _hand_at(i) + Vector3(-0.02, 0, 0.21)
	count_again()


func _staked() -> int:
	return hands.reduce(func(sum: int, hand: Dictionary) -> int: return sum + int(hand.bet), 0)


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
	await get_tree().create_timer(seconds, false).timeout
