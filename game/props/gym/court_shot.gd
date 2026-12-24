class_name GymShot
## The arithmetic of a basketball in the air. Nothing slows it there, so a throw
## that is worked out here lands where it says.

const GRAVITY := 9.8
const RADIUS := 0.12
const RIM := 0.225 ## Inside radius of the hoop.
const TOP_SPEED := 15.5
const BACKSPIN := 14.0 ## Radians a second.


## How fast a ball must leave to pass through `to`, or INF if that angle cannot reach.
static func speed_to(from: Vector3, to: Vector3, angle: float) -> float:
	var away := Vector2(to.x - from.x, to.z - from.z).length()
	var short := away * tan(angle) - (to.y - from.y)
	if short <= 0.01 or away < 0.01:
		return INF
	return sqrt(GRAVITY * away * away / (2.0 * cos(angle) * cos(angle) * short))


## A good angle to shoot at: a little higher than the least effort needs.
static func angle_to(from: Vector3, to: Vector3) -> float:
	var away := Vector2(to.x - from.x, to.z - from.z).length()
	return clampf(PI / 4.0 + atan2(to.y - from.y, away) / 2.0 + 0.07, 0.8, 1.42)


## The velocity that drops a ball from `from` through `to`.
static func velocity_to(from: Vector3, to: Vector3, angle := -1.0) -> Vector3:
	if angle < 0.0:
		angle = angle_to(from, to)
	return launch(flat(to - from), angle, minf(speed_to(from, to, angle), TOP_SPEED))


static func launch(way: Vector3, angle: float, speed: float) -> Vector3:
	return (way * cos(angle) + Vector3.UP * sin(angle)) * speed


static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z).normalized()


## A flat, quick throw that arrives after about `seconds`.
static func pass_to(from: Vector3, to: Vector3, seconds: float) -> Vector3:
	return (to - from) / seconds + Vector3.UP * GRAVITY * seconds / 2.0


## Turning backward, as a ball does off the fingers.
static func backspin(way: Vector3) -> Vector3:
	return flat(way).cross(Vector3.UP) * BACKSPIN


## What a bounce does to a ball: a hollow sphere that grips what it hits. Returns
## the new velocity and the new spin.
static func bounce(velocity: Vector3, spin: Vector3, normal: Vector3, spring: float, grip: float) -> Array[Vector3]:
	var into := -velocity.dot(normal)
	if into <= 0.0:
		return [velocity, spin]
	var push := (1.0 + spring) * into
	var arm := -normal * RADIUS
	var slip := velocity + normal * into + spin.cross(arm)
	var drag := minf(grip * push, 0.4 * slip.length())
	var against := -slip.normalized() * drag
	return [velocity + normal * push + against, spin + arm.cross(against) * 1.5 / (RADIUS * RADIUS)]


## Where on the backboard to aim so the ball drops in off it, counted from the middle
## of the hoop with +Z away from the board. Returns INF where no bank shot is on.
## `from` is counted the same way.
static func bank_spot(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var miss := 0.06
	var plane := GymHoop.BOARD_FACE + RADIUS
	if from.z < 0.6 or absf(from.x) > from.z * 2.4:
		return best
	for row: int in 12:
		var spot := Vector3(from.x * 0.06, 0.2 + row * 0.045, plane)
		var step := 0.05
		var off := _bank_miss(from, spot)
		for i: int in 5: # Slides the spot along the board until the ball comes off straight.
			if is_inf(off.x):
				break
			spot.x += step
			var now := _bank_miss(from, spot)
			var slope := (now.x - off.x) / step if absf(step) > 0.00001 else 1.0
			off = now
			step = clampf(-now.x / slope if absf(slope) > 0.01 else 0.0, -0.3, 0.3)
		if off.length() < miss and absf(spot.x) < GymHoop.BOARD_HALF - 0.05:
			miss = off.length()
			best = spot
	return best


## How far from the middle of the hoop a ball banked off `spot` comes down.
static func _bank_miss(from: Vector3, spot: Vector3) -> Vector2:
	var angle := angle_to(from, spot)
	var speed := speed_to(from, spot, angle)
	if speed > TOP_SPEED:
		return Vector2.INF
	var way := flat(spot - from)
	var velocity := launch(way, angle, speed)
	velocity.y -= GRAVITY * Vector2(spot.x - from.x, spot.z - from.z).length() / (speed * cos(angle))
	if velocity.y > -0.3: # Still rising is a wild one.
		return Vector2.INF
	var off := bounce(velocity, backspin(way), Vector3.BACK, GymHoop.BOARD_SPRING, GymHoop.BOARD_GRIP)[0]
	var fall := (off.y + sqrt(off.y * off.y + 2.0 * GRAVITY * spot.y)) / GRAVITY
	return Vector2(spot.x + off.x * fall, spot.z + off.z * fall)
