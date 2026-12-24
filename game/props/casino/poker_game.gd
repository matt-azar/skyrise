class_name CasinoPokerGame
extends RefCounted
## One poker table's rules, without anything to see: five-card draw with antes and fixed
## limits, or Texas hold'em without limit. Seats count from 0 and play goes clockwise.
##
## `start()` deals. Then `turn` is the seat to `act` in Phase.BET, or to `exchange` in
## Phase.DRAW, until Phase.OVER. Everything that happens is added to `events`, so a table
## can show it one step at a time.

enum Phase { IDLE, BET, DRAW, OVER }

const MOST_THROWN := 3
const MOST_RAISES := 4 # In a round with fixed limits, counting the first bet.

var draw := false
var small := 1 ## The small blind, or the ante.
var big := 2
var stacks: Array[int] = []
var cards: Array[Array] = []
var live: Array[bool] = [] ## Dealt in and not folded.
var bets: Array[int] = [] ## In this round.
var put: Array[int] = [] ## In the whole hand.
var board: Array[int] = []
var deck: Array[int] = []
var button := -1
var turn := -1
var street := 0
var phase := Phase.IDLE
var current := 0 ## The bet to match.
var least := 0 ## The smallest raise.
var raises := 0
var last_raiser := -1
var pots: Array[Dictionary] = [] ## "amount", "winners" and "score", once it is over.
var shown: Array[int] = [] ## Seats that turned their cards over.
var gains: Array[int] = [] ## What each seat won or lost.
var events: Array[Dictionary] = []

var _acted: Array[bool] = []
var _exchanged: Array[bool] = []


func _init(is_draw: bool, new_stacks: Array[int], new_small := 1, new_big := 2) -> void:
	draw = is_draw
	stacks = new_stacks.duplicate()
	small = new_small
	big = new_big
	for list: Array in [cards, live, bets, put, gains, _acted, _exchanged]:
		list.resize(stacks.size())
	for i: int in stacks.size():
		cards[i] = [] as Array[int]


func seats() -> int:
	return stacks.size()


func pot() -> int:
	return put.reduce(func(sum: int, each: int) -> int: return sum + each, 0)


func live_count() -> int:
	return live.count(true)


## Deals a hand. `with` is a deck to use, dealt from its end. False if too few can play.
func start(with: Array[int] = []) -> bool:
	if stacks.filter(func(each: int) -> bool: return each > 0).size() < 2:
		return false
	deck = with.duplicate() if not with.is_empty() else HotelPlayingCard.shuffled()
	events.clear()
	board.clear()
	pots.clear()
	shown.clear()
	street = 0
	last_raiser = -1
	for i: int in seats():
		live[i] = stacks[i] > 0
		(cards[i] as Array).clear()
		put[i] = 0
		bets[i] = 0
		gains[i] = 0
		_acted[i] = false
		_exchanged[i] = false
	button = _after(button)
	phase = Phase.BET
	raises = 0
	current = 0
	least = big
	if draw:
		for i: int in seats():
			if live[i]:
				_pay(i, small, false)
				events.append({"what": "ante", "seat": i, "to": put[i]})
		turn = button
	else:
		# With two players the button posts the small blind.
		var first := button if live_count() == 2 else _after(button)
		var second := _after(first)
		_pay(first, small)
		events.append({"what": "small", "seat": first, "to": bets[first]})
		_pay(second, big)
		events.append({"what": "big", "seat": second, "to": bets[second]})
		current = big
		raises = 1
		turn = second
	for round_: int in 5 if draw else 2:
		var seat := button
		for i: int in live_count():
			seat = _after(seat)
			(cards[seat] as Array).append(deck.pop_back())
			events.append({"what": "deal", "seat": seat, "code": (cards[seat] as Array)[-1]})
	_next()
	return true


## What `turn` may do: "call" chips to match, whether it "can_raise", and "low" and "high"
## for what the bet may be raised to.
func legal() -> Dictionary:
	if phase != Phase.BET:
		return {}
	var most := bets[turn] + stacks[turn]
	var others := false
	for i: int in seats():
		others = others or (i != turn and live[i] and stacks[i] > 0)
	var low := mini(current + least, most)
	return {
		"call": mini(current - bets[turn], stacks[turn]),
		"can_raise": others and not _acted[turn] and most > current and not (draw and raises >= MOST_RAISES),
		"low": low,
		"high": low if draw else most,
	}


## Folds, calls (or checks), or raises to `to`. False, and nothing happens, if that isn't allowed.
func act(what: StringName, to := 0) -> bool:
	if phase != Phase.BET:
		return false
	var may := legal()
	var seat := turn
	match what:
		&"fold":
			live[seat] = false
			events.append({"what": "fold", "seat": seat})
		&"call":
			var due: int = may.call
			_pay(seat, due)
			events.append({"what": "check" if due == 0 else "call", "seat": seat, "to": bets[seat], "all_in": stacks[seat] == 0})
		&"raise":
			if not may.can_raise or to < int(may.low) or to > int(may.high):
				return false
			var first := current == 0
			var by := to - current
			_pay(seat, to - bets[seat])
			current = to
			if by >= least: # A short all-in doesn't let those who have acted raise again.
				least = by if not draw else least
				_acted.fill(false)
			raises += 1
			last_raiser = seat
			events.append({"what": "bet" if first else "raise", "seat": seat, "to": to, "all_in": stacks[seat] == 0})
		_:
			return false
	_acted[seat] = true
	_next()
	return true


## Throws away the cards at these places and draws as many. False if that isn't allowed.
func exchange(places: Array[int]) -> bool:
	if phase != Phase.DRAW or places.size() > MOST_THROWN:
		return false
	for i: int in places.size():
		if places[i] < 0 or places[i] > 4 or places.find(places[i]) != i:
			return false
	var hand: Array = cards[turn]
	for place: int in places:
		hand[place] = deck.pop_back()
	events.append({"what": "exchange", "seat": turn, "places": places.duplicate()})
	_exchanged[turn] = true
	turn = _after(turn)
	if _exchanged[turn]:
		phase = Phase.BET
		turn = button
		least = big * 2
		_next()
	return true


## The best hand a seat has now, as CasinoPokerHand.score gives it.
func worth(seat: int) -> int:
	var all: Array[int] = []
	all.assign((cards[seat] as Array) + board)
	return CasinoPokerHand.score(all)


## The next seat that is still in the hand, or -1.
func _after(seat: int) -> int:
	for i: int in range(1, seats() + 1):
		var next := posmod(seat + i, seats())
		if live[next]:
			return next
	return -1


func _pay(seat: int, amount: int, counts := true) -> void:
	var paid := mini(amount, stacks[seat])
	stacks[seat] -= paid
	put[seat] += paid
	if counts:
		bets[seat] += paid


## Finds who acts next, or ends the round.
func _next() -> void:
	if live_count() == 1:
		_give_back()
		_finish(false)
		return
	var able := 0
	for i: int in seats():
		able += 1 if live[i] and stacks[i] > 0 else 0
	var seat := turn
	for i: int in seats():
		seat = posmod(seat + 1, seats())
		if live[seat] and stacks[seat] > 0 and (bets[seat] < current or (not _acted[seat] and able > 1)):
			turn = seat
			return
	_give_back()
	_next_street()


## Returns what nobody could match.
func _give_back() -> void:
	var top := bets.find(bets.max())
	var second := 0
	for i: int in seats():
		if i != top:
			second = maxi(second, bets[i])
	var over := bets[top] - second
	if over > 0:
		stacks[top] += over
		put[top] -= over
		bets[top] = second
		events.append({"what": "back", "seat": top, "amount": over})


func _next_street() -> void:
	events.append({"what": "gather"})
	bets.fill(0)
	_acted.fill(false)
	current = 0
	raises = 0
	least = big
	street += 1
	if draw:
		if street == 1:
			phase = Phase.DRAW
			turn = _after(button)
			events.append({"what": "draw"})
			return
		_finish(true)
		return
	if street == 4:
		_finish(true)
		return
	deck.pop_back() # One card is burned before each deal.
	for i: int in 3 if street == 1 else 1:
		board.append(deck.pop_back())
	events.append({"what": "board", "street": street, "codes": board.duplicate()})
	turn = button
	_next()


func _finish(show: bool) -> void:
	phase = Phase.OVER
	turn = -1
	var scores: Dictionary[int, int] = {}
	var seat := last_raiser if last_raiser >= 0 and live[last_raiser] else _after(button)
	for i: int in live_count():
		scores[seat] = worth(seat) if show else 0
		if show:
			shown.append(seat)
		seat = _after(seat)
	# Each amount that somebody still in is all in for makes a pot of its own.
	var levels: Array[int] = []
	for each: int in scores:
		if not levels.has(put[each]):
			levels.append(put[each])
	levels.sort()
	var below := 0
	for level: int in levels:
		var amount := 0
		for i: int in seats():
			amount += mini(put[i], level) - mini(put[i], below)
			if level == levels[-1]:
				amount += maxi(put[i] - level, 0)
		below = level
		var best := -1
		var winners: Array[int] = []
		var next := _after(button)
		for i: int in live_count(): # From the button's left, who get the odd chips.
			if put[next] >= level:
				if scores[next] > best:
					best = scores[next]
					winners = []
				if scores[next] == best:
					winners.append(next)
			next = _after(next)
		pots.append({"amount": amount, "winners": winners, "score": best})
	for i: int in seats():
		gains[i] = -put[i]
	for each: Dictionary in pots:
		var winners: Array = each.winners
		for i: int in winners.size():
			var share := int(each.amount) / winners.size() + (1 if i < int(each.amount) % winners.size() else 0)
			stacks[winners[i]] += share
			gains[winners[i]] += share
	put.fill(0)
	bets.fill(0)
	events.append({"what": "over", "show": show})
