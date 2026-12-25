class_name CasinoPokerHand
## What poker hands are worth. Cards are codes as in HotelPlayingCard.

const KINDS: Array[String] = ["high card", "a pair", "two pair", "three of a kind", "a straight", "a flush", "a full house", "four of a kind", "a straight flush"]
const ONE: Array[String] = ["", "", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king", "ace"]
const MANY: Array[String] = ["", "", "twos", "threes", "fours", "fives", "sixes", "sevens", "eights", "nines", "tens", "jacks", "queens", "kings", "aces"]


## The best five cards of up to seven, as one number. The higher number wins and equal
## numbers tie. The kind is in the bits above 20, and five ranks of four bits follow.
static func score(cards: Array[int]) -> int:
	var count := PackedByteArray()
	count.resize(15)
	var masks: Array[int] = [0, 0, 0, 0]
	var many: Array[int] = [0, 0, 0, 0]
	var all := 0
	for code: int in cards:
		var rank := code % 13 + 1
		if rank == 1:
			rank = 14
		var suit := code / 13
		count[rank] += 1
		masks[suit] |= 1 << rank
		many[suit] += 1
		all |= 1 << rank
	var flush := 0
	for suit: int in 4:
		if many[suit] >= 5:
			flush = masks[suit]
	if flush != 0:
		var top := _straight(flush)
		if top > 0:
			return 8 << 20 | top << 16
	var four := 0
	var three := 0
	var pair := 0
	var second := 0
	for rank: int in range(14, 1, -1):
		match count[rank]:
			4:
				four = maxi(four, rank)
			3:
				if three == 0:
					three = rank
				elif pair == 0:
					pair = rank # Two sets of three make a full house.
				elif second == 0:
					second = rank
			2:
				if pair == 0:
					pair = rank
				elif second == 0:
					second = rank
	if four > 0:
		return 7 << 20 | four << 16 | _rest(all & ~(1 << four), 1) << 12
	if three > 0 and pair > 0:
		return 6 << 20 | three << 16 | pair << 12
	if flush != 0:
		return 5 << 20 | _rest(flush, 5)
	var run := _straight(all)
	if run > 0:
		return 4 << 20 | run << 16
	if three > 0:
		return 3 << 20 | three << 16 | _rest(all & ~(1 << three), 2) << 8
	if second > 0:
		return 2 << 20 | pair << 16 | second << 12 | _rest(all & ~(1 << pair) & ~(1 << second), 1) << 8
	if pair > 0:
		return 1 << 20 | pair << 16 | _rest(all & ~(1 << pair), 3) << 4
	return _rest(all, 5)


static func kind(worth: int) -> int:
	return worth >> 20


## Such as "two pair, kings and fours".
static func title(worth: int) -> String:
	var first := worth >> 16 & 15
	var next := worth >> 12 & 15
	match worth >> 20:
		0:
			return ONE[first] + " high"
		1:
			return "a pair of " + MANY[first]
		2:
			return "two pair, %s and %s" % [MANY[first], MANY[next]]
		3:
			return "three " + MANY[first]
		4:
			return "a straight to the " + ONE[first]
		5:
			return "a flush, %s high" % ONE[first]
		6:
			return "a full house, %s over %s" % [MANY[first], MANY[next]]
		7:
			return "four " + MANY[first]
	return "a royal flush" if first == 14 else "a straight flush to the " + ONE[first]


## The top rank of a run of five, or 0. The ace also counts below the two.
static func _straight(mask: int) -> int:
	if mask & 1 << 14:
		mask |= 2
	for top: int in range(14, 4, -1):
		if mask >> (top - 4) & 31 == 31:
			return top
	return 0


## The highest `many` ranks in a mask, four bits each. Missing ones are 0.
static func _rest(mask: int, many: int) -> int:
	var packed := 0
	var left := many
	for rank: int in range(14, 1, -1):
		if left == 0:
			break
		if mask & 1 << rank:
			packed = packed << 4 | rank
			left -= 1
	return packed << 4 * left
