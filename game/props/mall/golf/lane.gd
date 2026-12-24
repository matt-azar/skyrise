extends RefCounted
## One hole of the moon golf course: its shape, its slopes, whatever moves on
## it, and a ball rolling over it. Nothing here is drawn, so tests and tools can
## play it. The numbers are in data/mall_golf.json, in plan coordinates.

enum Now { STILL, ROLLING, SUNK, WET }

const STEP := 1.0 / 240.0
const BASE := 0.08 # Greens stand this high, so that cups have a depth.
const RADIUS := 0.03
const CUP := 0.07
const GRAVITY := 9.8
const FASTEST := 5.2 # Metres a second at full power.
const DRAG := 0.75 # Metres a second lost each second.
const BOUNCE := 0.74
const LONGEST := 30.0 # Seconds a ball may roll.

var data: Dictionary
var outline: PackedVector2Array
var tee: Vector2
var cup: Vector2
var walls: Array[PackedVector2Array] = []
var blocks: Array[Rect2] = []
## Seconds the moving parts have been going.
var clock := 0.0
## How fast they go. 1 is as built.
var rate := 1.0

var state := Now.STILL
var at: Vector2
var height := 0.0
var speed: Vector2
## What it hit in the last call to `advance`: "wall", "post", "mover", "land".
var hits: Array[String] = []
var hardest := 0.0

var _lift := 0.0
var _flying := false
var _safe: Vector2
var _rolled := 0.0
var _putt_from: Vector2


func _init(hole: Dictionary) -> void:
	data = hole
	outline = _points(hole.outline)
	tee = _point(hole.tee)
	cup = _point(hole.cup)
	for i: int in outline.size():
		walls.append(PackedVector2Array([outline[i], outline[(i + 1) % outline.size()]]))
	for block: Array in hole.get("blocks", []):
		var rect := Rect2(block[0], block[1], block[2] - block[0], block[3] - block[1])
		blocks.append(rect)
		var corners := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		for i: int in 4:
			walls.append(PackedVector2Array([corners[i], corners[(i + 1) % 4]]))
	place(tee)


func place(where: Vector2) -> void:
	at = where
	_safe = where
	_putt_from = where
	speed = Vector2.ZERO
	height = ground(at)
	_lift = 0.0
	_flying = false
	state = Now.STILL


## `power` runs from 0 to 1.
func putt(way: Vector2, power: float) -> void:
	_putt_from = at
	speed = way.normalized() * lerpf(0.25, FASTEST, clampf(power, 0.0, 1.0))
	state = Now.ROLLING
	_rolled = 0.0


## Where the ball goes back to after a splash.
func last_putt() -> Vector2:
	return _putt_from


func advance(seconds: float) -> void:
	hits.clear()
	hardest = 0.0
	for i: int in roundi(seconds / STEP):
		clock += STEP * rate
		if state == Now.ROLLING:
			_step()


## Rolls until the ball stops, at once. For tests and tools.
func finish() -> Now:
	while state == Now.ROLLING:
		clock += STEP * rate
		_step()
	return state


# The ground.

func ground(p: Vector2) -> float:
	var result := BASE
	for shape: Dictionary in data.get("ground", []):
		var c := _point(shape.at)
		match String(shape.kind):
			"ridge":
				var t: float = absf((p - c).dot(Vector2.from_angle(deg_to_rad(shape.way)))) / float(shape.half)
				if t < 1.0:
					result += float(shape.up) * 0.5 * (1.0 + cos(PI * t))
			"slope":
				result += float(shape.up) * smoothstep(0.0, 1.0, (p - c).dot(Vector2.from_angle(deg_to_rad(shape.way))) / float(shape.long))
			"crater":
				var r := p.distance_to(c)
				if r < float(shape.rim):
					result += lerpf(shape.low, shape.up, smoothstep(0.0, 1.0, r / float(shape.rim)))
				elif r < float(shape.edge):
					result += float(shape.up) * (1.0 - smoothstep(0.0, 1.0, (r - float(shape.rim)) / (float(shape.edge) - float(shape.rim))))
			"funnel":
				var r := p.distance_to(c)
				if r < float(shape.edge):
					return BASE + float(shape.up) * pow(r / float(shape.edge), 0.75)
	if data.has("bridge"):
		return _bridge_ground(p, result)
	return result


func in_water(p: Vector2) -> bool:
	if not data.has("bridge"):
		return false
	var bridge: Dictionary = data.bridge
	return p.y > float(bridge.from) and p.y < float(bridge.to) and not _on_bridge(p)


## The drawbridge's angle in radians. 0 is down.
func bridge_angle() -> float:
	var part := fposmod(clock, float(data.bridge.every)) / float(data.bridge.every)
	return deg_to_rad(38.0) * smoothstep(0.52, 0.64, part) * (1.0 - smoothstep(0.88, 1.0, part))


func _on_bridge(p: Vector2) -> bool:
	var bridge: Dictionary = data.bridge
	return absf(p.x - float(bridge.x)) < float(bridge.wide) / 2.0 \
			and p.y - float(bridge.from) < (float(bridge.to) - float(bridge.from)) * cos(bridge_angle()) + 0.005


func _bridge_ground(p: Vector2, dry: float) -> float:
	if in_water(p):
		return BASE - 0.05
	var along := p.y - float(data.bridge.from)
	if along > 0.0 and p.y < float(data.bridge.to):
		return BASE + along * tan(bridge_angle())
	return dry


# Things that move. Each is a round thing: x, z, radius.

func movers(time: float) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if data.has("mill"):
		var mill: Dictionary = data.mill
		for i: int in 4:
			var angle := wrapf(time * float(mill.speed) + i * PI / 2.0, -PI, PI)
			if absf(angle) < 0.5:
				found.append(Vector3(mill.x, float(mill.z) + tan(angle) * float(mill.hub), 0.085))
	if data.has("moon"):
		found.append(Vector3(float(data.moon.x) + sin(time * TAU / float(data.moon.every)) * float(data.moon.reach), data.moon.z, data.moon.radius))
	if data.has("rocket") and rocket_height(time) < 0.1:
		found.append(Vector3(data.rocket.x, data.rocket.z, data.rocket.radius))
	return found


func rocket_height(time: float) -> float:
	var part := fposmod(time, float(data.rocket.every)) / float(data.rocket.every)
	return 1.25 * smoothstep(0.45, 0.58, part) * (1.0 - smoothstep(0.88, 1.0, part))


# The ball.

func _step() -> void:
	_rolled += STEP
	var tilt := Vector2.ZERO
	var drag: float = data.get("drag", DRAG)
	if not _flying:
		tilt = Vector2(ground(at + Vector2(0.01, 0)) - ground(at - Vector2(0.01, 0)), ground(at + Vector2(0, 0.01)) - ground(at - Vector2(0, 0.01))) / 0.02
		tilt = tilt.limit_length(1.2)
		var pull := -tilt * GRAVITY * 5.0 / 7.0 / (1.0 + tilt.length_squared())
		if speed.length() < 0.035 and pull.length() < drag:
			_stop()
			return
		speed += pull * STEP
		speed = speed.move_toward(Vector2.ZERO, drag * STEP)
	if _rolled > LONGEST:
		_stop()
		return
	var next := at + speed * STEP
	var under := ground(next)
	if _flying:
		_lift -= GRAVITY * STEP
		height += _lift * STEP
		if height <= under:
			if under - height > 0.04: # Flew into the side of something.
				next = at
				under = ground(at)
				speed *= -0.4
			height = under
			_flying = false
			if _lift < -0.5:
				hits.append("land")
				hardest = maxf(hardest, -_lift)
			_lift = 0.0
	else:
		var rise := under - height
		if rise > 0.04:
			speed *= -0.4
			next = at
			under = ground(at)
		if under < height + _lift * STEP - GRAVITY * STEP * STEP:
			_flying = true
			_lift -= GRAVITY * STEP
			height += _lift * STEP
		else:
			_lift = clampf((under - height) / STEP, -3.0, 3.0)
			height = under
	at = next
	_collide()
	if not _allowed(at):
		at = _safe
		speed *= 0.5
	else:
		_safe = at
	if not _flying and in_water(at):
		state = Now.WET
		speed = Vector2.ZERO
		return
	_try_cup()


func _stop() -> void:
	speed = Vector2.ZERO
	state = Now.STILL


func _collide() -> void:
	for wall: PackedVector2Array in walls:
		var near := Geometry2D.get_closest_point_to_segment(at, wall[0], wall[1])
		_push(near, RADIUS, BOUNCE, Vector2.ZERO, "wall")
	for post: Array in data.get("posts", []):
		_push(Vector2(post[0], post[1]), RADIUS + 0.05, 1.05, Vector2.ZERO, "post")
	var moving := movers(clock)
	if moving.is_empty():
		return
	var before := movers(clock - STEP * rate)
	for thing: Vector3 in moving:
		var here := Vector2(thing.x, thing.y)
		var going := Vector2.ZERO
		for old: Vector3 in before:
			if Vector2(old.x, old.y).distance_to(here) < 0.08:
				going = (here - Vector2(old.x, old.y)) / STEP
		_push(here, thing.z + RADIUS, 0.6, going, "mover")


func _push(from: Vector2, reach: float, bounce: float, going: Vector2, what: String) -> void:
	var away := at - from
	var far := away.length()
	if far >= reach or far < 0.00001:
		return
	var normal := away / far
	at = from + normal * reach
	var into := (speed - going).dot(normal)
	if into < 0.0:
		speed -= normal * into * (1.0 + bounce)
		speed = speed.limit_length(FASTEST * 1.05)
		if into < -0.12:
			hits.append(what)
			hardest = maxf(hardest, -into)


func _allowed(p: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p, outline):
		return false
	for block: Rect2 in blocks:
		if block.has_point(p):
			return false
	return true


func _try_cup() -> void:
	var off := at.distance_to(cup)
	var wide: float = data.get("cup_radius", CUP)
	if off > wide or _flying:
		return
	if data.has("cup_radius") or speed.length() < 0.2 + 1.6 * sqrt(1.0 - off * off / (wide * wide)):
		state = Now.SUNK
		speed = Vector2.ZERO
	elif off > wide * 0.5: # Round the lip.
		speed = speed.rotated(signf(speed.cross(cup - at)) * 0.05) * 0.99


static func _point(from: Array) -> Vector2:
	return Vector2(from[0], from[1])


static func _points(from: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Array in from:
		result.append(_point(point))
	return result
