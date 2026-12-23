class_name TableSim
extends RefCounted
## Balls on a pool table, or pucks on a shuffleboard, worked out by hand so that
## the same shot always ends the same way. It knows nothing about the scene.
##
## The middle of the table is the origin, x runs along it and y is up from
## where a ball's middle rests. Balls slide first and roll after, so follow,
## draw and side all come from the spin the cue gives.

enum { ON_TABLE, FALLING, GONE }
enum { HIT, CUSHION, STRIKE, DROP, LANDED }

const GRAVITY := 9.81
## Pool, in meters. The playing area runs between the noses of the cushions.
const HALF := Vector2(1.27, 0.635)
const BALL_RADIUS := 0.028575
const CORNER_MOUTH := 0.128
const SIDE_MOUTH := 0.138
const HOLE_RADIUS := 0.062
const CORNER_SHELF := 0.034
const SIDE_SHELF := 0.008
const JAW := 0.075
const MAX_TIP := 0.55

## A shuffleboard. Pucks fall off any edge.
const BOARD := Vector2(2.15, 0.325)
const PUCK_RADIUS := 0.029

const SLIDE_FRICTION := 0.2
const ROLL_FRICTION := 0.0105
const PUCK_FRICTION := 0.034
const SPIN_LOSS := 22.0 # Radians per second lost each second.
const BALL_BOUNCE := 0.95
const PUCK_BOUNCE := 0.88
const CUSHION_GRIP := 0.16
const TRAVEL := 0.004 # The farthest anything goes between checks.
const LONGEST_STEP := 0.004
const SHORTEST_STEP := 0.0004


class Ball extends RefCounted:
	var id := 0
	var at := Vector3.ZERO
	var velocity := Vector3.ZERO
	var spin := Vector3.ZERO
	var state := ON_TABLE
	var pocket := -1

	func moves() -> bool:
		return state == FALLING or (state == ON_TABLE and velocity != Vector3.ZERO)


class Pocket extends RefCounted:
	var hole := Vector3.ZERO
	var mouth := Vector3.ZERO
	var inward := Vector3.ZERO # From the pocket to the table.
	var width := 0.0


## Something that happened: what, where, how hard in m/s, and to which balls.
class Event extends RefCounted:
	var kind := HIT
	var at := Vector3.ZERO
	var force := 0.0
	var ball := -1
	var other := -1


class Cushion extends RefCounted:
	var from := Vector3.ZERO
	var along := Vector3.ZERO # Not normalized.
	var length_squared := 0.0


var balls: Array[Ball] = []
var pockets: Array[Pocket] = []
var cushions: Array[Cushion] = []
var radius := BALL_RADIUS
var rolls := true
var events: Array[Event] = []

var _by_id: Dictionary[int, Ball] = {}
var _owed := 0.0


static func pool() -> TableSim:
	var sim := TableSim.new()
	sim._add_pockets()
	return sim


static func shuffleboard() -> TableSim:
	var sim := TableSim.new()
	sim.radius = PUCK_RADIUS
	sim.rolls = false
	return sim


func clone() -> TableSim:
	var copy := TableSim.new()
	copy.radius = radius
	copy.rolls = rolls
	copy.pockets = pockets
	copy.cushions = cushions
	for ball: Ball in balls:
		var twin := copy.add(ball.id, ball.at)
		twin.velocity = ball.velocity
		twin.spin = ball.spin
		twin.state = ball.state
		twin.pocket = ball.pocket
	return copy


func add(id: int, at: Vector3) -> Ball:
	var ball := Ball.new()
	ball.id = id
	ball.at = at
	balls.append(ball)
	_by_id[id] = ball
	return ball


func clear() -> void:
	balls.clear()
	_by_id.clear()
	events.clear()
	_owed = 0.0


func ball(id: int) -> Ball:
	return _by_id.get(id)


func is_up(id: int) -> bool:
	var found := ball(id)
	return found != null and found.state == ON_TABLE


## The ids still on the table, without the cue ball.
func left() -> Array[int]:
	var found: Array[int] = []
	for each: Ball in balls:
		if each.id != 0 and each.state == ON_TABLE:
			found.append(each.id)
	return found


func put(id: int, at: Vector3) -> void:
	var found := ball(id)
	if found == null:
		found = add(id, at)
	found.at = Vector3(at.x, 0, at.z)
	found.velocity = Vector3.ZERO
	found.spin = Vector3.ZERO
	found.state = ON_TABLE
	found.pocket = -1


func take_events() -> Array[Event]:
	var taken := events
	events = []
	return taken


func is_moving() -> bool:
	for each: Ball in balls:
		if each.moves():
			return true
	return false


## Joules for each kilogram of ball. It can only go down, but for falling.
func energy() -> float:
	var total := 0.0
	for each: Ball in balls:
		if each.state == ON_TABLE:
			total += each.velocity.length_squared() / 2.0
			total += each.spin.length_squared() * radius * radius / 5.0
	return total


## Hits a ball with the cue. `tip` is where, in ball radii right and up from the
## middle.
func strike(id: int, direction: Vector3, speed: float, tip := Vector2.ZERO) -> void:
	var hit := ball(id)
	var way := Vector3(direction.x, 0, direction.z).normalized()
	tip = tip.limit_length(MAX_TIP)
	hit.velocity = way * speed
	if rolls:
		hit.spin = (Vector3.UP * tip.x + Vector3.UP.cross(way) * tip.y) * 2.5 * speed / radius
	_note(STRIKE, hit.at, speed, id)


## Moves time on. The steps depend only on the balls, never on the frame rate.
func advance(seconds: float) -> void:
	_owed += seconds
	while _owed > 0.0:
		var fastest := 0.0
		var moving := false
		for each: Ball in balls:
			if each.moves():
				moving = true
				fastest = maxf(fastest, each.velocity.length_squared())
		if not moving:
			_rest()
			return
		var step := clampf(TRAVEL / sqrt(fastest + 1e-9), SHORTEST_STEP, LONGEST_STEP)
		_step(step)
		_owed -= step


## Runs until everything lies still, for thinking ahead and for tests.
func settle(limit := 40.0) -> float:
	var spent := 0.0
	while is_moving() and spent < limit:
		advance(0.05)
		spent += 0.05
	_rest()
	return spent


## What a ball leaving `from` would touch first: `distance` to travel, and the
## `ball` or -1 for a cushion.
func look_along(from: Vector3, direction: Vector3, ignored: Array[int] = []) -> Dictionary:
	var way := Vector3(direction.x, 0, direction.z).normalized()
	var best := INF
	var which := -1
	for each: Ball in balls:
		if each.state != ON_TABLE or each.id in ignored:
			continue
		var to := each.at - from
		var along := to.dot(way)
		var aside := to.length_squared() - along * along
		var reach := 4.0 * radius * radius
		if along <= 0.0 or aside >= reach:
			continue
		var distance := along - sqrt(reach - aside)
		if distance < best:
			best = maxf(distance, 0.0)
			which = each.id
	var edge := INF
	for axis: int in [0, 2]:
		var limit: float = (HALF.x if axis == 0 else HALF.y) - radius
		if absf(way[axis]) > 1e-6:
			edge = minf(edge, (signf(way[axis]) * limit - from[axis]) / way[axis])
	if edge < best:
		return {"distance": maxf(edge, 0.0), "ball": -1}
	return {"distance": best, "ball": which}


## True if a ball can go straight between two places without touching others.
func is_clear(from: Vector3, to: Vector3, ignored: Array[int] = []) -> bool:
	var length := from.distance_to(to)
	if length < 0.0001:
		return true
	var way := (to - from) / length
	for each: Ball in balls:
		if each.state != ON_TABLE or each.id in ignored:
			continue
		var along := clampf((each.at - from).dot(way), 0.0, length)
		if (from + way * along).distance_squared_to(each.at) < 4.0 * radius * radius:
			return false
	return true


func is_free(at: Vector3, ignored: Array[int] = []) -> bool:
	if absf(at.x) > HALF.x - radius or absf(at.z) > HALF.y - radius:
		return false
	for each: Ball in balls:
		if each.state == ON_TABLE and not each.id in ignored \
				and each.at.distance_to(at) < 2.0 * radius + 0.0005:
			return false
	return true


func capture() -> Array:
	return balls.map(func(each: Ball) -> Array:
		return [each.id, each.state, snappedf(each.at.x, 1e-5), snappedf(each.at.z, 1e-5)])


func restore(state: Array) -> void:
	clear()
	for each: Array in state:
		var made := add(int(each[0]), Vector3(each[2], 0, each[3]))
		made.state = ON_TABLE if int(each[1]) == ON_TABLE else GONE


func _rest() -> void:
	_owed = 0.0
	for each: Ball in balls:
		each.spin = Vector3.ZERO


func _step(seconds: float) -> void:
	for each: Ball in balls:
		if each.state == FALLING:
			_fall(each, seconds)
		elif each.state == ON_TABLE:
			if rolls:
				_roll(each, seconds)
			else:
				_glide(each, seconds)
	# A break is many hits at once, so look again until nothing more touches.
	for i: int in 6:
		if not _collide(seconds):
			break
	for each: Ball in balls:
		if each.state == ON_TABLE and each.velocity != Vector3.ZERO:
			_meet_edges(each)


func _roll(each: Ball, seconds: float) -> void:
	if each.velocity == Vector3.ZERO and each.spin == Vector3.ZERO:
		return
	each.spin.y = move_toward(each.spin.y, 0.0, SPIN_LOSS * seconds)
	var left_over := seconds
	var slip := each.velocity + Vector3(each.spin.z, 0, -each.spin.x) * radius
	var slipping := slip.length()
	if slipping > 1e-4:
		var push := slip / slipping * SLIDE_FRICTION * GRAVITY
		var time := minf(seconds, slipping / (3.5 * SLIDE_FRICTION * GRAVITY))
		each.at += each.velocity * time - push * time * time / 2.0
		each.velocity -= push * time
		each.spin += Vector3(push.z, 0, -push.x) * 2.5 * time / radius
		left_over -= time
	if left_over > 0.0:
		var speed := each.velocity.length()
		var loss := ROLL_FRICTION * GRAVITY * left_over
		if speed <= loss:
			each.velocity = Vector3.ZERO
			each.spin = Vector3(0, each.spin.y, 0)
			return
		each.at += each.velocity * left_over * (1.0 - loss / speed / 2.0)
		each.velocity *= 1.0 - loss / speed
		each.spin = Vector3(each.velocity.z / radius, each.spin.y, -each.velocity.x / radius)


func _glide(each: Ball, seconds: float) -> void:
	var speed := each.velocity.length()
	var loss := PUCK_FRICTION * GRAVITY * seconds
	if speed <= loss:
		each.velocity = Vector3.ZERO
		return
	each.at += each.velocity * seconds * (1.0 - loss / speed / 2.0)
	each.velocity *= 1.0 - loss / speed


func _collide(seconds: float) -> bool:
	var touched := false
	var reach := 2.0 * radius
	for i: int in balls.size():
		var one := balls[i]
		if one.state != ON_TABLE:
			continue
		var still := one.velocity == Vector3.ZERO
		for j: int in range(i + 1, balls.size()):
			var two := balls[j]
			if two.state != ON_TABLE or (still and two.velocity == Vector3.ZERO):
				continue
			var between := two.at - one.at
			if absf(between.x) >= reach or absf(between.z) >= reach:
				continue
			var gap := between.length()
			if gap >= reach:
				continue
			touched = _knock(one, two, between, gap, seconds) or touched
			still = one.velocity == Vector3.ZERO
	return touched


## Goes back to the moment two balls met, so that a thin cut comes out the same
## however long the step was, and shares out the speed.
func _knock(one: Ball, two: Ball, between: Vector3, gap: float, seconds: float) -> bool:
	var reach := 2.0 * radius
	var closing := two.velocity - one.velocity
	var back := 0.0
	if between.dot(closing) < 0.0:
		var a := closing.length_squared()
		var b := between.dot(closing)
		var c := gap * gap - reach * reach
		back = clampf((-b - sqrt(maxf(b * b - a * c, 0.0))) / a, -seconds, 0.0)
	one.at += one.velocity * back
	two.at += two.velocity * back
	between = two.at - one.at
	gap = between.length()
	var normal := between / gap if gap > 1e-6 else Vector3.RIGHT
	var into := one.velocity.dot(normal) - two.velocity.dot(normal)
	var hit := into > 1e-5
	if hit:
		var share := into * (1.0 + (BALL_BOUNCE if rolls else PUCK_BOUNCE)) / 2.0
		one.velocity -= normal * share
		two.velocity += normal * share
		_note(HIT, (one.at + two.at) / 2.0, into, one.id, two.id)
	one.at -= one.velocity * back
	two.at -= two.velocity * back
	between = two.at - one.at
	gap = between.length()
	if gap < reach:
		var apart := (between / gap if gap > 1e-6 else Vector3.RIGHT) * (reach - gap + 1e-6) / 2.0
		one.at -= apart
		two.at += apart
	return hit


func _meet_edges(each: Ball) -> void:
	var at := each.at
	if not rolls:
		if absf(at.x) > BOARD.x or absf(at.z) > BOARD.y:
			each.state = FALLING
			_note(DROP, at, each.velocity.length(), each.id)
		return
	if absf(at.x) < HALF.x - radius and absf(at.z) < HALF.y - radius:
		return
	for i: int in pockets.size():
		if at.distance_squared_to(pockets[i].hole) < HOLE_RADIUS * HOLE_RADIUS:
			each.state = FALLING
			each.pocket = i
			_note(DROP, at, each.velocity.length(), each.id)
			return
	for cushion: Cushion in cushions:
		var along := clampf((at - cushion.from).dot(cushion.along) / cushion.length_squared, 0.0, 1.0)
		var away := at - cushion.from - cushion.along * along
		var distance := away.length()
		if distance >= radius or distance < 1e-6:
			continue
		var normal := away / distance
		at += normal * (radius - distance)
		each.at = at
		var into := -each.velocity.dot(normal)
		if into > 0.0:
			_bounce(each, normal, into)


## The rubber gives back most of the speed. Side grips it and turns the ball,
## and most of the roll is lost.
func _bounce(each: Ball, normal: Vector3, into: float) -> void:
	var push := into * (1.0 + lerpf(0.9, 0.76, clampf(into / 6.0, 0.0, 1.0)))
	each.velocity += normal * push
	var sideways := Vector3.UP.cross(normal)
	var slip := each.velocity.dot(sideways) - each.spin.y * radius
	var grip := clampf(-slip * 2.0 / 7.0, -CUSHION_GRIP * push, CUSHION_GRIP * push)
	each.velocity += sideways * grip
	each.spin.y -= grip * 2.5 / radius
	each.spin -= sideways * each.spin.dot(sideways) * 1.25
	_note(CUSHION, each.at, into, each.id)


func _fall(each: Ball, seconds: float) -> void:
	each.velocity.y -= GRAVITY * seconds
	each.at += each.velocity * seconds
	if rolls:
		var out := each.at - pockets[each.pocket].hole
		out.y = 0.0
		if out.length() > HOLE_RADIUS - radius:
			var outward := each.velocity.dot(out.normalized())
			if outward > 0.0:
				each.velocity -= out.normalized() * outward * 1.3
	if each.at.y < (-0.1 if rolls else -0.05):
		each.state = GONE
		each.velocity = Vector3.ZERO
		each.spin = Vector3.ZERO
		_note(LANDED, each.at, 1.0, each.id)


func _note(kind: int, at: Vector3, force: float, id: int, other := -1) -> void:
	var event := Event.new()
	event.kind = kind
	event.at = at
	event.force = force
	event.ball = id
	event.other = other
	events.append(event)


func _add_pockets() -> void:
	var cut := CORNER_MOUTH / sqrt(2.0)
	var side := SIDE_MOUTH / 2.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var out := Vector3(x, 0, z).normalized()
			var mouth := Vector3(x * (HALF.x - cut / 2.0), 0, z * (HALF.y - cut / 2.0))
			_add_pocket(mouth, out, CORNER_SHELF, CORNER_MOUTH)
			var long_end := Vector3(x * (HALF.x - cut), 0, z * HALF.y)
			var short_end := Vector3(x * HALF.x, 0, z * (HALF.y - cut))
			_add_cushion(long_end, long_end + Vector3(x * cos(deg_to_rad(38)), 0, z * sin(deg_to_rad(38))) * JAW)
			_add_cushion(short_end, short_end + Vector3(x * sin(deg_to_rad(38)), 0, z * cos(deg_to_rad(38))) * JAW)
			var side_end := Vector3(x * side, 0, z * HALF.y)
			_add_cushion(long_end, side_end)
			_add_cushion(side_end, side_end + Vector3(-x * cos(deg_to_rad(76)), 0, z * sin(deg_to_rad(76))) * JAW)
		_add_cushion(Vector3(x * HALF.x, 0, -HALF.y + cut), Vector3(x * HALF.x, 0, HALF.y - cut))
	for z: float in [-1.0, 1.0]:
		_add_pocket(Vector3(0, 0, z * HALF.y), Vector3(0, 0, z), SIDE_SHELF, SIDE_MOUTH)


func _add_pocket(mouth: Vector3, out: Vector3, shelf: float, width: float) -> void:
	var pocket := Pocket.new()
	pocket.mouth = mouth
	pocket.hole = mouth + out * (shelf + HOLE_RADIUS)
	pocket.inward = -out
	pocket.width = width
	pockets.append(pocket)


func _add_cushion(from: Vector3, to: Vector3) -> void:
	var cushion := Cushion.new()
	cushion.from = from
	cushion.along = to - from
	cushion.length_squared = cushion.along.length_squared()
	cushions.append(cushion)
