class_name RestBarDominoGame
extends RefCounted
## The rules of block-and-draw dominoes for two: the player, and nobody. Tiles are
## [low, high]. Tiles on the table are turned so that the first number points inward.

const HAND := 7
const YOU := 0
const NOBODY := 1

var hands: Array[Array] = [[], []]
var stock: Array = []
var first: Array = [] ## The tile in the middle, or empty.
var arms: Array[Array] = [[], []] ## What was added to its left and to its right.
var turn := YOU
var over := false
var winner := -1


func deal() -> void:
	stock = []
	for high: int in 7:
		for low: int in high + 1:
			stock.append([low, high])
	stock.shuffle()
	hands = [[], []]
	for i: int in HAND:
		hands[YOU].append(stock.pop_back())
		hands[NOBODY].append(stock.pop_back())
	first = []
	arms = [[], []]
	over = false
	winner = -1
	# Whoever holds the highest double begins with it, or the player does.
	turn = YOU
	for high: int in range(6, -1, -1):
		for who: int in 2:
			if hands[who].has([high, high]):
				turn = who
				return


## The number that lies open at an end: 0 is the left, 1 the right.
func open_end(side: int) -> int:
	if first.is_empty():
		return -1
	if arms[side].is_empty():
		return first[side]
	return arms[side][-1][1]


func fits(tile: Array, side: int) -> bool:
	return first.is_empty() or tile.has(open_end(side))


func can_play(who: int) -> bool:
	return hands[who].any(func(tile: Array) -> bool: return fits(tile, 0) or fits(tile, 1))


func play(who: int, tile: Array, side: int) -> bool:
	if over or turn != who or not hands[who].has(tile) or not fits(tile, side):
		return false
	var end := open_end(side)
	hands[who].erase(tile)
	if first.is_empty():
		first = tile
	else:
		arms[side].append(tile if tile[0] == end else [tile[1], tile[0]])
	_pass_on(who)
	return true


## Takes one from the table. Returns it, or an empty array.
func draw(who: int) -> Array:
	if over or turn != who or stock.is_empty() or can_play(who):
		return []
	var tile: Array = stock.pop_back()
	hands[who].append(tile)
	if not can_play(who) and stock.is_empty():
		_pass_on(who)
	return tile


func _pass_on(who: int) -> void:
	if hands[who].is_empty():
		over = true
		winner = who
		return
	turn = 1 - who
	if can_play(turn) or not stock.is_empty():
		return
	turn = who # The other can only pass.
	if not can_play(who):
		over = true
		var mine := weight(YOU)
		var his := weight(NOBODY)
		winner = YOU if mine <= his else NOBODY


func weight(who: int) -> int:
	return hands[who].reduce(func(sum: int, tile: Array) -> int: return sum + int(tile[0]) + int(tile[1]), 0)


## Nobody's move: takes what is needed and plays the heaviest that fits.
func nobody_moves() -> void:
	while not over and turn == NOBODY:
		if not can_play(NOBODY):
			if draw(NOBODY).is_empty():
				return
			continue
		var best: Array = []
		for tile: Array in hands[NOBODY]:
			if (fits(tile, 0) or fits(tile, 1)) and (best.is_empty() or tile[0] + tile[1] > best[0] + best[1]):
				best = tile
		play(NOBODY, best, 0 if fits(best, 0) else 1)


func state() -> Dictionary:
	return {"hands": hands, "stock": stock, "first": first, "arms": arms, "turn": turn, "over": over, "winner": winner}


func set_state(from: Dictionary) -> void:
	hands = [_tiles(from.hands[0]), _tiles(from.hands[1])]
	stock = _tiles(from.stock)
	first = _tiles([from.first])[0] if not (from.first as Array).is_empty() else []
	arms = [_tiles(from.arms[0]), _tiles(from.arms[1])]
	turn = int(from.turn)
	over = bool(from.over)
	winner = int(from.winner)


## Saved numbers come back as floats.
func _tiles(from: Array) -> Array:
	return from.map(func(tile: Array) -> Array: return [int(tile[0]), int(tile[1])])
