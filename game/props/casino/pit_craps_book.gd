class_name CasinoPitCrapsBook
extends RefCounted
## The bets on a craps table and what each roll does to them. It knows the rules and nothing else.
##
## A winning line, place, big or hardway bet stays up, and so does everything a roll doesn't touch.
## Bets on one roll, come bets and odds come down when they win. Place bets and hardways are off
## on the come-out. The house keeps the breakage, so odd amounts are rounded down.

const NUMBERS: Array[int] = [4, 5, 6, 8, 9, 10]
const MOST := 500
## What each bet is called, and what it pays.
const NAMES: Dictionary[String, Array] = {
	"pass": ["Pass line", "even money"],
	"dont_pass": ["Don't pass", "even money, 12 is a push"],
	"come": ["Come", "even money"],
	"dont_come": ["Don't come", "even money, 12 is a push"],
	"odds": ["Free odds", "the true odds"],
	"field": ["Field", "even money, 2 and 12 pay double"],
	"big6": ["Big 6", "even money"],
	"big8": ["Big 8", "even money"],
	"any7": ["Any seven", "4 to 1, one roll"],
	"any_craps": ["Any craps", "7 to 1, one roll"],
	"aces": ["Aces", "30 to 1, one roll"],
	"ace_deuce": ["Ace-deuce", "15 to 1, one roll"],
	"yo": ["Yo, eleven", "15 to 1, one roll"],
	"boxcars": ["Boxcars", "30 to 1, one roll"],
	"hard4": ["Hard four", "7 to 1"],
	"hard6": ["Hard six", "9 to 1"],
	"hard8": ["Hard eight", "9 to 1"],
	"hard10": ["Hard ten", "7 to 1"],
	"place4": ["Place the four", "9 to 5"],
	"place5": ["Place the five", "7 to 5"],
	"place6": ["Place the six", "7 to 6"],
	"place8": ["Place the eight", "7 to 6"],
	"place9": ["Place the nine", "7 to 5"],
	"place10": ["Place the ten", "9 to 5"],
}

var point := 0
var bets: Dictionary[String, int] = {}

var _laying := false # Odds against the point, as the roll began.


## Why a bet can't be made now, or an empty text if it can.
func refusal(id: String, amount: int) -> String:
	var now: int = bets.get(id, 0)
	match id:
		"pass", "dont_pass":
			if point != 0:
				return "Line bets wait for the next come-out."
			if bets.has("dont_pass" if id == "pass" else "pass"):
				return "You already have a bet on the other side of the line."
		"come", "dont_come":
			if point == 0:
				return "Come bets wait until there is a point."
		"odds":
			if point == 0 or line() == 0:
				return "Odds go behind a line bet, once there is a point."
			if now + amount > line() * 2:
				return "Double odds is the most."
	return "%d is the most on one bet." % MOST if now + amount > MOST else ""


func add(id: String, amount: int) -> void:
	bets[id] = bets.get(id, 0) + amount


## Takes a bet down. Returns the chips that come back. A pass line or come bet is stuck with its number.
func take(id: String) -> int:
	if id == "pass" and point != 0 or id.begins_with("come") and id != "come":
		return 0
	var back: int = bets.get(id, 0)
	bets.erase(id)
	if id == "dont_pass":
		back += bets.get("odds", 0)
		bets.erase("odds")
	return back


func line() -> int:
	return bets.get("pass", 0) + bets.get("dont_pass", 0)


func staked() -> int:
	var sum := 0
	for id: String in bets:
		sum += bets[id]
	return sum


## Settles a roll. "change" is what the player's chips gain or lose, "made" says that a pass line
## bet won by its point, and "what" is "natural", "craps", "point", "made", "seven_out" or "".
func roll(a: int, b: int) -> Dictionary:
	var sum := a + b
	var hard := a == b
	var coming_out := point == 0
	var change := 0
	var won: Array[String] = []
	var lost: Array[String] = []
	var moved: Array[String] = []
	_laying = bets.has("dont_pass")
	for id: String in bets.keys(): # A copy, as bets change below.
		if not bets.has(id):
			continue
		var amount: int = bets[id]
		var result := _settle(id, sum, hard, coming_out) # Two numbers: what it pays, for how much
		if result == Vector2i.ZERO:
			if id in ["come", "dont_come"] and NUMBERS.has(sum):
				moved.append(id)
			continue
		if result.x < 0:
			change -= amount
			lost.append(id)
			bets.erase(id)
			continue
		change += amount * result.x / result.y
		won.append(id)
		if not _stays(id):
			bets.erase(id)
	for id: String in moved:
		add(id + str(sum), bets[id])
		bets.erase(id)
	if sum == 12: # The barred twelve lets these go.
		bets.erase("dont_come")
	var made := false
	var what := ""
	if coming_out:
		what = "natural" if sum in [7, 11] else "craps" if sum in [2, 3, 12] else "point"
		if what == "point":
			point = sum
	elif sum == point:
		what = "made"
		made = won.has("pass")
		point = 0
	elif sum == 7:
		what = "seven_out"
		point = 0
	return {"change": change, "won": won, "lost": lost, "what": what, "made": made, "sum": sum, "hard": hard}


func _stays(id: String) -> bool:
	return id in ["pass", "dont_pass", "big6", "big8"] or id.begins_with("place") or id.begins_with("hard")


## What a bet pays on this roll: x for every y, (-1, 1) if it loses, or nothing if it rides on.
func _settle(id: String, sum: int, hard: bool, coming_out: bool) -> Vector2i:
	const EVEN := Vector2i(1, 1)
	const LOST := Vector2i(-1, 1)
	const RIDES := Vector2i.ZERO
	match id:
		"pass":
			if coming_out:
				return EVEN if sum in [7, 11] else LOST if sum in [2, 3, 12] else RIDES
			return EVEN if sum == point else LOST if sum == 7 else RIDES
		"dont_pass":
			if coming_out:
				return LOST if sum in [7, 11] else EVEN if sum in [2, 3] else RIDES
			return LOST if sum == point else EVEN if sum == 7 else RIDES
		"odds":
			if sum == point:
				return LOST if _laying else true_odds(point)
			if sum == 7:
				var odds := true_odds(point)
				return Vector2i(odds.y, odds.x) if _laying else LOST
			return RIDES
		"come":
			return EVEN if sum in [7, 11] else LOST if sum in [2, 3, 12] else RIDES
		"dont_come":
			return LOST if sum in [7, 11] else EVEN if sum in [2, 3] else RIDES
		"field":
			return Vector2i(2, 1) if sum in [2, 12] else EVEN if sum in [3, 4, 9, 10, 11] else LOST
		"big6", "big8":
			return EVEN if sum == int(id) else LOST if sum == 7 else RIDES
		"any7":
			return Vector2i(4, 1) if sum == 7 else LOST
		"any_craps":
			return Vector2i(7, 1) if sum in [2, 3, 12] else LOST
		"aces":
			return Vector2i(30, 1) if sum == 2 else LOST
		"ace_deuce":
			return Vector2i(15, 1) if sum == 3 else LOST
		"yo":
			return Vector2i(15, 1) if sum == 11 else LOST
		"boxcars":
			return Vector2i(30, 1) if sum == 12 else LOST
	var number := number_of(id)
	if id.begins_with("come"):
		return EVEN if sum == number else LOST if sum == 7 else RIDES
	if id.begins_with("dont_come"):
		return LOST if sum == number else EVEN if sum == 7 else RIDES
	if coming_out: # The rest are off.
		return RIDES
	if id.begins_with("hard"):
		if sum == number and hard:
			return Vector2i(7 if number in [4, 10] else 9, 1)
		return LOST if sum in [number, 7] else RIDES
	if sum == number:
		return Vector2i(9, 5) if number in [4, 10] else Vector2i(7, 5) if number in [5, 9] else Vector2i(7, 6)
	return LOST if sum == 7 else RIDES


static func true_odds(number: int) -> Vector2i:
	return Vector2i(2, 1) if number in [4, 10] else Vector2i(3, 2) if number in [5, 9] else Vector2i(6, 5)


## The number at the end of an id such as "place10".
static func number_of(id: String) -> int:
	return int(id)


func to_save() -> Dictionary:
	return {"point": point, "bets": bets}


func from_save(state: Dictionary) -> void:
	point = int(state.get("point", 0))
	bets.clear()
	var kept: Dictionary = state.get("bets", {})
	for id: String in kept:
		bets[id] = int(kept[id])
