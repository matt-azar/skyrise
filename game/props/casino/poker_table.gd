class_name CasinoPokerTable
extends CasinoPokerCardTable
## A poker table. The player sits at its south side, and empty chairs play the other seats.
##
## "holdem" is the feature table: no limit, and each chair that loses its chips leaves until
## none is left. "draw" is the easy table, where everybody always has chips. The rules are in
## CasinoPokerGame and the chairs' play in CasinoPokerMind. Chips are settled when a hand
## ends. Leaving in the middle only makes the table wait.

signal answered
signal hand_over

const GROUP := &"casino_poker_boards" ## Told with `count_again()` after each hand.
const BUY := {"holdem": 100, "draw": 40}
const BLINDS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(1, 2), Vector2i(2, 4), Vector2i(3, 6), Vector2i(5, 10), Vector2i(10, 20)] ## By how many chairs have left.
const LARGE := 1.3 # The player's own cards and the board, so they can be read.
const PLATE := Color("2a1c10")

@export var rules := "holdem"
@export var chairs := "PokerFeatureChair" ## The chairs' node names, before their number.

var game: CasinoPokerGame
var stacks: Array[int] = []
var names: Array[Dictionary] = []
var choices: Array[Dictionary] = [] ## What the player may answer now: "label", "what" and "to".
var throwing: Array[int] = []
var charms: Array[CasinoPokerCharm] = []
var ivy: CasinoPokerIvy
var hands := 0
var won := 0
var noted: Dictionary = {} ## By chair: how often its habit showed at a showdown, and how often it told the truth.

var _edges: Array[Vector3] = [] # Where each seat's place meets the rail. The player's is first.
var _ways: Array[Vector3] = [] # From there toward the table.
var _held: Array[Array] = []
var _board: Array[HotelPlayingCard] = []
var _piles: Array[HotelChipStack] = []
var _wagers: Array[HotelChipStack] = []
var _pot: HotelChipStack
var _plates: Array[Label3D] = []
var _button: Node3D
var _pad: Label3D
var _chairs: Array[Node3D] = []
var _stood: Array[Transform3D] = []
var _box: Vector3
var _size := 0 # Which of _sizes() the player would raise to.
var _told: Dictionary[int, String] = {}
var _playing := false
var _shown_stacks: Array[int] = []
var _shown_bets: Array[int] = []
var _shown_pot := 0
var _last_button := -1
var _run := 0


func _ready() -> void:
	_dice.randomize()
	var feature := rules == "holdem"
	names = CasinoPokerChairs.FEATURE if feature else CasinoPokerChairs.PARLOR
	if feature:
		_place([Vector2(0, 0.78), Vector2(-1.44, 0.47), Vector2(-1.48, -0.42), Vector2(-0.74, -0.78), Vector2(0.74, -0.78), Vector2(1.55, -0.25)], 0.82)
		_box = Vector3(1.26, TOP, 0.44)
		ivy = CasinoPokerIvy.new()
		ivy.position = Vector3(0, TOP, -0.78)
		add_child(ivy)
		ivy.set_up(self)
	else:
		_place([Vector2(0, 0.86), Vector2(-0.82, 0.27), Vector2(-0.51, -0.7), Vector2(0.51, -0.7), Vector2(0.82, 0.27)], 0.0)
		_box = Vector3(0, TOP, -0.64)
	_deal_box()
	stacks.append(0)
	for i: int in _edges.size():
		var along := _ways[i].cross(Vector3.UP)
		_held.append([])
		_piles.append(chips_at(_edges[i] + _ways[i] * 0.17 + along * (0.17 if i > 0 else 0.36)))
		_wagers.append(chips_at(_edges[i] + _ways[i] * (0.44 if i > 0 else 0.55) - along * 0.03))
		_shown_bets.append(0)
		if i == 0:
			_plates.append(null)
			continue
		stacks.append(BUY[rules])
		charms.append(CasinoPokerCharm.make(names[i - 1].charm, self, _edges[i] + _ways[i] * 0.15 - along * 0.2))
		_plates.append(_plate(i))
	_shown_stacks = stacks.duplicate()
	_pot = chips_at(Vector3(0.4, TOP, -0.3) if feature else Vector3(-0.05, TOP, -0.16))
	_button = pivot(_edges[-1] + _ways[-1] * 0.32)
	cylinder(0.034, 0.007, Vector3(0, 0.0035, 0), "#f2ead6 r0.3", _button)
	words("DEALER", 0.012, Vector3(0, 0.0075, 0), Color("7c1e26"), "bold", _button).rotation.x = -PI / 2.0
	_notepad()
	if feature:
		sit_down("Play Texas hold'em", Vector3(1.5, 0.3, 0.55), Vector3(0, 0.82, 0.62), Vector3(0, 1.72, 1.42), Vector3(0, TOP, -0.75), 66.0)
	else:
		sit_down("Play five-card draw", Vector3(1.1, 0.3, 0.55), Vector3(0, 0.82, 0.68), Vector3(0, 1.66, 1.28), Vector3(0, TOP, -0.35), 64.0)
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void: answered.emit())
	_station.pressed.connect(_on_pressed)
	grille(_box + Vector3(0, 0.2, 0))
	_show_stacks()
	remember()
	FloorManager.when_complete(_settle_in)


func capture() -> Dictionary:
	return {"stacks": stacks.duplicate(), "hands": hands, "won": won, "noted": noted.duplicate(true), "button": _last_button}


func restore(state: Dictionary) -> void:
	_run += 1 # A hand that was being dealt is gone.
	game = null
	_playing = false
	answered.emit()
	for hand: Array in _held:
		hand.map(func(card: HotelPlayingCard) -> void: card.queue_free())
		hand.clear()
	_board.map(func(card: HotelPlayingCard) -> void: card.queue_free())
	_board.clear()
	var kept: Array = state.get("stacks", [])
	for i: int in mini(kept.size(), stacks.size()):
		stacks[i] = int(kept[i])
	hands = int(state.get("hands", 0))
	won = int(state.get("won", 0))
	_last_button = int(state.get("button", -1))
	noted = {}
	for chair: String in state.get("noted", {}):
		var pair: Array = state.noted[chair]
		noted[chair] = [int(pair[0]), int(pair[1])]
	_clean_up()
	_write_notes()


## How many of the chairs have lost everything.
func gone() -> int:
	return stacks.slice(1).count(0) if rules == "holdem" else 0


func is_waiting() -> bool:
	return game == null or (game.phase == CasinoPokerGame.Phase.OVER and game.events.is_empty())


# --- A hand

## Deals the next hand. `with` is a deck to use, for tests.
func deal(with: Array[int] = []) -> void:
	if not is_waiting() or _playing:
		return
	Casino.stake(self)
	if gone() == names.size():
		for i: int in range(1, stacks.size()):
			stacks[i] = BUY[rules]
		_seat_chairs()
	var owned := Casino.chips(self)
	stacks[0] = mini(maxi(stacks[0], BUY[rules]), owned)
	for i: int in range(1, stacks.size()):
		if rules == "draw" and stacks[i] < 10:
			stacks[i] = BUY[rules]
			_plates[i].text = _line(i, "buys in again")
	var blinds := BLINDS[gone()] if rules == "holdem" else Vector2i(1, 2)
	_clear_cards()
	hands += 1
	_told.clear()
	game = CasinoPokerGame.new(rules == "draw", stacks, blinds.x, blinds.y)
	game.button = _last_button if _last_button >= 0 else _dice.randi_range(0, stacks.size() - 1)
	game.start(with)
	_last_button = game.button
	_shown_stacks = stacks.duplicate()
	_shown_bets.fill(0)
	_shown_pot = 0
	_show_stacks()
	for i: int in range(1, stacks.size()):
		_plates[i].text = _line(i, "")
	var spot := _edges[game.button] + _ways[game.button] * 0.33
	create_tween().tween_property(_button, "position", spot + _ways[game.button].cross(Vector3.UP) * (-0.14 if game.button > 0 else -0.3), 0.4)
	sound("hotel_shuffle", _box, -12.0)
	call_out("deal" if rules == "holdem" else "ante")
	if ivy != null:
		ivy.deal(_box)
	_play()


## Shows what has happened and lets each seat act, until the hand is over or the player leaves.
func _play() -> void:
	if _playing:
		return
	_playing = true
	var run := _run
	while _station.in_use() and not is_waiting():
		if not game.events.is_empty():
			await _show(game.events.pop_front())
		elif game.turn == 0:
			_ask()
			await answered
			if run == _run:
				choices.clear()
				Captions.offer(self, [])
		elif game.phase == CasinoPokerGame.Phase.DRAW:
			await _wait(0.45)
			if run == _run:
				game.exchange(CasinoPokerMind.throw(game.cards[game.turn], names[game.turn - 1], _dice))
		else:
			await _chair_acts()
		if run != _run:
			return
	_playing = false
	if _station.in_use():
		_hint_next()


func _chair_acts() -> void:
	var run := _run
	var seat := game.turn
	await _wait(_dice.randf_range(0.3, 0.7))
	if run != _run:
		return
	var move := CasinoPokerMind.choose(game, names[seat - 1], _dice)
	if CasinoPokerChairs.shows(names[seat - 1], move.mood, _dice) and move.what != &"fold":
		_told[seat] = move.mood
		charms[seat - 1].fidget(_chairs[seat - 1] if _chairs.size() >= seat else null)
		await _wait(0.9)
		if run != _run:
			return
	game.act(move.what, move.to)


func _show(event: Dictionary) -> void:
	var seat: int = event.get("seat", -1)
	match String(event.what):
		"ante":
			_shown_stacks[seat] -= int(event.to)
			_shown_pot += int(event.to)
			clatter(_edges[seat], -18.0)
			await _wait(0.08)
		"small", "big":
			_bet(seat, event.to)
			_note(seat, "blind %d" % event.to)
			await _wait(0.25)
		"deal":
			var card := new_card(event.code, _box + Vector3.UP * 0.04, LARGE if seat == 0 else 1.0)
			_held[seat].append(card)
			_lay(seat, false)
			await _wait(0.11)
		"check":
			_note(seat, "checks")
			_say(seat, "checks", "check")
			sound("hotel_tock", _edges[seat], -16.0)
			await _wait(0.6)
		"call":
			_bet(seat, event.to)
			_note(seat, "all in" if event.all_in else "calls %d" % event.to)
			_say(seat, "calls %d%s" % [event.to, " and is all in" if event.all_in else ""], "call")
			await _wait(0.7)
		"bet", "raise":
			_bet(seat, event.to)
			var doing := "bets" if event.what == "bet" else "raises to"
			_note(seat, "all in" if event.all_in else "%s %d" % [doing, event.to])
			_say(seat, "is all in for %d" % event.to if event.all_in else "%s %d" % [doing, event.to], "all_in" if event.all_in else "raise")
			await _wait(1.0)
		"fold":
			_note(seat, "out")
			_say(seat, "folds", "fold")
			muck(_held[seat], _box + Vector3.UP * 0.02)
			_held[seat] = []
			sound("hotel_card", _edges[seat], -14.0)
			await _wait(0.5)
		"back":
			_shown_bets[seat] -= int(event.amount)
			_shown_stacks[seat] += int(event.amount)
			_show_stacks()
		"gather":
			_gather()
			for i: int in range(1, stacks.size()):
				if not _held[i].is_empty():
					_note(i, "all in" if _shown_stacks[i] == 0 else "")
			await _wait(0.4)
		"board":
			call_out(["", "flop", "fourth", "river"][int(event.street)])
			while _board.size() < (event.codes as Array).size():
				var i := _board.size()
				var card := new_card(event.codes[i], _box + Vector3.UP * 0.04, LARGE)
				_board.append(card)
				card.slide(Vector3(-0.24 + i * 0.112, TOP + 0.002, -0.3), true)
				var run := _run
				await _wait(0.3)
				if run != _run:
					return
			await _wait(0.5)
		"draw":
			call_out("draw")
			await _wait(0.5)
		"exchange":
			await _exchange(seat, event.places)
		"over":
			await _finish(event.show)


func _exchange(seat: int, places: Array) -> void:
	var many := places.size()
	_note(seat, "draws %d" % many if many > 0 else "stands pat")
	if seat > 0:
		Captions.say(self, "%s %s." % [_name(seat), "draws %d" % many if many > 0 else "stands pat"], 1.6)
	var thrown: Array = []
	for place: int in places:
		thrown.append(_held[seat][place])
	if not thrown.is_empty():
		muck(thrown, _box + Vector3.UP * 0.02)
	var run := _run
	await _wait(0.3)
	for place: int in places:
		if run != _run:
			return
		_held[seat][place] = new_card(game.cards[seat][place], _box + Vector3.UP * 0.04, LARGE if seat == 0 else 1.0)
		_lay(seat, false)
		await _wait(0.16)
	await _wait(0.35)


func _finish(show: bool) -> void:
	var run := _run
	_gather()
	if show:
		if game.live[0] or _pace() == 1.0:
			call_out("show")
		for seat: int in game.shown:
			_lay(seat, true)
			_note(seat, _short(game.worth(seat)))
			if seat > 0:
				Captions.say(self, "%s has %s." % [_name(seat), CasinoPokerHand.title(game.worth(seat))], 2.0)
				await _wait(1.1)
				if run != _run:
					return
	var takers: Array[int] = []
	for pot: Dictionary in game.pots:
		for seat: int in pot.winners:
			if not takers.has(seat):
				takers.append(seat)
	var before := stacks.duplicate()
	stacks = game.stacks.duplicate()
	_shown_stacks = stacks.duplicate()
	_shown_pot = 0
	_show_stacks()
	clatter(_edges[takers[0]], -6.0)
	var gain := game.gains[0]
	if gain != 0:
		Casino.pay(self, gain)
	Captions.say(self, _verdict(takers, show, gain), 4.5)
	if takers.has(0) and gain > 0:
		won += 1
		call_out("yours")
		fact("casino_poker")
		Casino.win(self, "poker", gain)
	if ivy != null:
		ivy.think(game)
	hand_over.emit()
	get_tree().call_group(GROUP, &"count_again")
	await pause(2.2 if show else 1.0)
	if run != _run:
		return
	if show:
		await _tell()
		if run != _run:
			return
	for i: int in range(1, stacks.size()):
		if rules == "holdem" and stacks[i] == 0 and before[i] > 0:
			_note(i, "gone")
			Captions.say(self, "%s is out of chips." % _name(i), 3.5)
			call_out("chair_out")
			_push_back(i, true)
			await pause(2.0)
			if run != _run:
				return
	if gone() == names.size() and rules == "holdem":
		Casino.book(self, "poker")["bracelet"] = true
		get_tree().call_group(GROUP, &"count_again")
		call_out("bracelet", true)
		var house := Casino.of(self)
		if house != null:
			house.tell(&"bracelet")
		await pause(3.5)


## Says what a chair's habit meant, once its cards are on the table.
func _tell() -> void:
	for seat: int in game.shown:
		if seat == 0 or not _told.has(seat):
			continue
		var chair := names[seat - 1]
		var right: bool = _told[seat] == chair.gives
		var pair: Array = noted.get_or_add(chair.name, [0, 0])
		pair[0] += 1
		pair[1] += 1 if right else 0
		_write_notes()
		Captions.say(self, "%s. %s" % [CasinoPokerChairs.LINES[chair.habit],
				"%s was %s." % [_name(seat), CasinoPokerChairs.MOODS[chair.gives]] if right else "It meant nothing this time."], 4.0)
		await pause(1.6)
		return


func _verdict(takers: Array[int], show: bool, gain: int) -> String:
	var hand := " with %s" % CasinoPokerHand.title(game.worth(takers[0])) if show else ""
	var change := "" if gain == 0 else "  %+d" % gain
	if takers.size() == 1 and takers[0] == 0:
		return "You take the pot%s.%s" % [hand if show else ". Everybody folded", change]
	if takers.size() == 1:
		return "%s takes the pot%s.%s" % [_name(takers[0]), hand, change]
	var who := takers.map(func(seat: int) -> String: return _name(seat))
	return "%s and %s share it.%s" % [", ".join(who.slice(0, -1)), who[-1], change]


# --- The player

func _sit() -> void:
	Casino.stake(self)
	if is_waiting() and not _playing:
		_show_stacks()
		_hint_next()
	else:
		_play()


func _hint_next() -> void:
	var line := "Blinds %d and %d" % [BLINDS[gone()].x, BLINDS[gone()].y] if rules == "holdem" and gone() < names.size() else "A new game" if rules == "holdem" else "Ante 1, bets 2 and 4"
	_station.say_hint("%s      You own %d chips      [Space]  Deal" % [line, Casino.chips(self)])


func _on_pressed(event: InputEvent) -> void:
	if is_waiting():
		if event.is_action_pressed(&"fire") and not _playing:
			deal()
		return
	if game.turn != 0 or not game.events.is_empty() or (choices.is_empty() and game.phase != CasinoPokerGame.Phase.DRAW):
		return
	var picked := Captions.picked(event)
	if game.phase == CasinoPokerGame.Phase.DRAW:
		if picked >= 0 and picked < 5:
			mark(picked)
		elif event.is_action_pressed(&"fire"):
			exchange()
		return
	if picked >= 0 and picked < choices.size():
		answer(picked)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"forward"):
		_change_size(1)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"back"):
		_change_size(-1)


## Takes one of `choices`.
func answer(which: int) -> void:
	var choice := choices[which]
	if game.act(choice.what, choice.to):
		answered.emit()


## Marks a card to throw away in the draw, or takes the mark off.
func mark(place: int) -> void:
	if throwing.has(place):
		throwing.erase(place)
	elif throwing.size() < CasinoPokerGame.MOST_THROWN:
		throwing.append(place)
	else:
		Captions.say(self, "You may throw away three cards at most.", 2.0)
	var card: HotelPlayingCard = _held[0][place]
	card.slide(_card_at(0, place) + (Vector3(0, 0.004, -0.07) if throwing.has(place) else Vector3.ZERO), true)
	_offer_cards()


func exchange() -> void:
	if game.exchange(throwing):
		throwing.clear()
		answered.emit()


func _ask() -> void:
	if game.phase == CasinoPokerGame.Phase.DRAW:
		throwing.clear()
		_offer_cards()
		return
	_size = 0
	_offer_moves()


func _offer_cards() -> void:
	var lines: Array[String] = []
	for i: int in 5:
		lines.append(HotelPlayingCard.title(game.cards[0][i]).capitalize().replace(" Of ", " of ") + ("   (throw away)" if throwing.has(i) else ""))
	Captions.offer(self, lines)
	_station.say_hint("You have %s.      [1] to [5]  Throw away, three at most      [Space]  %s" % [CasinoPokerHand.title(game.worth(0)), "Draw %d" % throwing.size() if not throwing.is_empty() else "Keep them all"])


func _offer_moves() -> void:
	var may := game.legal()
	var due: int = may.call
	choices.clear()
	if due > 0:
		choices.append({"label": "Fold", "what": &"fold", "to": 0})
		choices.append({"label": "Call %d%s" % [due, ", all in" if due == game.stacks[0] else ""], "what": &"call", "to": 0})
	else:
		choices.append({"label": "Check", "what": &"call", "to": 0})
	var sizes := _sizes(may)
	if not sizes.is_empty():
		_size = clampi(_size, 0, sizes.size() - 1)
		var to := sizes[_size]
		choices.append({"label": "%s %d%s" % ["Bet" if game.current == 0 else "Raise to", to, ", all in" if to == game.bets[0] + game.stacks[0] else ""], "what": &"raise", "to": to})
	Captions.offer(self, choices.map(func(each: Dictionary) -> String: return each.label))
	var mine := CasinoPokerHand.title(game.worth(0))
	_station.say_hint("You have %s.      Pot %d, yours %d%s" % [mine, game.pot(), game.stacks[0], "      [A] [D]  Change the bet" if sizes.size() > 1 else ""])


func _change_size(by: int) -> void:
	var sizes := _sizes(game.legal())
	if sizes.size() < 2:
		return
	_size = clampi(_size + by, 0, sizes.size() - 1)
	clatter(_edges[0], -18.0)
	_offer_moves()


## The bets worth offering: the least, parts of the pot, and everything.
func _sizes(may: Dictionary) -> Array[int]:
	var sizes: Array[int] = []
	if not may.can_raise:
		return sizes
	var pot := game.pot() + int(may.call)
	for to: int in [int(may.low), game.current + game.big * 2, game.current + pot / 2, game.current + pot * 3 / 4, game.current + pot, game.current + pot * 2, int(may.high)]:
		var fair := clampi(to, may.low, may.high)
		if not sizes.has(fair):
			sizes.append(fair)
	sizes.sort()
	return sizes


# --- What is seen

func _place(edges: Array[Vector2], middle: float) -> void:
	for edge: Vector2 in edges:
		var at := Vector3(edge.x, TOP, edge.y)
		var toward := Vector3(clampf(edge.x, -middle, middle), TOP, 0) - at
		_edges.append(at)
		_ways.append(toward.normalized())


## The machine that deals: a cream box with a slot, and Lena's grille on its lid.
func _deal_box() -> void:
	var made := pivot(_box)
	made.rotation.y = atan2(-_box.x, -_box.z)
	rounded(Vector3(0.2, 0.09, 0.15), 0.02, Vector3(0, 0.045, 0), "#ecdcb6 r0.35", made)
	box(Vector3(0.1, 0.008, 0.01), Vector3(0, 0.035, 0.073), "#17130f r0.6", made)
	rounded(Vector3(0.204, 0.012, 0.154), 0.005, Vector3(0, 0.012, 0), "pent_brass", made)
	for i: int in 5:
		box(Vector3(0.1, 0.003, 0.007), Vector3(0, 0.091, -0.03 + i * 0.015), "pent_brass", made)
	ball(0.008, Vector3(0.075, 0.093, 0.045), "#ff5a3c g2", made)


func _plate(seat: int) -> Label3D:
	var made := pivot(_edges[seat] + _ways[seat] * 0.035 + Vector3.UP * 0.012)
	made.rotation = Vector3(-0.35, atan2(-made.position.x, 1.5 - made.position.z) * 0.8, 0)
	rounded(Vector3(0.3, 0.1, 0.008), 0.003, Vector3(0, 0.05, 0), "pent_brass", made)
	box(Vector3(0.288, 0.088, 0.002), Vector3(0, 0.05, 0.004), "#ecdcb6 r0.5", made)
	words(names[seat - 1].name, 0.032, Vector3(0, 0.071, 0.0056), PLATE, "deco", made)
	var line := words("", 0.033, Vector3(0, 0.03, 0.0056), Color("7c1e26"), "bold", made)
	return line


## A pad beside the player, where what the chairs give away is written down.
func _notepad() -> void:
	var made := pivot(Vector3(-0.47, TOP + 0.003, 0.55 if rules == "holdem" else 0.52))
	made.rotation.y = 0.12
	box(Vector3(0.17, 0.006, 0.2), Vector3.ZERO, "#f1e9a8 r0.9", made)
	cylinder(0.003, 0.14, Vector3(0.1, 0.002, 0), "#a03028 r0.5", made).rotation.x = PI / 2.0
	_pad = words("", 0.019, Vector3(-0.076, 0.0036, -0.092), Color("26304a"), "hand", made)
	_pad.rotation.x = -PI / 2.0
	_pad.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pad.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_write_notes()


func _write_notes() -> void:
	var lines: Array[String] = []
	for chair: Dictionary in names:
		if noted.has(chair.name):
			lines.append("%s: %s\n   %s, %d of %d" % [String(chair.name).capitalize(), chair.habit, {"bluff": "bluffing", "strong": "strong", "hoping": "one short"}[chair.gives], noted[chair.name][1], noted[chair.name][0]])
	_pad.text = "Habits seen:" if lines.is_empty() else "\n".join(lines)
	_pad.pixel_size = (0.019 if lines.size() < 4 else 0.0158) / 64.0


func _settle_in() -> void:
	for i: int in range(1, stacks.size()):
		var chair := get_parent().get_node_or_null(chairs + str(i)) as Node3D
		if chair == null:
			return
		_chairs.append(chair)
		_stood.append(chair.transform)
	_seat_chairs()
	var house := Casino.of(self)
	if house != null:
		house.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"comet":
				for i: int in charms.size():
					charms[i].fidget(_chairs[i]))


func _seat_chairs() -> void:
	for i: int in _chairs.size():
		_push_back(i + 1, stacks[i + 1] == 0, false)


func _push_back(seat: int, away: bool, slowly := true) -> void:
	if _chairs.size() < seat:
		return
	var goal := _stood[seat - 1]
	if away:
		goal = Transform3D(goal.basis.rotated(Vector3.UP, 0.5), goal.origin - goal.basis.z.normalized() * 0.2)
	if slowly:
		sound("creak", _edges[seat], -8.0, 0.85)
		create_tween().tween_property(_chairs[seat - 1], "transform", goal, 1.1).set_trans(Tween.TRANS_SINE)
	else:
		_chairs[seat - 1].transform = goal


func _clean_up() -> void:
	_shown_stacks = stacks.duplicate()
	_shown_bets.fill(0)
	_shown_pot = 0
	_show_stacks()
	for i: int in range(1, stacks.size()):
		_note(i, "gone" if stacks[i] == 0 else "")
	_seat_chairs()


func _clear_cards() -> void:
	for hand: Array in _held:
		if not hand.is_empty():
			muck(hand, _box + Vector3.UP * 0.02)
	for i: int in _held.size():
		_held[i] = []
	if not _board.is_empty():
		muck(_board, _box + Vector3.UP * 0.02)
	_board = []


func _card_at(seat: int, place: int, open := false) -> Vector3:
	var many := 5 if rules == "draw" else 2
	var middle := place - (many - 1) / 2.0
	if seat == 0:
		return Vector3(middle * 0.105, TOP + 0.002 + place * 0.0004, _edges[0].z - 0.27)
	var at := _edges[seat] + _ways[seat] * 0.21
	at.y = TOP + 0.002 + place * 0.0011
	if open:
		return at + Vector3(middle * (0.05 if many == 5 else 0.08), 0, 0)
	return at + _ways[seat].cross(Vector3.UP) * middle * (0.022 if many == 5 else 0.05)


func _lay(seat: int, open: bool) -> void:
	var hand: Array = _held[seat]
	var turn := atan2(-_ways[seat].x, -_ways[seat].z) if seat > 0 and not open else 0.0
	for i: int in hand.size():
		var card: HotelPlayingCard = hand[i]
		var at := _card_at(seat, i, open)
		if card.position.distance_to(at) > 0.002 or card.face_up != (seat == 0 or open):
			card.slide(at, seat == 0 or open, 0.0, turn, i < hand.size() - 1)


func _bet(seat: int, to: int) -> void:
	_shown_stacks[seat] -= to - _shown_bets[seat]
	_shown_bets[seat] = to
	clatter(_edges[seat])
	_show_stacks()


func _gather() -> void:
	var sum: int = _shown_bets.reduce(func(a: int, b: int) -> int: return a + b, 0)
	if sum > 0:
		clatter(_pot.position, -14.0)
	_shown_pot += sum
	_shown_bets.fill(0)
	_show_stacks()


func _show_stacks() -> void:
	for i: int in _piles.size():
		if _piles[i].amount != _shown_stacks[i]:
			_piles[i].show_amount(_shown_stacks[i])
		if _wagers[i].amount != _shown_bets[i]:
			_wagers[i].show_amount(_shown_bets[i])
	if _pot.amount != _shown_pot:
		_pot.show_amount(_shown_pot)
	for i: int in range(1, _plates.size()):
		if _plates[i].text.is_empty():
			_plates[i].text = _line(i, "")


func _note(seat: int, what: String) -> void:
	if seat > 0:
		_plates[seat].text = _line(seat, what)


func _line(seat: int, what: String) -> String:
	if what == "gone":
		return "gone"
	return str(_shown_stacks[seat]) + ("" if what.is_empty() else "  " + what)


func _short(worth: int) -> String:
	return CasinoPokerHand.KINDS[CasinoPokerHand.kind(worth)]


func _say(seat: int, what: String, call: String) -> void:
	if seat > 0:
		Captions.say(self, "%s %s." % [_name(seat), what], 1.8)
	call_out(call)


func _name(seat: int) -> String:
	return "You" if seat == 0 else String(names[seat - 1].name).capitalize()


## Hands go quickly once the player is out of them.
func _pace() -> float:
	return 1.0 if game == null or game.live[0] else 0.4


func _wait(seconds: float) -> void:
	await pause(seconds * _pace())
