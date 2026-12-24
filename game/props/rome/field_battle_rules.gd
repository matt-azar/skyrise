class_name RomeFieldBattle
extends RefCounted
## The rules of the field table, with no table: two armies of five legions, a few hours
## and four camps. `field_battle.gd` shows it.
##
## Each hour a side has three orders. An order is one legion going once and striking once. A strike takes 1, and 1 more for each
## of these: from a hill onto lower ground, with a friend beside whoever is struck, and by
## horse. Whoever is struck and still stands strikes back for 1, unless a friend of the
## striker hems them in. A legion that comes beside a foe goes no further. One
## that still stands in the other side's camp when its next hour comes has taken it.

enum Side { REPUBLIC, CAESAR }
enum End { NONE, ROUT, HELD, CHANGE, DUSK }

const WIDE := 9
const DEEP := 7
const HOURS := 7
const ORDERS := 3
const RAIN_AT := 5 # From this hour on horses go at a foot's pace.
const HILLS: Array[Vector2i] = [Vector2i(4, 3), Vector2i(1, 3), Vector2i(7, 3)]
const MARSH: Array[Vector2i] = [Vector2i(8, 3), Vector2i(8, 2), Vector2i(0, 3), Vector2i(0, 4)]
const CAMPS: Array[Array] = [[Vector2i(2, 0), Vector2i(6, 0)], [Vector2i(2, 6), Vector2i(6, 6)]]
const AROUND: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## Name, side, strength, where it starts, and whether it is horse.
const LEGIONS: Array[Array] = [
	["Brutus", Side.REPUBLIC, 4, Vector2i(2, 1), false], ["Cato", Side.REPUBLIC, 3, Vector2i(1, 1), false], ["Lucilius", Side.REPUBLIC, 3, Vector2i(3, 1), false],
	["Cassius", Side.REPUBLIC, 4, Vector2i(6, 1), false], ["Titinius", Side.REPUBLIC, 2, Vector2i(7, 1), true],
	["Antony", Side.CAESAR, 4, Vector2i(6, 5), false], ["The Tenth", Side.CAESAR, 3, Vector2i(7, 5), false], ["The Fourth", Side.CAESAR, 3, Vector2i(5, 5), false],
	["Octavius", Side.CAESAR, 4, Vector2i(2, 5), false], ["The Horse", Side.CAESAR, 2, Vector2i(1, 5), true],
]


class Legion:
	var id: int
	var name: String
	var side: int
	var strength: int
	var full: int
	var at: Vector2i
	var horse: bool
	var moved := false
	var struck := false


var legions: Array[Legion] = []
var hour := 1
var turn: int = Side.REPUBLIC
var orders := ORDERS
var over: int = End.NONE
var winner := -1
## Which camps still stand, for each side.
var camps: Array[Array] = [[true, true], [true, true]]
## Which of each side's two calls are spent.
var called: Array[Array] = [[false, false], [false, false]]
var defiant := false # Antony and Octavius strike harder this hour.
var spoiling := false # The word was given: next hour Brutus's side hears one order.
var asked := false # Titinius was sent, or not.


func _init() -> void:
	for i: int in LEGIONS.size():
		var legion := Legion.new()
		legion.id = i
		legion.name = LEGIONS[i][0]
		legion.side = LEGIONS[i][1]
		legion.strength = LEGIONS[i][2]
		legion.full = legion.strength
		legion.at = LEGIONS[i][3]
		legion.horse = LEGIONS[i][4]
		legions.append(legion)


func standing(side: int) -> Array[Legion]:
	var found: Array[Legion] = []
	for legion: Legion in legions:
		if legion.side == side and legion.strength > 0:
			found.append(legion)
	return found


func on(at: Vector2i) -> Legion:
	for legion: Legion in legions:
		if legion.strength > 0 and legion.at == at:
			return legion
	return null


static func is_inside(at: Vector2i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < WIDE and at.y < DEEP


func pace(legion: Legion) -> int:
	return 3 if legion.horse and hour < RAIN_AT else 2


## Every square a legion can go to now, with the way there.
func reach(legion: Legion) -> Dictionary[Vector2i, int]:
	var cost: Dictionary[Vector2i, int] = {legion.at: 0}
	if legion.moved:
		return cost
	var edge: Array[Vector2i] = [legion.at]
	while not edge.is_empty():
		var from: Vector2i = edge.pop_front()
		if from != legion.at and not foes_beside(legion, from).is_empty():
			continue # Nobody marches past the other side.
		for way: Vector2i in AROUND:
			var to := from + way
			var other := on(to)
			if not is_inside(to) or (other != null and other.side != legion.side):
				continue
			var spent := cost[from] + (2 if to in HILLS or to in MARSH else 1)
			if spent <= pace(legion) and spent < int(cost.get(to, 99)):
				cost[to] = spent
				edge.append(to)
	for at: Vector2i in cost.keys():
		var other := on(at)
		if other != null and other != legion:
			cost.erase(at)
	return cost


## How hard a strike from `at` would hit, and what would come back: [given, taken].
func odds(legion: Legion, at: Vector2i, foe: Legion) -> Vector2i:
	var hemmed := false
	for way: Vector2i in AROUND:
		var friend := on(foe.at + way)
		if friend != null and friend != legion and friend.side == legion.side:
			hemmed = true
	var given := 1 + int(at in HILLS and not foe.at in HILLS) + int(hemmed) + int(legion.horse) + int(defiant and legion.side == Side.CAESAR)
	given = mini(given, foe.strength)
	return Vector2i(given, 0 if hemmed or given >= foe.strength else 1)


func foes_beside(legion: Legion, at: Vector2i) -> Array[Legion]:
	var found: Array[Legion] = []
	for way: Vector2i in AROUND:
		var other := on(at + way)
		if other != null and other.side != legion.side:
			found.append(other)
	return found


func can_act(legion: Legion) -> bool:
	return over == End.NONE and legion.strength > 0 and legion.side == turn and (orders > 0 or legion.moved) and (not legion.moved or (not legion.struck and not foes_beside(legion, legion.at).is_empty()))


## Where to strike a foe from: the square that hits hardest, then the nearest. Or (-1, -1).
func best_ground(legion: Legion, foe: Legion) -> Vector2i:
	var best := Vector2i(-1, -1)
	var worth := -99
	var ways := reach(legion)
	if legion.struck:
		return best
	for at: Vector2i in ways:
		if absi(at.x - foe.at.x) + absi(at.y - foe.at.y) != 1:
			continue
		var chance := odds(legion, at, foe)
		var score := chance.x * 10 - chance.y * 6 - ways[at] - (3 if at in MARSH else 0)
		if score > worth:
			worth = score
			best = at
	return best


func go(legion: Legion, to: Vector2i) -> void:
	legion.at = to
	_spend(legion)


## True when a legion stands in tents that are still the other side's.
func is_among_tents(legion: Legion) -> bool:
	var camp := CAMPS[1 - legion.side].find(legion.at)
	return legion.strength > 0 and camp >= 0 and camps[1 - legion.side][camp]


func _take_camps(side: int) -> Array[Legion]:
	var takers: Array[Legion] = []
	for legion: Legion in standing(side):
		if is_among_tents(legion):
			camps[1 - side][CAMPS[1 - side].find(legion.at)] = false
			takers.append(legion)
	return takers


func _spend(legion: Legion) -> void:
	if not legion.moved:
		orders -= 1
	legion.moved = true


## Strikes, and returns what was given and taken.
func strike(legion: Legion, foe: Legion) -> Vector2i:
	var hit := odds(legion, legion.at, foe)
	foe.strength -= hit.x
	legion.strength -= hit.y
	_spend(legion)
	legion.struck = true
	_judge()
	return hit


## After taking a camp: rest and take what is there, or go on.
func spoil(legion: Legion) -> void:
	legion.strength = mini(legion.strength + 1, legion.full)
	legion.struck = true
	legion.moved = true


## The two calls a side may make once in a battle.
func can_call(which: int, about: Legion = null) -> bool:
	if over != End.NONE or called[turn][which]:
		return false
	if turn == Side.REPUBLIC:
		return true if which == 0 else about != null and about.side == turn and about.strength > 0 and about.moved
	return which == 0 or (_find("Antony").strength > 0 and _find("Octavius").strength > 0)


func call_out(which: int, about: Legion = null) -> void:
	called[turn][which] = true
	if turn == Side.REPUBLIC and which == 0: # Brutus gives the word.
		spoiling = true
		orders = ORDERS
		for legion: Legion in standing(turn):
			legion.moved = false
			legion.struck = false
	elif turn == Side.REPUBLIC: # Messala rides.
		orders += 1
		about.moved = false
		about.struck = false
	elif which == 0: # Defiance.
		defiant = true
	else: # "I do not cross you; but I will do so."
		var antony := _find("Antony")
		var octavius := _find("Octavius")
		var was := antony.at
		antony.at = octavius.at
		octavius.at = was


func _find(name: String) -> Legion:
	for legion: Legion in legions:
		if legion.name == name:
			return legion
	return null


func named(name: String) -> Legion:
	return _find(name)


## Ends a side's hour. The day ends after the sixth. Returns the legions that now have
## the camp they stood in.
func pass_on() -> Array[Legion]:
	if over != End.NONE:
		return []
	defiant = false
	if turn == Side.CAESAR:
		hour += 1
		if hour > HOURS:
			hour = HOURS
			var last := _take_camps(Side.CAESAR) + _take_camps(Side.REPUBLIC)
			_judge()
			if over == End.NONE:
				_judge_at_dusk()
			return last
	turn = 1 - turn
	orders = ORDERS
	for legion: Legion in standing(turn):
		legion.moved = false
		legion.struck = false
	if turn == Side.REPUBLIC and spoiling:
		spoiling = false
		orders = 1
	var takers := _take_camps(turn)
	_judge()
	return takers


func lost_camps(side: int) -> int:
	return camps[side].count(false)


func strength_of(side: int) -> int:
	var total := 0
	for legion: Legion in standing(side):
		total += legion.strength
	return total


func _judge() -> void:
	for side: int in 2:
		if lost_camps(side) == 2 or standing(side).is_empty():
			over = End.ROUT
			winner = 1 - side


func _judge_at_dusk() -> void:
	var ahead := lost_camps(Side.CAESAR) - lost_camps(Side.REPUBLIC)
	if ahead == 0 and lost_camps(Side.CAESAR) == 0 and absi(strength_of(Side.REPUBLIC) - strength_of(Side.CAESAR)) >= 3:
		ahead = signi(strength_of(Side.REPUBLIC) - strength_of(Side.CAESAR))
	if ahead != 0:
		over = End.HELD
		winner = Side.REPUBLIC if ahead > 0 else Side.CAESAR
	else:
		over = End.CHANGE if lost_camps(Side.CAESAR) == 1 else End.DUSK
		winner = -1


# The other general

## The best thing the side whose turn it is can do: {legion, to, foe}, or empty when nothing is left worth
## doing. `dice` makes it a little careless.
func advise(dice: RandomNumberGenerator, careless := 6.0) -> Dictionary:
	var best := {}
	var worth := 0.5
	for legion: Legion in standing(turn):
		if not can_act(legion):
			continue
		var ways := reach(legion)
		for at: Vector2i in ways:
			var here := _value_of(legion, at) - _value_of(legion, legion.at) + dice.randf() * careless * 0.3
			if at != legion.at and here > worth:
				worth = here
				best = {"legion": legion, "to": at, "foe": null}
			if legion.struck:
				continue
			for foe: Legion in foes_beside(legion, at):
				var hit := odds(legion, at, foe)
				var score := here + hit.x * 11.0 - hit.y * 8.0 + (16.0 if hit.x >= foe.strength else 0.0) - (30.0 if hit.y >= legion.strength else 0.0) + dice.randf() * careless
				if is_among_tents(foe):
					score += 18.0
				if score > worth:
					worth = score
					best = {"legion": legion, "to": at, "foe": foe}
	return best


func _value_of(legion: Legion, at: Vector2i) -> float:
	var score := 0.0
	var other := 1 - legion.side
	var near := 99
	for i: int in 2:
		if camps[other][i]:
			var camp: Vector2i = CAMPS[other][i]
			near = mini(near, absi(camp.x - at.x) + absi(camp.y - at.y))
			if at == camp:
				score += 30.0
		if camps[legion.side][i]: # Somebody should mind the tents.
			var home: Vector2i = CAMPS[legion.side][i]
			for foe: Legion in standing(other):
				var threat := absi(home.x - foe.at.x) + absi(home.y - foe.at.y)
				if threat <= 3:
					score -= 1.5 * (absi(home.x - at.x) + absi(home.y - at.y))
					if at == home:
						score += 14.0
	score -= near * 3.0
	if at in HILLS:
		score += 3.0
	if at in MARSH:
		score -= 3.0
	# What could be struck here before the next hour, by as many as have orders.
	var danger := 0
	for foe: Legion in standing(other):
		if absi(foe.at.x - at.x) + absi(foe.at.y - at.y) <= pace(foe) + 1:
			danger += 2 if foe.horse else 1
	danger = mini(danger, ORDERS + 1)
	var friends := 0
	for way: Vector2i in AROUND:
		var friend := on(at + way)
		friends += int(friend != null and friend != legion and friend.side == legion.side)
	return score + friends * 2.0 - danger * 3.0 - (14.0 if danger >= legion.strength else 0.0)


## Whether the computer's side should make a call now: 0, 1 or -1.
func advise_call() -> int:
	if turn == Side.REPUBLIC:
		if hour >= 2 and can_call(0): # "Brutus gave the word too early."
			return 0 if orders == 0 else -1
	elif can_call(0):
		var strikes := 0
		for legion: Legion in standing(turn):
			for foe: Legion in standing(Side.REPUBLIC):
				if best_ground(legion, foe).x >= 0:
					strikes += 1
					break
		return 0 if strikes >= 2 else -1
	return -1


func to_data() -> Dictionary:
	var list: Array = []
	for legion: Legion in legions:
		list.append([legion.strength, legion.at.x, legion.at.y, legion.moved, legion.struck])
	return {"legions": list, "hour": hour, "turn": turn, "over": over, "winner": winner, "camps": camps.duplicate(true), "called": called.duplicate(true), "defiant": defiant, "spoiling": spoiling, "orders": orders, "asked": asked}


static func from_data(data: Dictionary) -> RomeFieldBattle:
	var made := RomeFieldBattle.new()
	var list: Array = data.get("legions", [])
	for i: int in mini(list.size(), made.legions.size()):
		var legion := made.legions[i]
		legion.strength = int(list[i][0])
		legion.at = Vector2i(int(list[i][1]), int(list[i][2]))
		legion.moved = bool(list[i][3])
		legion.struck = bool(list[i][4])
	made.hour = clampi(int(data.get("hour", 1)), 1, HOURS)
	made.turn = int(data.get("turn", 0))
	made.over = int(data.get("over", 0))
	made.winner = int(data.get("winner", -1))
	for side: int in 2:
		for i: int in 2:
			made.camps[side][i] = bool(data.get("camps", made.camps)[side][i])
			made.called[side][i] = bool(data.get("called", made.called)[side][i])
	made.defiant = bool(data.get("defiant", false))
	made.spoiling = bool(data.get("spoiling", false))
	made.orders = int(data.get("orders", ORDERS))
	made.asked = bool(data.get("asked", false))
	return made
