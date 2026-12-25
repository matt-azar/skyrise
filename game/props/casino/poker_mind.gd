class_name CasinoPokerMind
## How the chairs play. A chair only knows its own cards and what is on the table.
##
## A style has "tight" (how good a hand it wants, about -0.2 to 0.5), "push" (how readily
## it raises, 0 to 1), "bluff" (how often it bets on nothing) and "nerve" (how little a big
## bet worries it, 0 to 1).

const DEPTH := 45


## The chair's move: "what" and "to" as CasinoPokerGame.act wants them, and a "mood", which
## is "bluff", "strong", "hoping" or nothing. The mood is what gives a chair away.
static func choose(game: CasinoPokerGame, style: Dictionary, dice: RandomNumberGenerator, depth := DEPTH) -> Dictionary:
	var seat := game.turn
	var may := game.legal()
	var due: int = may.call
	var pot := game.pot()
	var others := game.live_count() - 1
	var early := not game.draw and game.board.is_empty()
	var win := _draw_chance(game, seat, others) if game.draw else chance(game, seat, others, dice, depth)
	var fair := 1.0 / (others + 1)
	var pressure := float(due) / maxf(pot, 1.0)
	# Somebody who bets has something, usually.
	var seen := win * (1.0 - 0.3 * minf(pressure, 1.0) * (1.0 - float(style.nerve)))
	var worth := (seen - fair) / (fair * (1.0 - fair)) # 0 is an average hand.
	var push: float = style.push
	var hoping := not early and _is_hoping(game, seat)
	var strong := worth > 1.1
	var mood := "strong" if strong else "hoping" if hoping else ""
	var late := _behind(game, seat) == 0
	if may.can_raise and worth > 0.8 - 0.35 * push and game.raises < 2 + int(maxf(worth, 0.0) * 2.0) and dice.randf() < 0.45 + 0.55 * push + (0.2 if due == 0 else 0.0):
		return {"what": &"raise", "to": _size(game, may, pot, 0.45 + 0.35 * push + dice.randf() * 0.3, strong, dice), "mood": mood}
	if may.can_raise and worth < 0.35 and game.raises < 2 and dice.randf() < float(style.bluff) * (1.6 if late else 0.7) / sqrt(others) * (1.0 if due <= game.big else 0.35):
		return {"what": &"raise", "to": _size(game, may, pot, 0.5 + dice.randf() * 0.35, false, dice), "mood": "hoping" if hoping else "bluff"}
	if due == 0:
		return {"what": &"call", "to": 0, "mood": mood}
	var stays: bool
	if early:
		stays = worth > float(style.tight) + 0.16 * minf(float(due) / game.big - 1.0, 7.0) * (1.15 - float(style.nerve))
	else:
		stays = seen > float(due) / (pot + due) + float(style.tight) * 0.12 - (0.05 if hoping and game.board.size() < 5 and not game.draw else 0.0)
	if due * 2 > game.stacks[seat] and worth < 0.75 - 0.4 * float(style.nerve):
		stays = false
	return {"what": &"call" if stays else &"fold", "to": 0, "mood": mood if stays else ""}


## Which cards to throw away in the draw.
static func throw(hand: Array, style: Dictionary, dice: RandomNumberGenerator) -> Array[int]:
	var codes: Array[int] = []
	codes.assign(hand)
	var worth := CasinoPokerHand.score(codes)
	if CasinoPokerHand.kind(worth) >= 4:
		return []
	if dice.randf() < float(style.bluff) * 0.25: # Standing on nothing, to look strong.
		return []
	var of_rank: Dictionary[int, int] = {}
	for code: int in codes:
		of_rank[_rank(code)] = int(of_rank.get(_rank(code), 0)) + 1
	var keep: Array[int] = []
	for i: int in 5:
		if of_rank[_rank(codes[i])] > 1:
			keep.append(i)
	if keep.is_empty():
		keep = _four_together(codes)
	if keep.is_empty(): # The two best cards.
		var order: Array[int] = [0, 1, 2, 3, 4]
		order.sort_custom(func(a: int, b: int) -> bool: return _rank(codes[a]) > _rank(codes[b]))
		keep = [order[0], order[1]]
	var thrown: Array[int] = []
	for i: int in 5:
		if not keep.has(i):
			thrown.append(i)
	return thrown


## How often this seat's cards win against `others` unknown hands, by trying it out.
static func chance(game: CasinoPokerGame, seat: int, others: int, dice: RandomNumberGenerator, depth := DEPTH) -> float:
	var mine: Array[int] = []
	mine.assign((game.cards[seat] as Array) + game.board)
	var unseen: Array[int] = []
	for code: int in 52:
		if not mine.has(code):
			unseen.append(code)
	var to_come := 5 - game.board.size()
	var need := to_come + 2 * others
	var total := 0.0
	for i: int in depth:
		for j: int in need:
			var other := dice.randi_range(j, unseen.size() - 1)
			var swapped := unseen[j]
			unseen[j] = unseen[other]
			unseen[other] = swapped
		var runout := unseen.slice(0, to_come)
		var best := CasinoPokerHand.score(mine + runout)
		var table := game.board + runout
		var share := 1.0
		for other: int in others:
			var theirs := CasinoPokerHand.score(table + unseen.slice(to_come + other * 2, to_come + other * 2 + 2))
			if theirs > best:
				share = 0.0
				break
			if theirs == best:
				share *= 0.5
		total += share
	return total / depth


static func _size(game: CasinoPokerGame, may: Dictionary, pot: int, part: float, strong: bool, dice: RandomNumberGenerator) -> int:
	if game.draw:
		return may.low
	var to := game.current + roundi((pot + int(may.call)) * part)
	if game.board.is_empty():
		to = roundi(game.current * (2.4 + dice.randf() * 0.9))
	to = clampi(to, may.low, may.high)
	# Most of a stack is as good as all of it, but only with a hand to show for it.
	if to > int(may.high) * 0.65:
		to = may.high if strong or dice.randf() < 0.3 else maxi(may.low, roundi(int(may.high) * 0.5))
	return to


## A guess at winning with five cards, from how often each kind turns up after a draw.
static func _draw_chance(game: CasinoPokerGame, seat: int, others: int) -> float:
	var worth := game.worth(seat)
	var top := (worth >> 16 & 15) / 14.0
	var beats: float
	match CasinoPokerHand.kind(worth):
		0:
			beats = 0.12 + 0.14 * top
		1:
			beats = 0.32 + 0.3 * top
		2:
			beats = 0.7 + 0.12 * top
		3:
			beats = 0.88
		_:
			beats = 0.96
	if game.street == 0:
		beats = minf(beats + (0.12 if _is_hoping(game, seat) else 0.08), 0.97)
	return pow(beats, pow(others, 0.85))


## One card short of a straight or a flush, with cards still to come.
static func _is_hoping(game: CasinoPokerGame, seat: int) -> bool:
	if (game.street > 0) if game.draw else (game.board.size() >= 5):
		return false
	if CasinoPokerHand.kind(game.worth(seat)) >= 2:
		return false
	var codes: Array[int] = []
	codes.assign((game.cards[seat] as Array) + game.board)
	return not _four_together(codes).is_empty()


## The places of four cards of one suit, or four in a row that are open at both ends.
static func _four_together(codes: Array[int]) -> Array[int]:
	for suit: int in 4:
		var same: Array[int] = []
		for i: int in codes.size():
			if codes[i] / 13 == suit:
				same.append(i)
		if same.size() == 4:
			return same
	for low: int in range(10, 1, -1):
		var row: Array[int] = []
		for rank: int in range(low, low + 4):
			for i: int in codes.size():
				if _rank(codes[i]) == rank:
					row.append(i)
					break
		if row.size() == 4 and low + 3 < 14:
			return row
	return []


## How many seats still act after this one in the round.
static func _behind(game: CasinoPokerGame, seat: int) -> int:
	var many := 0
	var next := seat
	while next != game.button:
		next = posmod(next + 1, game.seats())
		many += 1 if game.live[next] and next != seat else 0
	return many


static func _rank(code: int) -> int:
	var rank := code % 13 + 1
	return 14 if rank == 1 else rank
