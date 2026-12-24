class_name PoolRack
## Where the balls stand before a game.

const FOOT := Vector3(0.635, 0, 0)
const HEAD := Vector3(-0.635, 0, 0)
## Ids by their place in the triangle, row by row from the front.
const EIGHT: Array[int] = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 6, 13, 14, 7, 15]
const NINE: Array[int] = [1, 2, 3, 4, 9, 5, 6, 7, 8]


## Sets up a game. The balls never touch quite the same way twice.
static func fill(sim: TableSim, game: String, seed_number: int) -> void:
	sim.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number
	sim.put(0, HEAD)
	var order: Array[int] = NINE.duplicate() if game == PoolRules.NINE else EIGHT.duplicate()
	_shuffle(order, [0, 4], dice)
	# One of each at the back corners.
	while game != PoolRules.NINE and PoolRules.group_of(order[10]) == PoolRules.group_of(order[14]):
		_shuffle(order, [0, 4], dice)
	var number := 0
	for spot: Vector3 in spots(game):
		var jitter := Vector3(dice.randf_range(-1, 1), 0, dice.randf_range(-1, 1)) * 0.00012
		sim.put(order[number], spot + jitter)
		number += 1


## The places in the rack, from the front ball back.
static func spots(game: String) -> Array[Vector3]:
	var apart := TableSim.BALL_RADIUS * 2.0 + 0.0003
	var found: Array[Vector3] = []
	var rows: Array[int] = [1, 2, 3, 4, 5]
	if game == PoolRules.NINE:
		rows = [1, 2, 3, 2, 1]
	for row: int in rows.size():
		for i: int in rows[row]:
			found.append(FOOT + Vector3(row * apart * 0.8661, 0, (i - (rows[row] - 1) / 2.0) * apart))
	return found


## Somebody was one easy shot from winning, and went away.
static func leave(sim: TableSim) -> void:
	sim.clear()
	for id: int in range(1, 16):
		sim.put(id, Vector3.ZERO)
		sim.ball(id).state = TableSim.GONE
	var jaws := sim.pockets[3]
	sim.put(8, jaws.mouth - jaws.inward * 0.012 + Vector3(0.006, 0, -0.006))
	sim.put(0, Vector3(0.62, 0, -0.06))


## A free place as near as can be to where a ball should go back.
static func free_spot(sim: TableSim, wanted: Vector3, id: int) -> Vector3:
	for i: int in 200:
		var at := wanted + Vector3(i * 0.006, 0, 0) if i < 90 else wanted - Vector3((i - 90) * 0.006, 0, 0)
		if sim.is_free(at, [id]):
			return at
	return wanted


static func _shuffle(order: Array[int], kept: Array[int], dice: RandomNumberGenerator) -> void:
	for i: int in range(order.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		if not i in kept and not j in kept:
			var other := order[i]
			order[i] = order[j]
			order[j] = other
