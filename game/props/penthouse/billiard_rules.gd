class_name PenthouseBilliards
extends RefCounted
## The balls on a nine-foot pocket billiards table. It knows nothing about the scene.
##
## Places are [along, across] in meters from the middle of the cloth. Balls slide
## until friction makes them roll, so a cue ball struck low draws back and one
## struck high follows. Everything moves in short steps of one length, so the
## frame rate never changes a shot.

const LONG := 1.27 # Half the cloth, from cushion to cushion.
const WIDE := 0.635
const RADIUS := 0.0286
const STEP := 1.0 / 400.0
const GRAVITY := 9.81
const SLIDING := 0.2
const ROLLING := 0.0115
const BOUNCE := 0.96 # Between balls.
const CUSHION := 0.76
const MAX_SPEED := 6.8

const CORNER_CUT := 0.086 # From the corner to where a cushion ends.
const SIDE_CUT := 0.069
const CORNER_POCKET := Vector2(LONG + 0.02, WIDE + 0.02)
const SIDE_POCKET := Vector2(0, WIDE + 0.046)
const CORNER_REACH := 0.064 # A ball whose middle comes this near drops.
const SIDE_REACH := 0.058

var at := PackedVector2Array()
var going := PackedVector2Array()
## Turning about the upright, along and across axes of the table: x, y, z.
var spin := PackedVector3Array()
var on := PackedByteArray()
## What happened since this was last emptied: ["ball" | "cushion", place, speed].
var hits: Array[Array] = []
var potted: Array[int] = []

var _left := 0.0
var _edges: Array[PackedVector2Array] = []
var _pockets: Array[Vector3] = [] # Place and reach.


func _init() -> void:
	at.resize(16)
	going.resize(16)
	spin.resize(16)
	on.resize(16)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_pockets.append(Vector3(x * CORNER_POCKET.x, z * CORNER_POCKET.y, CORNER_REACH))
			_edge(cushion_long(), x, z)
	for z: float in [-1.0, 1.0]:
		_pockets.append(Vector3(0, z * SIDE_POCKET.y, SIDE_REACH))
		_edge(cushion_short(), z, 1.0)


## One long cushion's edge, from inside a side pocket to inside a corner pocket.
static func cushion_long() -> PackedVector2Array:
	return PackedVector2Array([Vector2(SIDE_CUT - 0.013, WIDE + 0.05), Vector2(SIDE_CUT, WIDE),
			Vector2(LONG - CORNER_CUT, WIDE), Vector2(LONG - CORNER_CUT + 0.06, WIDE + 0.05)])


static func cushion_short() -> PackedVector2Array:
	return PackedVector2Array([Vector2(LONG + 0.05, -WIDE + CORNER_CUT - 0.06), Vector2(LONG, -WIDE + CORNER_CUT),
			Vector2(LONG, WIDE - CORNER_CUT), Vector2(LONG + 0.05, WIDE - CORNER_CUT + 0.06)])


func _edge(line: PackedVector2Array, flip_x: float, flip_z: float) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in line:
		points.append(point * Vector2(flip_x, flip_z))
	_edges.append(points)


## Sets up fifteen balls and the cue ball. With `keep`, that ball stays and the
## front of the triangle is left open for it to break.
func rack(keep := -1) -> void:
	var order: Array[int] = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 13, 6, 14, 7, 15]
	order.shuffle()
	order.erase(8)
	order.insert(4, 8)
	var spots: Array[Vector2] = []
	for row: int in 5:
		for i: int in row + 1:
			spots.append(Vector2(LONG / 2.0 + row * (RADIUS * 1.7325 + 0.0002), (i - row / 2.0) * (RADIUS * 2.0 + 0.0004)))
	if keep >= 0:
		order.erase(keep)
		spots.remove_at(0)
	var home := Vector2(LONG / 2.0 + 0.1, 0)
	for ball: int in 15:
		if ball + 1 != keep:
			var i := order.find(ball + 1)
			_place(ball + 1, spots[i])
	for ball: int in ([0, keep] if keep > 0 else [0]):
		# Anything lying where the triangle goes moves out of the way.
		if keep < 0 or on[ball] == 0 or (absf(at[ball].y) < 0.2 and at[ball].distance_to(home) < 0.24):
			var spot := Vector2(-LONG / 2.0, 0)
			_place(ball, free_spot(spot, ball))
	hits.clear()
	potted.clear()


func _place(ball: int, spot: Vector2) -> void:
	at[ball] = spot
	going[ball] = Vector2.ZERO
	spin[ball] = Vector3.ZERO
	on[ball] = 1


## The nearest place to a spot, moving toward the head of the table, with no ball on it.
func free_spot(spot: Vector2, ball: int) -> Vector2:
	for i: int in 60:
		var tried := spot + Vector2(0, (i + 1) / 2 * 0.03 * (1 if i % 2 == 0 else -1))
		if absf(tried.y) > WIDE - RADIUS * 2.0:
			continue
		var clear := true
		for other: int in 16:
			clear = clear and (other == ball or on[other] == 0 or at[other].distance_to(tried) > RADIUS * 2.05)
		if clear:
			return tried
	return spot


func put_cue_ball_back() -> void:
	_place(0, free_spot(Vector2(-LONG / 2.0, 0), 0))


## How many of the fifteen are still on the cloth.
func left() -> int:
	return on.slice(1).count(1)


## `tip` runs from -1, low on the ball, to 1.
func strike(way: Vector2, speed: float, tip: float) -> void:
	way = way.normalized()
	going[0] = way * speed
	spin[0] = Vector3(way.y, 0, -way.x) * speed / RADIUS * tip * 1.15


func is_moving() -> bool:
	for ball: int in 16:
		if on[ball] == 1 and (going[ball] != Vector2.ZERO or spin[ball] != Vector3.ZERO):
			return true
	return false


## Moving and turning energy of all the balls, for each kilogram of ball.
func energy() -> float:
	var total := 0.0
	for ball: int in 16:
		if on[ball] == 1:
			total += going[ball].length_squared() / 2.0 + 0.2 * RADIUS * RADIUS * spin[ball].length_squared()
	return total


func advance(seconds: float) -> void:
	_left += minf(seconds, 0.1)
	while _left >= STEP:
		_left -= STEP
		step()


func step() -> void:
	for ball: int in 16:
		if on[ball] == 0 or (going[ball] == Vector2.ZERO and spin[ball] == Vector3.ZERO):
			continue
		_rub(ball)
		at[ball] += going[ball] * STEP
		_touch_edges(ball)
		_drop(ball)
	for a: int in 16:
		if on[a] == 0:
			continue
		for b: int in range(a + 1, 16):
			if on[b] == 1:
				var apart := at[b] - at[a]
				if apart.length_squared() < 4.0 * RADIUS * RADIUS:
					_knock(a, b, apart)


## The cloth: friction where the ball touches it, until it rolls without slipping.
func _rub(ball: int) -> void:
	var v := going[ball]
	var w := spin[ball]
	var slip := Vector2(v.x + RADIUS * w.z, v.y - RADIUS * w.x)
	var size := slip.length()
	var most := 3.5 * SLIDING * GRAVITY * STEP
	if size > 0.0:
		var push := slip * minf(1.0, most / size) / 3.5
		v -= push
		w.x += 2.5 * push.y / RADIUS
		w.z -= 2.5 * push.x / RADIUS
	if size <= most:
		var speed := v.length()
		var slower := maxf(speed - ROLLING * GRAVITY * STEP, 0.0)
		if slower < 0.002:
			v = Vector2.ZERO
			w = Vector3.ZERO
		else:
			v *= slower / speed
			w = Vector3(v.y, 0, -v.x) / RADIUS
	going[ball] = v
	spin[ball] = w


func _touch_edges(ball: int) -> void:
	var here := at[ball]
	if absf(here.x) < LONG - RADIUS and absf(here.y) < WIDE - RADIUS:
		return
	for edge: PackedVector2Array in _edges:
		for i: int in 3:
			var nearest := Geometry2D.get_closest_point_to_segment(here, edge[i], edge[i + 1])
			var out := here - nearest
			var far := out.length()
			if far >= RADIUS or far == 0.0:
				continue
			out /= far
			here = nearest + out * RADIUS
			var into := going[ball].dot(out)
			if into < 0.0:
				going[ball] -= out * into * (1.0 + CUSHION)
				spin[ball] *= 0.7
				if into < -0.03:
					hits.append(["cushion", here, -into])
	at[ball] = here


func _drop(ball: int) -> void:
	var here := at[ball]
	if absf(here.x) < LONG - 0.06 and absf(here.y) < WIDE - 0.03:
		return
	for pocket: Vector3 in _pockets:
		if here.distance_to(Vector2(pocket.x, pocket.y)) < pocket.z:
			on[ball] = 0
			going[ball] = Vector2.ZERO
			spin[ball] = Vector3.ZERO
			at[ball] = Vector2(pocket.x, pocket.y)
			potted.append(ball)
			return


func _knock(a: int, b: int, apart: Vector2) -> void:
	var far := apart.length()
	var way := apart / far if far > 0.0 else Vector2.RIGHT
	var deep := (2.0 * RADIUS - far) / 2.0
	at[a] -= way * deep
	at[b] += way * deep
	var closing := (going[a] - going[b]).dot(way)
	if closing <= 0.0:
		return
	var push := way * closing * (1.0 + BOUNCE) / 2.0
	going[a] -= push
	going[b] += push
	if closing > 0.02:
		hits.append(["ball", (at[a] + at[b]) / 2.0, closing])


## Where the cue ball goes if struck this way: [place where it stops being
## alone, ball it meets or -1].
func foresee(way: Vector2) -> Array:
	var from := at[0]
	var room := Vector2(LONG, WIDE) - Vector2.ONE * RADIUS
	var far := 4.0
	for axis: int in 2:
		if absf(way[axis]) > 0.0001:
			far = minf(far, (signf(way[axis]) * room[axis] - from[axis]) / way[axis])
	var met := -1
	for ball: int in range(1, 16):
		if on[ball] == 0:
			continue
		var to := at[ball] - from
		var along := to.dot(way)
		var miss := to.length_squared() - along * along
		if along <= 0.0 or miss >= 4.0 * RADIUS * RADIUS:
			continue
		var reach := along - sqrt(4.0 * RADIUS * RADIUS - miss)
		if reach < far:
			far = reach
			met = ball
	return [from + way * maxf(far, 0.0), met]
