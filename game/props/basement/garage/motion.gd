class_name GarageMotion
extends RefCounted
## How a garage car moves: two axles, tires that let go, soft springs, and an
## automatic that shifts for itself. The car faces +Z; +X is its left.
##
## Slow driving follows the steering exactly. Faster, each axle has only so much
## grip, so a car can push wide or swing its tail on the dusty concrete.

const GRAVITY := 9.8
const HOLD := 0.35 # Below this speed, in m/s, a car that nobody drives stays put.
const REVERSE_AFTER := 0.18
const DROP := 0.45 # A step down that no wheel may take.
const SHIFTS: Array[float] = [2.6, 1.55, 1.0]

## Pull (m/s²), top speed (m/s), grip, how far the wheels turn (radians), braking,
## how softly it is sprung, and how much more grip the back has than the front.
const HANDLING: Dictionary[String, Array] = {
	"coupe": [5.0, 27.0, 0.86, 0.60, 8.0, 1.0, 1.02],
	"boxy": [3.3, 21.0, 0.74, 0.60, 6.6, 1.7, 1.12],
	"taxi": [3.5, 21.0, 0.74, 0.66, 6.8, 1.6, 1.10],
	"fins": [3.3, 21.0, 0.68, 0.58, 6.0, 2.0, 1.08],
	"wagon": [3.1, 20.0, 0.72, 0.58, 6.4, 1.7, 1.12],
	"pickup": [3.4, 19.0, 0.72, 0.62, 6.4, 1.4, 0.95],
	"van": [2.7, 18.0, 0.70, 0.68, 6.2, 1.8, 1.10],
	"pico": [3.6, 18.0, 0.84, 0.70, 7.6, 0.9, 1.14],
	"star57": [2.2, 4.4, 0.80, 0.90, 5.0, 2.0, 1.10], # Never leaves the diner's parking lot.
}

## A place that wants cars to crawl may set this, in m/s. 0 leaves it to the model.
var top_speed := 0.0
var speed := 0.0 # Forward, m/s.
var drift := 0.0 # To the left, m/s.
var turning := 0.0 # Yaw rate, rad/s.
var steer := 0.0
var throttle := 0.0
var braking := false
var gear := 1
var rpm := 720.0
var slip := 0.0 # How much the tires are complaining, from 0.
var scraping := 0.0
var rolled := 0.0
var lean := Vector2.ZERO # Pitch and roll on the springs.
var heave := 0.0

var _car: GarageCar
var _spec: Dictionary
var _feel: Array
var _base := 2.8
var _reversing := 0.0
var _leaning := Vector2.ZERO
var _heaving := 0.0
var _push := Vector2.ZERO # Acceleration forward and to the left, for the springs.
var _shift := 0.0
var _trail: Array[Vector3] = []
var _through: Array[RID] = [] # Loose things that fly off instead of stopping it.


func setup(car: GarageCar, spec: Dictionary, model: String) -> void:
	_car = car
	_spec = spec
	_feel = HANDLING[model]
	_base = float(spec.wheels[1][1]) - float(spec.wheels[0][1])
	halt()
	_trail = [car.global_position]
	_through = GarageLoose.everything(car)


func halt() -> void:
	speed = 0.0
	drift = 0.0
	turning = 0.0
	steer = 0.0
	throttle = 0.0
	braking = false
	gear = 1
	rpm = 720.0
	slip = 0.0
	scraping = 0.0
	lean = Vector2.ZERO
	heave = 0.0
	_leaning = Vector2.ZERO
	_heaving = 0.0
	_push = Vector2.ZERO


func step(delta: float, driver: GarageDriver, running: bool) -> void:
	var stick := driver.wheel()
	if top_speed > 0.0 and not stick.is_zero_approx(): # Full lock with a foot on the pedal, in a tight lot.
		var way := stick.normalized().abs()
		stick /= maxf(way.x, way.y)
	var handbrake := driver.handbrake()
	_steer(stick.x, delta)
	var pedal := -stick.y # Forward is up.
	var brake := 0.0
	throttle = 0.0
	if pedal > 0.02:
		_reversing = 0.0
		if speed < -0.4:
			brake = pedal
		else:
			throttle = pedal
			gear = maxi(gear, 1)
	elif pedal < -0.02:
		if speed > 0.4:
			brake = -pedal
			_reversing = 0.0
		else:
			_reversing += delta
			if _reversing > REVERSE_AFTER:
				gear = -1
				throttle = pedal
			else:
				brake = 1.0
	if not running:
		throttle = 0.0
	if driver.stopping:
		throttle = 0.0
		brake = 1.0
	braking = brake > 0.0
	var slope := asin(clampf(_car.global_basis.z.y, -1.0, 1.0))
	var forward := _pull() - signf(speed) * brake * float(_feel[4]) - signf(speed) * (0.35 + 0.012 * speed * speed)
	if handbrake:
		forward -= signf(speed) * 3.6
	if is_zero_approx(throttle) and running and not braking:
		forward -= signf(speed) * 0.7 # The engine holds it back.
	var before := Vector2(speed, drift)
	forward -= GRAVITY * sin(slope)
	var idle := is_zero_approx(throttle) or handbrake
	if idle and absf(speed) < HOLD and absf(drift) < HOLD:
		speed = 0.0
		forward = 0.0
	var next := speed + forward * delta
	if (braking or handbrake) and signf(next) != signf(speed) and is_zero_approx(throttle):
		next = 0.0
	speed = clampf(next, -top_speed * 0.6, top_speed) if top_speed > 0.0 else next
	_tires(delta, throttle, brake, handbrake)
	_push = (Vector2(speed, drift) - before) / delta + Vector2(0.0, speed * turning)
	_move(delta)
	rolled = wrapf(rolled + speed * delta / float(_spec.radius) * (0.0 if handbrake and absf(speed) > 1.0 else 1.0), -PI, PI)
	_turn_over(delta, running)
	if _trail[-1].distance_to(_car.global_position) > 0.8:
		_trail.append(_car.global_position)
		if _trail.size() > 24:
			_trail.remove_at(0)


func _steer(wanted: float, delta: float) -> void:
	# The faster it goes, the less the wheels are turned, as a driver would.
	var most: float = lerpf(_feel[3], 0.17, smoothstep(2.0, 17.0, absf(speed)))
	var target := -wanted * most
	# A little help catching a slide.
	if absf(speed) > 5.0:
		target += clampf(-atan2(drift - turning * _base * 0.5, absf(speed)) * -0.45, -0.22, 0.22)
	var rate := 1.5 if absf(target) > absf(steer) else 2.6
	steer = move_toward(steer, target, rate * delta * lerpf(1.0, 0.75, smoothstep(4.0, 16.0, absf(speed))))


func _pull() -> float:
	if throttle < 0.0:
		return -float(_feel[0]) * 0.6 * -throttle * clampf(1.0 - absf(speed) / 6.5, 0.0, 1.0)
	return float(_feel[0]) * throttle * clampf(1.0 - pow(maxf(speed, 0.0) / float(_feel[1]), 1.6), 0.0, 1.0)


## Turns steering into turning. `front` and `rear` are how sideways each axle slides.
func _tires(delta: float, pulling: float, brake: float, handbrake: bool) -> void:
	var fast := absf(speed)
	var calm := speed * tan(steer) / _base # Exactly where the wheels point.
	var half := _base / 2.0
	var grip: float = float(_feel[2]) * GRAVITY
	var hold := smoothstep(2.0, 4.5, fast)
	if handbrake and fast > 1.5:
		hold = 1.0
	if hold <= 0.0:
		turning = lerpf(turning, calm, 1.0 - exp(-18.0 * delta))
		drift = lerpf(drift, turning * half, 1.0 - exp(-18.0 * delta))
		slip = 0.0
		return
	var way := signf(speed)
	var worst := 0.0
	for i: int in 2: # Two small steps keep the tires steady.
		var small := delta / 2.0
		var front := atan2(drift + turning * half, maxf(fast, 1.5)) - steer * way
		var rear := atan2(drift - turning * half, maxf(fast, 1.5))
		var front_grip := grip * sqrt(maxf(1.0 - pow(brake * 0.75, 2.0), 0.1))
		var rear_grip := grip * float(_feel[6]) * sqrt(maxf(1.0 - pow(maxf(absf(pulling) * float(_feel[0]) / 7.0, brake * 0.6), 2.0), 0.1))
		if handbrake:
			rear_grip *= 0.34
		var front_push := -front_grip * _bite(front) * 0.5
		var rear_push := -rear_grip * _bite(rear) * 0.5
		drift += (front_push + rear_push - speed * turning) * small
		turning += (front_push - rear_push) * half / (half * half * 1.15) * small
		worst = maxf(worst, maxf(absf(front) * fast / 4.0, absf(rear) * fast / 3.0))
	slip = clampf((worst - 0.12) * 2.6, 0.0, 1.0) if fast > 2.0 else 0.0
	if handbrake and fast > 1.5:
		slip = maxf(slip, 0.7)
	if hold < 1.0:
		var ease_in := (1.0 - hold) * (1.0 - exp(-18.0 * delta))
		turning = lerpf(turning, calm, ease_in)
		drift = lerpf(drift, calm * half, ease_in)


## Grip against slide angle: rises quickly, peaks, and falls off a little.
static func _bite(angle: float) -> float:
	return sin(1.45 * atan(9.0 * angle))


func _move(delta: float) -> void:
	var facing := Vector3(_car.global_basis.z.x, 0, _car.global_basis.z.z).normalized()
	var left := Vector3(facing.z, 0, -facing.x)
	var yaw := atan2(facing.x, facing.z)
	var motion := (facing * speed + left * drift) * delta
	var tilt := _car.global_basis.z.y
	motion.y = tilt * speed * delta
	var start := _car.global_transform
	var turned := Transform3D(Basis(Vector3.UP, wrapf(yaw + turning * delta, -PI, PI)) * (Basis(Vector3.UP, yaw).inverse() * start.basis), start.origin)
	# Where the body may go. This also lifts it out of anything the turn put it into.
	var ask := PhysicsTestMotionParameters3D.new()
	ask.from = turned
	ask.motion = motion
	ask.margin = 0.02
	ask.max_collisions = 6
	ask.recovery_as_collision = true
	ask.exclude_bodies = _through
	var answer := PhysicsTestMotionResult3D.new()
	scraping = 0.0
	var moved := motion
	if PhysicsServer3D.body_test_motion(_car.get_rid(), ask, answer):
		moved = answer.get_travel()
		var hit := false
		for i: int in answer.get_collision_count():
			var normal := answer.get_collision_normal(i)
			if absf(normal.y) > 0.6:
				continue
			hit = true
			_knock(Vector3(normal.x, 0, normal.z).normalized(), answer.get_collision_point(i) - turned.origin, answer.get_collision_point(i), facing, left)
		if hit:
			# Slide along with what is left of the step.
			var rest := answer.get_remainder()
			for i: int in answer.get_collision_count():
				var normal := answer.get_collision_normal(i)
				rest -= normal * minf(rest.dot(normal), 0.0)
			rest.y = 0.0
			ask.from = turned.translated(moved)
			ask.motion = rest
			PhysicsServer3D.body_test_motion(_car.get_rid(), ask, answer)
			moved += answer.get_travel()
		moved = moved.limit_length(motion.length() + 0.08)
	var landed := _on_ground(turned.translated(moved))
	if landed == Transform3D.IDENTITY: # Over an edge. Stay.
		_car.bumped(absf(speed) * 0.5, start.origin)
		speed *= -0.15
		drift = 0.0
		turning = 0.0
		return
	_car.global_transform = landed


## Loses the speed that went into a wall, and turns the car away from it.
func _knock(normal: Vector3, arm: Vector3, point: Vector3, facing: Vector3, left: Vector3) -> void:
	var velocity := facing * speed + left * drift + Vector3.UP.cross(arm) * turning
	var into := velocity.dot(normal)
	if into > -0.02:
		return
	var lever := arm.cross(normal).y
	var spin := 1.0 / (_base * _base * 0.35)
	var push := -into * 1.18 / (1.0 + lever * lever * spin)
	var change := normal * push
	speed += change.dot(facing)
	drift += change.dot(left)
	turning += lever * push * spin
	var along := velocity - normal * into
	scraping = maxf(scraping, clampf(along.length() / 9.0, 0.0, 1.0))
	speed -= signf(speed) * minf(absf(speed), absf(into) * 0.12 + 0.02)
	_car.bumped(-into, point)


## Sets the car down on its four wheels. Returns nothing at all if one of them
## would hang over a drop.
func _on_ground(at: Transform3D) -> Transform3D:
	var space := _car.get_world_3d().direct_space_state
	var ignored: Array[RID] = [_car.get_rid()]
	ignored.append_array(_through)
	var driver := _car.driver.player
	if driver != null:
		ignored.append(driver.get_rid())
	var facing := Vector3(at.basis.z.x, 0, at.basis.z.z).normalized()
	var left := Vector3(facing.z, 0, -facing.x)
	var tilt := at.basis.z.y / maxf(Vector2(at.basis.z.x, at.basis.z.z).length(), 0.1)
	var heights: Array[float] = []
	for i: int in 4:
		var spot: Array = _spec.wheels[i / 2]
		var side := 1.0 if i % 2 == 0 else -1.0
		var under := at.origin + facing * float(spot[1]) + left * side * float(spot[0])
		under.y = at.origin.y + tilt * float(spot[1])
		var ray := PhysicsRayQueryParameters3D.create(under + Vector3.UP * 0.6, under + Vector3.DOWN * DROP, 1, ignored)
		var hit := space.intersect_ray(ray)
		if hit.is_empty(): # A ray can pass exactly between two pieces of floor.
			ray.from += Vector3(0.03, 0, 0.03)
			ray.to += Vector3(0.03, 0, 0.03)
			hit = space.intersect_ray(ray)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
			return Transform3D.IDENTITY
		heights.append((hit.position as Vector3).y)
	var back := (heights[0] + heights[1]) / 2.0
	var front := (heights[2] + heights[3]) / 2.0
	var across := ((heights[0] + heights[2]) - (heights[1] + heights[3])) / 2.0
	var wide := float(_spec.wheels[0][0]) + float(_spec.wheels[1][0])
	var z := (facing * _base + Vector3.UP * (front - back)).normalized()
	var x := (left * wide + Vector3.UP * across).normalized()
	x = (x - z * x.dot(z)).normalized()
	var middle := lerpf(back, front, -float(_spec.wheels[0][1]) / _base)
	return Transform3D(Basis(x, z.cross(x), z), Vector3(at.origin.x, middle, at.origin.z))


func _turn_over(delta: float, running: bool) -> void:
	if not running:
		rpm = move_toward(rpm, 0.0, 1800.0 * delta)
		return
	_shift = maxf(_shift - delta, 0.0)
	var wheel := absf(speed) / float(_spec.radius) * 60.0 / TAU
	if gear < 0:
		if speed > 0.4:
			gear = 1
	elif _shift <= 0.0:
		var up := lerpf(2300.0, 4300.0, absf(throttle))
		var now: float = wheel * 3.4 * SHIFTS[gear - 1]
		if now > up and gear < 3:
			gear += 1
			_shift = 0.7
		elif gear > 1 and wheel * 3.4 * SHIFTS[gear - 2] < up * 0.55:
			gear -= 1
			_shift = 0.5
	var ratio: float = 2.6 if gear < 0 else SHIFTS[gear - 1]
	var turning_with := wheel * 3.4 * ratio
	# Between the engine and the wheels is oil, which slips when it pulls away.
	var wanted := maxf(720.0 + absf(throttle) * 1500.0 * clampf(1.0 - absf(speed) / 9.0, 0.1, 1.0), turning_with * (1.0 + 0.10 * absf(throttle)))
	rpm = lerpf(rpm, wanted, 1.0 - exp(-(9.0 if wanted > rpm else 5.0) * delta))


## Rocks the body on its springs. Called once a frame.
func sway(delta: float) -> void:
	var soft: float = _feel[5]
	var goal := Vector2(-_push.x * 0.0052, _push.y * 0.0085) * soft
	goal = goal.limit_length(0.085)
	var stiff := 95.0 / soft
	_leaning += ((goal - lean) * stiff - _leaning * 9.0) * minf(delta, 0.033)
	lean += _leaning * minf(delta, 0.033)
	_heaving += (-heave * 130.0 / soft - _heaving * 9.0 - absf(_push.x) * 0.02) * minf(delta, 0.033)
	heave += _heaving * minf(delta, 0.033)


func trail_behind(distance: float, from: Vector3) -> Vector3:
	for i: int in range(_trail.size() - 1, -1, -1):
		if _trail[i].distance_to(from) >= distance:
			return _trail[i] + Vector3.UP * 0.02
	return from + Vector3.UP * 0.02
