class_name Office80Putt
extends RefCounted
## A golf ball on Brandt's putting green. Positions are the green's own meters:
## the player putts from +z toward the cup.

enum Result {ROLLING, MADE, LONG, SHORT}

const BALL := 0.0213
const CUP_RADIUS := 0.054
const CUP := Vector2(0.045, -1.55)
const TEE := 1.5
const LEFT := -0.32
const RIGHT := 0.41
const BACK := -1.88
const BASE := 0.008
const RISE := 0.06
const RAMP_FROM := -0.7
const RAMP_TO := -1.25
const GRAVITY := 9.81
const DRAG := 0.55 # How fast the carpet slows a ball, in m/s each second.
const STEP := 0.001

var at := Vector3(CUP.x, BASE + BALL, TEE)
var speed := Vector3.ZERO
## Sideways slope: rise over run toward +x.
var tilt := 0.0
var result := Result.ROLLING
## It touched the rim of the cup.
var lipped := false
## How hard it hit a rail or the ground since the last look, for sounds.
var knock := 0.0

var _left_over := 0.0


static func height(z: float) -> float:
	return BASE + RISE * smoothstep(RAMP_FROM, RAMP_TO, z)


func hit(from: Vector2, aim: float, pace: float) -> void:
	at = Vector3(from.x, height(from.y) + _lean(from.x) + BALL, from.y)
	speed = Vector3(sin(aim), 0, -cos(aim)) * pace
	result = Result.ROLLING
	lipped = false


func advance(delta: float) -> void:
	_left_over += delta
	while _left_over >= STEP and result == Result.ROLLING:
		_left_over -= STEP
		_step()
	if result != Result.ROLLING:
		_left_over = 0.0


## Rolls to the end at once.
func finish() -> Result:
	for i: int in 20000:
		if result != Result.ROLLING:
			break
		_step()
	return result


func _lean(x: float) -> float:
	return (x - CUP.x) * tilt


func _step() -> void:
	var out := Vector2(at.x, at.z) - CUP
	var far := out.length()
	var ground := height(at.z) + _lean(at.x)
	if far >= CUP_RADIUS:
		_roll(ground)
	else:
		_fall(out, far, ground)
	at += speed * STEP
	if at.x < LEFT + BALL and speed.x < 0.0 or at.x > RIGHT - BALL and speed.x > 0.0:
		knock = maxf(knock, absf(speed.x))
		speed.x *= -0.55
		speed.z *= 0.92
	if at.z < BACK:
		result = Result.LONG


func _roll(ground: float) -> void:
	# The ramp is a smooth step, so its steepness is known exactly.
	var t := clampf((at.z - RAMP_FROM) / (RAMP_TO - RAMP_FROM), 0.0, 1.0)
	var slope := Vector2(tilt, RISE * 6.0 * t * (1.0 - t) / (RAMP_TO - RAMP_FROM))
	var flat := Vector2(speed.x, speed.z)
	if at.y > ground + BALL + 0.0004: # In the air after the rim.
		speed.y -= GRAVITY * STEP
		return
	at.y = ground + BALL
	var climb := slope.dot(flat)
	var landing := speed.y - climb
	if landing < -0.15:
		knock = maxf(knock, -landing)
		speed.y = climb - landing * 0.25
		return
	speed.y = climb
	var pull := -slope * GRAVITY * 5.0 / 7.0
	var pace := flat.length()
	if pace < DRAG * STEP * 2.0 and pull.length() <= DRAG:
		speed = Vector3.ZERO
		result = Result.SHORT
		return
	flat += pull * STEP
	flat -= flat.limit_length(DRAG * STEP) if pace < 0.01 else flat / pace * DRAG * STEP
	speed.x = flat.x
	speed.z = flat.y


## Over the hole nothing holds the ball but the rim, which is a circle of points.
func _fall(out: Vector2, far: float, ground: float) -> void:
	speed.y -= GRAVITY * STEP
	var way := out / far if far > 0.0001 else Vector2.RIGHT
	if at.y >= ground:
		var rim := Vector3(CUP.x + way.x * CUP_RADIUS, ground, CUP.y + way.y * CUP_RADIUS)
		_touch((at - rim), 0.2)
	elif far > CUP_RADIUS - BALL:
		at.x = CUP.x + way.x * (CUP_RADIUS - BALL)
		at.z = CUP.y + way.y * (CUP_RADIUS - BALL)
		var into := speed.x * way.x + speed.z * way.y
		if into > 0.0:
			speed.x -= way.x * into * 1.4
			speed.z -= way.y * into * 1.4
	if at.y < ground - 0.03:
		result = Result.MADE


func _touch(from: Vector3, bounce: float) -> void:
	var gap := from.length()
	if gap >= BALL or gap < 0.0001:
		return
	var way := from / gap
	at += way * (BALL - gap)
	var into := speed.dot(way)
	if into < 0.0:
		speed -= way * into * (1.0 + (bounce if into < -0.2 else 0.0))
		if way.y < 0.93:
			lipped = true
