class_name BowlingScore
## The rules of ten-pin scoring, worked out from the pins each ball knocked down.

const STRIKE := "X"
const SPARE := "/"
const MISS := "-"


## Splits a game's balls into ten frames. The tenth may have three.
static func frames(rolls: Array[int]) -> Array[Array]:
	var result: Array[Array] = []
	var i := 0
	while i < rolls.size() and result.size() < 9:
		var many := 1 if rolls[i] == 10 else 2
		result.append(rolls.slice(i, i + many))
		i += many
	if i < rolls.size():
		result.append(rolls.slice(i, i + 3))
	return result


## The running total written in each frame. Frames that still wait for a later
## ball are left out, as on paper.
static func totals(rolls: Array[int]) -> Array[int]:
	var result: Array[int] = []
	var sum := 0
	var i := 0
	for frame: int in 10:
		if i >= rolls.size():
			break
		var need := 3 if rolls[i] == 10 or (i + 1 < rolls.size() and rolls[i] + rolls[i + 1] == 10) else 2
		if i + need > rolls.size():
			break
		for ball: int in need:
			sum += rolls[i + ball]
		result.append(sum)
		i += 1 if rolls[i] == 10 else 2
	return result


## The total so far, counting only the balls thrown.
static func total(rolls: Array[int]) -> int:
	var known := totals(rolls)
	return known.back() if not known.is_empty() else 0


static func is_over(rolls: Array[int]) -> bool:
	var played := frames(rolls)
	return played.size() == 10 and _tenth_done(played[9])


## Which frame the next ball belongs to, from 0. 10 when the game is over.
static func frame_now(rolls: Array[int]) -> int:
	var played := frames(rolls)
	if played.is_empty():
		return 0
	var last := played.size() - 1
	if last == 9:
		return 10 if _tenth_done(played[9]) else 9
	return last + 1 if _done(played[last]) else last


## How many balls of the current frame have been thrown.
static func balls_thrown(rolls: Array[int]) -> int:
	var frame := frame_now(rolls)
	var played := frames(rolls)
	return played[frame].size() if frame < played.size() else 0


## True if the next ball meets a full rack.
static func full_rack(rolls: Array[int]) -> bool:
	if balls_thrown(rolls) == 0:
		return true
	var last: Array = frames(rolls).back()
	if last.size() == 1:
		return last[0] == 10
	return last[1] == 10 and last[0] == 10 or last[0] + last[1] == 10 and last[0] != 10


## The marks for one frame, one for each ball, such as ["9", "/"].
static func marks(frame: Array) -> Array[String]:
	var result: Array[String] = []
	var left := 10
	var fresh := true
	for pins: int in frame:
		if pins == left:
			result.append(STRIKE if fresh else SPARE)
			left = 10
			fresh = true
		else:
			result.append(MISS if pins == 0 else str(pins))
			left -= pins
			fresh = false
	return result


## The best the game can still reach.
static func best_possible(rolls: Array[int]) -> int:
	var ahead := rolls.duplicate()
	while not is_over(ahead):
		ahead.append(10 if full_rack(ahead) else 10 - (ahead.back() as int))
	return total(ahead)


static func _done(frame: Array) -> bool:
	return frame.size() == 2 or frame[0] == 10


static func _tenth_done(frame: Array) -> bool:
	return frame.size() == 3 or (frame.size() == 2 and frame[0] + frame[1] < 10)


## Saves hold numbers as decimals.
static func whole(numbers: Array) -> Array[int]:
	var result: Array[int] = []
	for number: Variant in numbers:
		result.append(int(number))
	return result
