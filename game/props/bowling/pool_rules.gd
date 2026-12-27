class_name PoolRules
extends RefCounted
## Who may shoot at what, and what a shot led to. Player 0 is the guest and
## player 1 is the house.

const EIGHT := "eight"
const NINE := "nine"
const PRACTICE := "practice"
const GROUPS: Array[String] = ["solids", "stripes"]

var game := EIGHT
var turn := 0
## Which group each player has in eight-ball, or -1 while the table is open.
var groups: Array[int] = [-1, -1]
var is_break := true
var winner := -1


## What a shot did. `again` means the same player goes on.
class Outcome extends RefCounted:
	var foul := false
	var again := false
	var respot := -1
	var text := ""


static func group_of(id: int) -> int:
	return -1 if id == 0 or id == 8 else 0 if id < 8 else 1


## The balls the player may hit first.
func targets(left: Array[int]) -> Array[int]:
	var found: Array[int] = []
	if game == PRACTICE:
		return left.duplicate()
	if game == NINE:
		if not left.is_empty():
			found.append(left.min())
		return found
	for id: int in left:
		if id != 8 and (groups[turn] < 0 or group_of(id) == groups[turn]):
			found.append(id)
	if found.is_empty() and 8 in left:
		found.append(8)
	return found


## What the player whose turn it is may hit first, in words.
func duty(left: Array[int]) -> String:
	if game == PRACTICE:
		return "Shoot at any ball."
	if game == NINE:
		return "Hit the %d first." % left.min() if not left.is_empty() else ""
	if targets(left) == [8]:
		return "Shoot the eight."
	return "Shoot at solids or stripes." if groups[turn] < 0 else "Shoot at %s." % GROUPS[groups[turn]]


## Judges a finished shot and moves the turn on. `before` is what was on the
## table when it began, `first` is the first ball touched, or -1.
func judge(before: Array[int], first: int, potted: Array[int], scratched: bool) -> Outcome:
	var result := Outcome.new()
	var allowed := targets(before)
	var broke := is_break
	is_break = false
	if game == PRACTICE:
		result.foul = scratched
		result.again = true
		if scratched:
			result.text = "Scratch. Ball in hand."
		elif potted.size() == before.size():
			result.text = "The table is clear."
		return result
	result.foul = scratched or not first in allowed
	if game == NINE:
		_judge_nine(result, potted, broke)
	else:
		_judge_eight(result, before, first, potted, broke)
	if winner >= 0:
		return result
	if result.foul:
		result.again = false
		result.text = _foul_words(first, scratched) + (" Ball in hand." if turn == 1 else " The house has ball in hand.")
	if not result.again:
		turn = 1 - turn
	return result


func capture() -> Dictionary:
	return {"game": game, "turn": turn, "groups": groups.duplicate(), "is_break": is_break, "winner": winner}


func restore(state: Dictionary) -> void:
	game = state.game
	turn = int(state.turn)
	groups = [int(state.groups[0]), int(state.groups[1])]
	is_break = state.is_break
	winner = int(state.winner)


func _judge_nine(result: Outcome, potted: Array[int], broke: bool) -> void:
	if 9 in potted:
		if result.foul:
			result.respot = 9
		else:
			winner = turn
			result.text = "The nine went in on the break." if broke else "The nine is down."
			return
	result.again = not result.foul and not potted.is_empty()


func _judge_eight(result: Outcome, before: Array[int], first: int, potted: Array[int], broke: bool) -> void:
	if 8 in potted:
		if broke:
			result.respot = 8
		else:
			var earned := not result.foul and first == 8
			winner = turn if earned else 1 - turn
			result.text = "The eight is down." if earned \
					else "The eight went down with the cue ball." if first == 8 else "The eight went down too early."
			return
	var good := potted.filter(func(id: int) -> bool: return id != 8)
	if result.foul or good.is_empty():
		return
	if broke:
		result.again = true
		return
	if groups[turn] < 0:
		# Only the balls that were in play decide it, and the first one counts.
		groups[turn] = group_of(good[0])
		groups[1 - turn] = 1 - groups[turn]
		result.text = "You are %s." % GROUPS[groups[0]]
	result.again = good.any(func(id: int) -> bool: return group_of(id) == groups[turn])
	if result.again and turn == 0 and targets(_without(before, potted)) == ([8] as Array[int]):
		result.text = "Only the eight left."


func _foul_words(first: int, scratched: bool) -> String:
	if scratched:
		return "Scratch."
	if first < 0:
		return "Nothing hit."
	return "Wrong ball first."


static func _without(ids: Array[int], gone: Array[int]) -> Array[int]:
	var kept: Array[int] = []
	for id: int in ids:
		if not id in gone:
			kept.append(id)
	return kept
