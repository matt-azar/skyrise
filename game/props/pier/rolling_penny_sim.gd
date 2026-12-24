class_name PierRollingPennySim
extends RefCounted
## The coins in the penny pusher, seen from above. Each lies flat on the moving
## shelf or on the bed in front of it, in one of a few layers. Coins in a layer
## push each other apart, ride on whatever is under them, climb when they are
## squeezed and drop where nothing holds them up.
##
## X runs across and Z toward the player.

enum { BED, SHELF }

const RADIUS := 0.019
const SILVER := 0.022
const THICK := 0.0042
const HALF := 0.4 # Half the width between the walls.
const BACK := -0.27 # The wall that scrapes the shelf.
const FRONT := 0.19 # Where the bed ends.
const FACE := -0.07 # The middle of the shelf's front edge.
const TRAVEL := 0.055
const BEAT := 0.42 # Trips there and back, each second.
const LAYERS := 4
const STEP := 1.0 / 30.0 # The coins are drawn in between.
const SLOT := -0.225 # Where a coin lands, from front to back.

class Coin:
	var x := 0.0
	var z := 0.0
	var on := BED
	var layer := 0
	var silver := false
	var y := 0.0 # Drawn height over the bed. It falls to where the coin lies.
	var fall := 0.0
	var turn := 0.0
	var tip_x := 0.0
	var tip_z := 0.0
	var old_x := 0.0
	var old_z := 0.0

	func radius() -> float:
		return SILVER if silver else RADIUS

var coins: Array[Coin] = []
var time := 0.0
## Coins that went over the front since the last look.
var won: Array[Coin] = []
var landed := 0 # Coins that fell from the shelf since the last look.

var _left := 0.0
var _calm: Array[int] = [0, 0] # Steps since anything on each surface was pushed.


## Where the shelf's front edge is now.
func face() -> float:
	return FACE + sin(time * TAU * BEAT) * TRAVEL


func add(x: float, z: float, on: int, silver := false) -> Coin:
	var coin := Coin.new()
	coin.silver = silver
	coin.x = clampf(x, -HALF + coin.radius(), HALF - coin.radius())
	coin.z = z
	coin.on = on
	coin.turn = randf() * TAU
	coin.tip_x = randf_range(-0.03, 0.03)
	coin.tip_z = randf_range(-0.03, 0.03)
	coin.layer = _free_layer(coin)
	coins.append(coin)
	return coin


func advance(delta: float) -> void:
	_left = minf(_left + delta, STEP * 2.0)
	while _left >= STEP:
		_left -= STEP
		step()


## How far the time is between the last step and the next, from 0 to 1.
func between() -> float:
	return _left / STEP


func step() -> void:
	var before := face()
	time += STEP
	var edge := face()
	var pushed := edge - before
	var piles: Array[Array] = [] # Coins by surface and layer.
	for i: int in LAYERS * 2:
		piles.append([] as Array[Coin])
	for coin: Coin in coins:
		piles[coin.on * LAYERS + coin.layer].append(coin)
		coin.old_x = coin.x
		coin.old_z = coin.z
	for pile: Array[Coin] in piles:
		pile.sort_custom(func(a: Coin, b: Coin) -> bool: return a.z < b.z)
	# While the shelf draws back, the bed lies still, so it needs no work.
	_calm[BED] = 0 if pushed > 0.0 else _calm[BED] + 1
	_calm[SHELF] = 0
	for on: int in 2:
		if _calm[on] > 8:
			continue
		for layer: int in LAYERS:
			var pile: Array[Coin] = piles[on * LAYERS + layer]
			if pile.is_empty():
				continue
			if layer == 0:
				if on == SHELF:
					for coin: Coin in pile:
						coin.z += pushed
			else:
				_ride(pile, piles[on * LAYERS + layer - 1])
			_part(pile, edge if on == BED else -1.0)
	for i: int in range(coins.size() - 1, -1, -1):
		var coin := coins[i]
		if coin.on == SHELF and coin.z > edge:
			coin.on = BED
			coin.z = edge + coin.radius() * 0.6
			coin.layer = _free_layer(coin)
			landed += 1
			_calm[BED] = 0
		elif coin.on == BED and coin.z > FRONT:
			coins.remove_at(i)
			won.append(coin)
			continue
		_settle(coin)


## Whether anything still falls.
func is_quiet() -> bool:
	for coin: Coin in coins:
		if absf(coin.y - _rest(coin)) > 0.001:
			return false
	return true


func capture() -> Array:
	var made := []
	for coin: Coin in coins:
		made.append([roundi(coin.x * 10000), roundi(coin.z * 10000), coin.on, coin.layer, int(coin.silver)])
	return [time, made]


func restore(state: Array) -> void:
	coins.clear()
	won.clear()
	time = state[0]
	for entry: Array in state[1]:
		var coin := add(entry[0] / 10000.0, entry[1] / 10000.0, int(entry[2]), int(entry[4]) == 1)
		coin.layer = int(entry[3])
		coin.y = _rest(coin)


## Moves the coins of a layer along with those that hold them up, and lets go of
## any that hang over a gap.
func _ride(pile: Array[Coin], under: Array[Coin]) -> void:
	var first := 0
	for coin: Coin in pile:
		while first < under.size() and under[first].old_z < coin.old_z - 0.04:
			first += 1
		var held := 0
		var moved := Vector2.ZERO
		var middle := Vector2.ZERO
		for i: int in range(first, under.size()):
			var other := under[i]
			if other.old_z > coin.old_z + 0.04:
				break
			var x := other.old_x - coin.x
			var z := other.old_z - coin.z
			if x * x + z * z < RADIUS * RADIUS * 3.0:
				held += 1
				moved += Vector2(other.x - other.old_x, other.z - other.old_z)
				middle += Vector2(x, z)
		if held == 0:
			coin.layer -= 1 # The pile has been read already, so it lies there from the next step.
			continue
		moved /= held
		middle /= held
		coin.x += moved.x
		coin.z += moved.y
		coin.tip_x = lerpf(coin.tip_x, clampf(-middle.y * 5.0, -0.2, 0.2), 0.1)
		coin.tip_z = lerpf(coin.tip_z, clampf(middle.x * 5.0, -0.2, 0.2), 0.1)
		if held < 3 and middle.length() > RADIUS * 0.75: # Slides off the edge it lies on.
			var slide := middle.normalized() * -0.0022
			coin.x += slide.x
			coin.z += slide.y


## Pushes the coins of one layer apart, away from the walls and the shelf's face.
func _part(pile: Array[Coin], edge: float) -> void:
	var near: Array[Coin] = [] # Pairs that touch or might.
	for i: int in pile.size():
		var a := pile[i]
		for j: int in range(i + 1, pile.size()):
			var b := pile[j]
			if b.old_z - a.old_z > 0.044:
				break
			if absf(b.x - a.x) < 0.044:
				near.append(a)
				near.append(b)
	for turn: int in 3:
		for i: int in range(0, near.size(), 2):
			var a := near[i]
			var b := near[i + 1]
			var x := b.x - a.x
			var z := b.z - a.z
			var wide := RADIUS * 2.0 if not (a.silver or b.silver) else a.radius() + b.radius()
			var away := x * x + z * z
			if away >= wide * wide:
				continue
			away = maxf(sqrt(away), 0.0001)
			var gap := wide - away
			if turn == 2 and gap > 0.011 and a.layer < LAYERS - 1 and a.layer == b.layer: # No room left. One climbs.
				(a if a.turn > b.turn else b).layer += 1
				continue
			var push := gap * 0.5 / away
			a.x -= x * push
			a.z -= z * push * 0.7
			b.x += x * push
			b.z += z * push * 1.3 # They give way toward the front, where there is room.
		for coin: Coin in pile:
			var r := coin.radius()
			coin.x = clampf(coin.x, -HALF + r, HALF - r)
			var back := BACK if edge < 0.0 and coin.on == SHELF else edge
			coin.z = maxf(coin.z, back + r)


func _free_layer(coin: Coin) -> int:
	var layer := 0
	for other: Coin in coins:
		if other != coin and other.on == coin.on and other.layer >= layer:
			var x := other.x - coin.x
			var z := other.z - coin.z
			if x * x + z * z < RADIUS * RADIUS * 1.7:
				layer = other.layer + 1
	return mini(layer, LAYERS - 1)


func _rest(coin: Coin) -> float:
	return (0.03 if coin.on == SHELF else 0.0) + coin.layer * THICK


func _settle(coin: Coin) -> void:
	var rest := _rest(coin)
	if coin.y > rest + 0.0002:
		coin.fall += 9.8 * STEP
		coin.y = maxf(coin.y - coin.fall * STEP, rest)
	else:
		coin.y = lerpf(coin.y, rest, 0.5)
		coin.fall = 0.0


## A bed that has been played on for years, for data/pier_rolling_pennies.json.
static func worn_in() -> PierRollingPennySim:
	var sim := new()
	for i: int in 170:
		sim.add(randf_range(-HALF, HALF), randf_range(0.0, FRONT - 0.03), BED, i % 28 == 0)
	for i: int in 11000:
		if i % 21 == 0 or (i % 7 == 0 and sim.coins.size() < 235):
			sim.add(randf_range(-HALF, HALF), SLOT, SHELF)
		sim.step()
		for coin: Coin in sim.won:
			if coin.silver:
				sim.add(randf_range(-0.3, 0.3), SLOT, SHELF, true)
		sim.won.clear()
	return sim
