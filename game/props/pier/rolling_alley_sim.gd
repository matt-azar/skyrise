class_name PierRollingAlleySim
extends RefCounted
## One wooden ball on a roll-a-ball alley: along the lane, up the ramp, through
## the air and about on a sloping board with raised rings and holes.
##
## Z runs from the player at 0 to the back at -3.5, and Y is height over the
## ground. On the board, U runs across and V up the slope.

enum { LANE, AIR, BOARD, GONE }

const R := 0.038
const HALF := 0.31 # Half the inside width.
const TOP := 0.78 # The lane's height.
const LIP := -0.06
const RAMP := -2.2 # Where the ramp begins.
const JUMP := -2.56 # And where it ends.
const CURVE := 1.3
const FOOT := Vector2(-2.72, 0.8) # The board's lower edge: z, y.
const TILT := 0.698 # Radians, 40 degrees.
const LONG := 0.95
const RIM := 0.055 # Height of the rings.
const RIM_THICK := 0.004
const G := 9.8
const STEP := 1.0 / 480.0

## u, v, radius of each ring.
const RINGS: Array[Vector3] = [
	Vector3(0, 0.36, 0.21), Vector3(0, 0.4, 0.125), Vector3(0, 0.42, 0.055),
	Vector3(0, 0.69, 0.055), Vector3(-0.245, 0.83, 0.055), Vector3(0.245, 0.83, 0.055),
]
## u, v, radius and what it pays. The one across the foot of the board is a trough.
const HOLES: Array[Vector4] = [
	Vector4(0, 0.204, 0.046, 20), Vector4(0, 0.32, 0.042, 30), Vector4(0, 0.42, 0.05, 40),
	Vector4(0, 0.69, 0.05, 50), Vector4(-0.245, 0.83, 0.05, 100), Vector4(0.245, 0.83, 0.05, 100),
]
const TROUGH := 0.05

var at := Vector3(0, TOP + R, -0.2)
var speed := Vector3.ZERO
var state := LANE
var points := 0
## Knocks since the last look: how hard, and on what ("rim", "board", "wall").
var knocks: Array[Array] = []

var _slow := 0.0
var _left := 0.0


## The board's own axes: up its slope, and out of it.
static func up_slope() -> Vector3:
	return Vector3(0, sin(TILT), -cos(TILT))


static func out_of_board() -> Vector3:
	return Vector3(0, cos(TILT), sin(TILT))


## A point on the board, `high` over it.
static func on_board(u: float, v: float, high := 0.0) -> Vector3:
	return Vector3(u, FOOT.y, FOOT.x) + up_slope() * v + out_of_board() * high


static func lane_height(z: float) -> float:
	var up := maxf(RAMP - maxf(z, JUMP), 0.0)
	return TOP + CURVE * up * up


func roll(x: float, angle: float, pace: float) -> void:
	at = Vector3(clampf(x, -HALF + R, HALF - R), TOP + R, -0.2)
	speed = Vector3(-sin(angle), 0, -cos(angle)) * pace
	state = LANE
	points = 0
	_slow = 0.0
	knocks.clear()


func advance(delta: float) -> void:
	_left += delta
	while _left >= STEP and state != GONE:
		_left -= STEP
		match state:
			LANE:
				_on_lane()
			_:
				_past_lane()


func _on_lane() -> void:
	# A rolling ball keeps 2/7 of its energy in its spin.
	var slope := 2.0 * CURVE * maxf(RAMP - at.z, 0.0)
	var steep := Vector3(0, slope, -1).normalized() # Uphill.
	var pace := speed.dot(steep)
	pace -= (5.0 / 7.0 * G * steep.y + 0.05 * signf(pace)) * STEP
	speed = Vector3(speed.x, 0, 0) + steep * pace
	speed.x *= 1.0 - 0.1 * STEP
	at += speed * STEP
	_walls()
	at.y = lane_height(at.z) + R
	if at.z < JUMP:
		state = AIR
	elif at.z > LIP and speed.z >= 0.0: # It came back.
		state = GONE
		points = -1
	elif speed.length() < 0.02 and at.z > RAMP: # Stopped short. The lane runs slightly toward the player.
		speed.z += 0.12


func _past_lane() -> void:
	speed.y -= G * STEP
	at += speed * STEP
	_walls()
	var foot := Vector3(0, FOOT.y, FOOT.x)
	var u := at.x
	var v := (at - foot).dot(up_slope())
	var high := (at - foot).dot(out_of_board())
	if at.z > JUMP + 0.02 and at.y < lane_height(JUMP) + 0.3 and speed.z > 0.0: # Bounced back out.
		if at.y < lane_height(maxf(at.z, JUMP)) + R:
			at.z = minf(at.z, RAMP - 0.3)
			state = LANE
			return
	if v < TROUGH and high < R * 1.6:
		_fall_in(10)
		return
	if at.y < FOOT.y - 0.1:
		_fall_in(10)
		return
	if v > LONG - R:
		_bounce(-up_slope(), 0.25, "wall")
		at += up_slope() * (LONG - R - v)
	if high < R:
		at += out_of_board() * (R - high)
		var hit := -speed.dot(out_of_board())
		if hit > 0.0:
			_bounce(out_of_board(), 0.2 if hit > 0.35 else 0.0, "board")
			if hit > 0.35: # Friction takes some of the pace and gives it to the spin.
				speed *= 0.72
		# Rolling: part of the pull of the slope goes to the spin, and the cork drags.
		speed += up_slope() * G * sin(TILT) * (2.0 / 7.0) * STEP
		speed *= 1.0 - 0.55 * STEP
		for hole: Vector4 in HOLES:
			var off := Vector2(u - hole.x, v - hole.y).length()
			# The cups are deep. The open holes let a fast ball skip over.
			if off < hole.z and speed.length() < (3.6 if hole.w >= 40 else 0.5 + 2.6 * (1.0 - off / hole.z)):
				_fall_in(int(hole.w))
				return
	for ring: Vector3 in RINGS:
		_rim(ring, u, v, high)
	if at.y > 1.95: # The net.
		at.y = 1.95
		speed.y = -absf(speed.y) * 0.2
	_slow = _slow + STEP if speed.length() < 0.06 else 0.0
	if _slow > 0.5: # Lodged between a ring and the wall. The board gives it a shake.
		_slow = 0.0
		speed += Vector3(-signf(u) * 0.35 if u != 0.0 else 0.35, 0.5, 0.35)


## A ball against the upright wall of a ring, inside or out, or its top edge.
func _rim(ring: Vector3, u: float, v: float, high: float) -> void:
	if high > RIM + R:
		return
	var way := Vector2(u - ring.x, v - ring.y)
	var out := way.length()
	if absf(out - ring.z) > R + RIM_THICK or out < 0.0001:
		return
	way /= out
	var beside := out - ring.z
	var above := high - clampf(high, 0.0, RIM)
	var away := Vector2(beside, above)
	var far := away.length()
	if far >= R + RIM_THICK or far < 0.0001:
		return
	away /= far
	var normal := (Vector3.RIGHT * way.x + up_slope() * way.y) * away.x + out_of_board() * away.y
	at += normal * (R + RIM_THICK - far)
	_bounce(normal, 0.36, "rim")


func _walls() -> void:
	if absf(at.x) > HALF - R:
		var side := signf(at.x)
		at.x = side * (HALF - R)
		_bounce(Vector3(-side, 0, 0), 0.5, "wall")


func _bounce(normal: Vector3, spring: float, on: String) -> void:
	var into := -speed.dot(normal)
	if into <= 0.0:
		return
	speed += normal * into * (1.0 + (spring if into > 0.12 else 0.0))
	if into > 0.25:
		knocks.append([into, on])


func _fall_in(worth: int) -> void:
	state = GONE
	points = worth
