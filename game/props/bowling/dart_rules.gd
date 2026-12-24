class_name DartRules
extends RefCounted
## What a dart is worth and how the games go.

const ORDER: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## The outside edge of each ring, in meters from the middle.
const BULL := 0.00635
const OUTER_BULL := 0.0159
const TREBLE := Vector2(0.099, 0.107)
const DOUBLE := Vector2(0.162, 0.170)

const DOWN := "301"
const DOWN_DOUBLE := "301 double"
const CLOCK := "clock"
const FREE := "free"

var game := DOWN
var left := 301
var target := 1 # For around the clock. 21 is the bull.
var darts := 0
var done := false

var _turn_began := 301


## Where a dart landed.
class Bed extends RefCounted:
	var number := 0 # 25 for the bull, 0 for a miss.
	var times := 1

	func points() -> int:
		return number * times

	func words() -> String:
		if number == 0:
			return "Miss"
		if number == 25:
			return "Bull" if times == 2 else "25"
		return ["", "Double ", "Treble "][times - 1] + str(number)


func _init(kind := DOWN) -> void:
	game = kind


## `at` is seen from the front: x to the right and y up from the middle.
static func bed_at(at: Vector2) -> Bed:
	var bed := Bed.new()
	var out := at.length()
	if out <= OUTER_BULL:
		bed.number = 25
		bed.times = 2 if out <= BULL else 1
	elif out <= DOUBLE.y:
		bed.number = ORDER[posmod(roundi(atan2(at.x, at.y) / (TAU / 20.0)), 20)]
		if out >= DOUBLE.x:
			bed.times = 2
		elif out >= TREBLE.x and out <= TREBLE.y:
			bed.times = 3
	return bed


func begin_turn() -> void:
	_turn_began = left


## Counts a dart. Returns what to say about it. A bust sets `bust` in the answer
## and ends the turn.
func throw(bed: Bed) -> Dictionary:
	darts += 1
	match game:
		CLOCK:
			if bed.number == target or (target == 21 and bed.number == 25):
				target += 1
				done = target > 21
				return {"hit": true, "bust": false}
			return {"hit": false, "bust": false}
		FREE:
			return {"hit": bed.number > 0, "bust": false}
	var after := left - bed.points()
	var out_wrong := game == DOWN_DOUBLE and (after == 1 or (after == 0 and bed.times != 2))
	if after < 0 or out_wrong:
		left = _turn_began
		return {"hit": false, "bust": true}
	left = after
	done = left == 0
	return {"hit": true, "bust": false}
