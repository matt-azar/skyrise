class_name PierBumpersRink
extends RefCounted
## How the bumper cars move and bounce, seen from above: x is east and y is south,
## from the middle of the floor. Each car is a capsule, two circles joined together.
## Nothing here is drawn, so it can be tested by itself.

## A car hit another, or the curb when `b` is -1. `by_a` and `by_b` say who drove into whom.
signal bumped(a: int, b: int, speed: float, at: Vector2, by_a: bool, by_b: bool)

const HALF := Vector2(6.08, 2.93) # The floor inside the curb.
const CORNER := 1.0 # Rounded, so nobody gets stuck in one.
const RADIUS := 0.53
const REACH := 0.27 # From a car's middle to each circle's.
const TOP := 2.8 # Meters a second.
const BACKWARD := 1.7
const ACCELERATION := 3.2
const COASTING := 1.5
const TURNING := 2.3 # Radians a second.
const INERTIA := 0.2
const BOUNCE := 0.82
const CURB_BOUNCE := 0.6
const STEP := 1.0 / 110.0
const DRIVEN := 0.6 # Slower than this toward somebody isn't driving into them.

var cars: Array[Car] = []


class Car:
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	## As a node's rotation about y: 0 faces north.
	var yaw := 0.0
	var spin := 0.0
	## What the driver wants, from -1 to 1. Right is positive.
	var throttle := 0.0
	var steer := 0.0
	## How little the wheels grip after a hit, from 0 to 1.
	var loose := 0.0
	var top := TOP
	var backward := BACKWARD
	var pull := ACCELERATION
	var turning := TURNING

	func ahead() -> Vector2:
		return Vector2(-sin(yaw), -cos(yaw))

	func aside() -> Vector2:
		return Vector2(cos(yaw), -sin(yaw))

	## How fast a point of the car moves, `from` its middle.
	func speed_of(from: Vector2) -> Vector2:
		return speed + spin * Vector2(from.y, -from.x)

	func push(by: Vector2, from: Vector2) -> void:
		speed += by
		spin += by.dot(Vector2(from.y, -from.x)) / INERTIA


func add(at: Vector2, yaw: float) -> Car:
	var car := Car.new()
	car.at = at
	car.yaw = yaw
	cars.append(car)
	return car


## Makes a car quicker than the others, so it can keep out of their way.
func tune(car: Car) -> void:
	car.top = TOP * 1.25
	car.backward = TOP
	car.pull = ACCELERATION * 2.0
	car.turning = TURNING * 1.5


func is_still() -> bool:
	for car: Car in cars:
		if car.speed.length() > 0.02 or absf(car.spin) > 0.02:
			return false
	return true


func advance(delta: float) -> void:
	var steps := ceili(delta / STEP)
	for i: int in steps:
		for car: Car in cars:
			_drive(car, delta / steps)
		for turn: int in 2:
			_collide()


func _drive(car: Car, dt: float) -> void:
	var ahead := car.ahead()
	var aside := car.aside()
	var along := car.speed.dot(ahead)
	var slide := car.speed.dot(aside)
	car.loose = maxf(car.loose - dt * 1.7, 0.0)
	var wanted := car.throttle * (car.top if car.throttle > 0.0 else car.backward)
	var gain := COASTING if car.throttle == 0.0 else car.pull * (1.0 - 0.6 * car.loose)
	along = move_toward(along, wanted, gain * dt)
	slide *= exp(-lerpf(7.0, 1.3, car.loose) * dt)
	car.speed = ahead * along + aside * slide
	# The wheel turns under the nose, so a car can swing round almost on the spot.
	var moving := clampf(absf(along) / 1.2, 0.0, 1.0)
	var working := 1.0 if car.throttle != 0.0 else moving
	var turn := -car.steer * car.turning * (0.55 + 0.45 * moving) * working * (-1.0 if car.throttle < 0.0 or (car.throttle == 0.0 and along < 0.0) else 1.0)
	car.spin = lerpf(car.spin, turn, 1.0 - exp(-lerpf(9.0, 1.4, car.loose) * dt))
	car.at += car.speed * dt
	car.yaw = wrapf(car.yaw + car.spin * dt, -PI, PI)


func _collide() -> void:
	for i: int in cars.size():
		for j: int in range(i + 1, cars.size()):
			if cars[i].at.distance_squared_to(cars[j].at) < pow(2.0 * (RADIUS + REACH), 2):
				_meet(i, j)
	for i: int in cars.size():
		for side: float in [REACH, -REACH]:
			_curb(i, cars[i].ahead() * side)


func _meet(i: int, j: int) -> void:
	var a := cars[i]
	var b := cars[j]
	var reach_a := a.ahead() * REACH
	var reach_b := b.ahead() * REACH
	var near := Geometry2D.get_closest_points_between_segments(a.at - reach_a, a.at + reach_a, b.at - reach_b, b.at + reach_b)
	var gap := near[1] - near[0]
	var away := gap.length()
	if away >= 2.0 * RADIUS:
		return
	var normal := gap / away if away > 0.0001 else a.ahead()
	var overlap := normal * (2.0 * RADIUS - away) * 0.5
	a.at -= overlap
	b.at += overlap
	var point := (near[0] + near[1]) / 2.0
	var from_a := point - a.at
	var from_b := point - b.at
	var closing := a.speed_of(from_a) - b.speed_of(from_b)
	var hard := closing.dot(normal)
	if hard <= 0.0:
		return
	var by_a := a.speed.dot(normal) > DRIVEN
	var by_b := -b.speed.dot(normal) > DRIVEN
	var give := 2.0 + (pow(from_a.cross(normal), 2) + pow(from_b.cross(normal), 2)) / INERTIA
	var push := normal * hard * (1.0 + (BOUNCE if hard > 0.3 else 0.0)) / give
	var rub := closing - normal * hard
	push += rub.limit_length(hard * 0.3) / give
	a.push(-push, from_a)
	b.push(push, from_b)
	a.loose = clampf(a.loose + hard * 0.4, 0.0, 1.0)
	b.loose = clampf(b.loose + hard * 0.4, 0.0, 1.0)
	if hard > 0.35:
		bumped.emit(i, j, hard, point, by_a, by_b)


func _curb(i: int, circle: Vector2) -> void:
	var car := cars[i]
	var place := car.at + circle
	var out := place.abs() - (HALF - Vector2.ONE * CORNER)
	var normal := Vector2.ZERO
	var depth := 0.0
	if out.x > 0.0 and out.y > 0.0:
		normal = out.normalized() * place.sign()
		depth = out.length() - CORNER + RADIUS
	elif out.x > out.y:
		normal = Vector2(signf(place.x), 0)
		depth = out.x - CORNER + RADIUS
	else:
		normal = Vector2(0, signf(place.y))
		depth = out.y - CORNER + RADIUS
	if depth <= 0.0:
		return
	car.at -= normal * depth
	var from := circle + normal * RADIUS
	var closing := car.speed_of(from)
	var hard := closing.dot(normal)
	if hard <= 0.0:
		return
	var give := 1.0 + pow(from.cross(normal), 2) / INERTIA
	var push := -normal * hard * (1.0 + (CURB_BOUNCE if hard > 0.3 else 0.0)) / give
	push -= (closing - normal * hard).limit_length(hard * 0.2) / give
	car.push(push, from)
	car.loose = clampf(car.loose + hard * 0.3, 0.0, 1.0)
	if hard > 0.35:
		bumped.emit(i, -1, hard, place + normal * RADIUS, false, false)
