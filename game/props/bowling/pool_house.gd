class_name PoolHouse
## How the house plays pool: it looks for a ball it can pot, tries the best few
## in its head, and is a little unsteady when it shoots.

const LANES: Array[Vector2] = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]


class Shot extends RefCounted:
	var direction := Vector3.RIGHT
	var speed := 2.0
	var tip := Vector2.ZERO
	var target := -1
	var place := Vector3.INF # Where to put the cue ball first, when it is in hand.
	var difficulty := 0.0


## Everything worth trying, best first. There is always at least one shot.
static func shots(sim: TableSim, targets: Array[int], in_hand: bool) -> Array[Shot]:
	var found: Array[Shot] = []
	var cue := sim.ball(0).at
	for id: int in targets:
		var target := sim.ball(id).at
		for pocket: TableSim.Pocket in sim.pockets:
			var line := pocket.mouth - target
			var far := line.length()
			line /= far
			var ghost := target - line * sim.radius * 2.0
			# A pocket seen from the side is narrower.
			var opening := -line.dot(pocket.inward)
			if opening < (0.45 if pocket.mouth.x != 0.0 else 0.62) or not sim.is_clear(target, pocket.mouth, [0, id]):
				continue
			if not in_hand:
				_consider(found, sim, id, cue, ghost, line, far, opening)
				continue
			for back: float in [0.3, 0.55, 0.16]:
				for angle: float in [0.0, 0.25, -0.25]:
					var place := ghost - line.rotated(Vector3.UP, angle) * back
					if sim.is_free(place, [0]) and _consider(found, sim, id, place, ghost, line, far, opening):
						found[-1].place = place
	found.sort_custom(func(a: Shot, b: Shot) -> bool: return a.difficulty < b.difficulty)
	if found.is_empty():
		found = _kicks(sim, targets, sim.ball(0).at)
		if in_hand:
			for shot: Shot in found:
				shot.place = sim.ball(0).at
	return found


## A hand is never perfect. `unsteadiness` is in radians.
static func fumble(shot: Shot, dice: RandomNumberGenerator, unsteadiness: float) -> void:
	shot.direction = shot.direction.rotated(Vector3.UP, dice.randfn(0.0, unsteadiness))
	shot.speed *= 1.0 + dice.randfn(0.0, 0.05)


static func _consider(found: Array[Shot], sim: TableSim, id: int, cue: Vector3, ghost: Vector3, line: Vector3, far: float, opening: float) -> bool:
	var way := ghost - cue
	var near := way.length()
	if near < 0.01:
		return false
	way /= near
	var fullness := way.dot(line)
	if fullness < 0.25 or not sim.is_clear(cue, ghost, [0, id]):
		return false
	var shot := Shot.new()
	shot.target = id
	shot.direction = way
	shot.speed = clampf((1.35 + 0.75 * far) / fullness + 0.45 * near, 1.4, 5.0)
	shot.tip = Vector2(0, -0.2) if fullness > 0.94 and near < 1.1 else Vector2.ZERO
	shot.difficulty = (0.35 + near) * (0.25 + far) / (fullness * fullness * opening)
	found.append(shot)
	return true


## With nothing to pot, just get a legal hit, straight or off a cushion, and
## leave the balls quiet.
static func _kicks(sim: TableSim, targets: Array[int], cue: Vector3) -> Array[Shot]:
	var found: Array[Shot] = []
	for id: int in targets:
		var target := sim.ball(id).at
		if sim.is_clear(cue, target, [0, id]):
			found.append(_soft(target - cue, id, 1.5 + 0.3 * cue.distance_to(target), 10.0))
			continue
		for lane: Vector2 in LANES:
			var normal := Vector3(lane.x, 0, lane.y)
			var edge := absf(lane.x) * TableSim.HALF.x + absf(lane.y) * TableSim.HALF.y - sim.radius
			var mirrored := target + normal * 2.0 * (edge - target.dot(normal))
			var way := mirrored - cue
			var touch := cue + way * ((edge - cue.dot(normal)) / way.dot(normal))
			if sim.is_clear(cue, touch, [0]) and sim.is_clear(touch, target, [0, id]):
				found.append(_soft(way, id, 2.4 + 0.5 * way.length(), 20.0 + way.length()))
	found.sort_custom(func(a: Shot, b: Shot) -> bool: return a.difficulty < b.difficulty)
	if found.is_empty():
		found.append(_soft(sim.ball(targets[0]).at - cue if not targets.is_empty() else Vector3.RIGHT, -1, 3.0, 99.0))
	return found


static func _soft(way: Vector3, id: int, speed: float, difficulty: float) -> Shot:
	var shot := Shot.new()
	shot.target = id
	shot.direction = way.normalized()
	shot.speed = speed
	shot.difficulty = difficulty
	return shot
