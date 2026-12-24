class_name MoonRoverMotion
extends RefCounted
## How the rover moves: one body on four soft springs, a sixth of the weight, and dust
## that only holds so much. Four small steps for each of the game's.
##
## The body faces +Z and +X is its left. `at` is its middle of mass. Wheels follow the ground's
## heights and go over small rocks. Everything else that is solid is met by the body's own shape.

const GRAVITY := MoonBase.GRAVITY
const HEAVY := Vector3(0, 0.55, 0) # The middle of mass, from the prop's origin.
const RADIUS := 0.41
const WHEELS: Array[Vector3] = [Vector3(0.92, 0, 1.15), Vector3(-0.92, 0, 1.15), Vector3(0.92, 0, -1.15), Vector3(-0.92, 0, -1.15)]
const LONG := 2.3 # From axle to axle.
const SAG := 0.09 # How far each spring gives under the rover's own weight.
const TRAVEL := 0.3
const CLING := 1.0 # Held down this much more while a wheel touches, so not every pebble throws her. In the air there is only the Moon.
const STIFF := (GRAVITY + CLING) / 4.0 / SAG
const TOP := 9.4
const TOP_BACK := 4.0
const PULL := 3.1
const BRAKE := 3.4
const GRIP := 1.85 # More than dust has, or she would be no fun.
const TURN := 0.44 # How far the wheels turn, front and back.
const LIFT := 0.55 # Side forces act this much of the way up to the middle, so she leans and doesn't fall over.
const LIMIT := 277.0
const STEPS := 4
const INERTIA := Vector3(1.0, 1.15, 0.5)
## Corners that touch the ground when wheels don't: the frame, and the seats' backs.
const CORNERS: Array[Vector3] = [Vector3(0.9, 0.36, 1.5), Vector3(-0.9, 0.36, 1.5), Vector3(0.9, 0.36, -1.5), Vector3(-0.9, 0.36, -1.5),
	Vector3(0.7, 1.35, 0.6), Vector3(-0.7, 1.35, 0.6), Vector3(0.7, 1.35, -0.7), Vector3(-0.7, 1.35, -0.7)]

var at := Vector3.ZERO
var turned := Basis.IDENTITY
var velocity := Vector3.ZERO
var spin := Vector3.ZERO
var speed := 0.0 ## Forward.
var steer := 0.0
var pedal := 0.0
var braking := false
var squeeze: Array[float] = [SAG, SAG, SAG, SAG] ## How far each spring is pushed in.
var load_on: Array[float] = [0.0, 0.0, 0.0, 0.0]
var touching: Array[bool] = [true, true, true, true]
var whirl: Array[float] = [0.0, 0.0, 0.0, 0.0] ## Speed of each wheel's rim.
var rolled: Array[float] = [0.0, 0.0, 0.0, 0.0]
var slip := 0.0
var push := Vector3.ZERO ## Acceleration felt in the seat.
var air_time := 0.0
var at_limit := false
var struck := 0.0 ## The hardest knock of this step, in m/s.
var struck_at := Vector3.ZERO
var landed := 0.0 ## Set for one step on coming down: seconds in the air.
var fell := 0.0 ## And how fast.
var took_off := Vector3.ZERO
var leapt := 0.0 ## Meters covered by the last leap.

var _body: PhysicsBody3D
var _ground: MoonGround
var _skip: Array[RID] = []
var _rocks: Array[Vector3] = []
var _rocks_at := Vector3.INF
var _tipped := 0.0
var _held := 0.0 # Seconds without getting anywhere.
var _held_at := Vector3.ZERO
var _below := Vector3.UP # How the ground lies where she will come down.
var _drift := 0.0 # How far her nose is off her way, in the air.
var _ask := PhysicsTestMotionParameters3D.new()
var _answer := PhysicsTestMotionResult3D.new()


func setup(body: PhysicsBody3D, ground: MoonGround, player: Player) -> void:
	_body = body
	_ground = ground
	_skip = []
	if ground != null:
		_skip.append((ground.get_node(^"Ground") as CollisionObject3D).get_rid())
	if player != null:
		_skip.append(player.get_rid())
	take(body.global_transform)


## Starts from rest where the prop stands.
func take(place: Transform3D) -> void:
	turned = place.basis.orthonormalized()
	at = place.origin + turned * HEAVY
	velocity = Vector3.ZERO
	spin = Vector3.ZERO
	speed = 0.0
	steer = 0.0
	pedal = 0.0
	slip = 0.0
	push = Vector3.ZERO
	air_time = 0.0
	landed = 0.0
	_tipped = 0.0
	braking = false
	for i: int in 4:
		squeeze[i] = SAG
		touching[i] = true
		whirl[i] = 0.0


func place() -> Transform3D:
	return Transform3D(turned, at - turned * HEAVY)


func is_at_rest() -> bool:
	return velocity.length() < 0.3 and spin.length() < 0.3 and touching.count(true) >= 3


func is_flying() -> bool:
	return air_time > 0.12


## Standing on four wheels at a point, facing a way.
static func parked(where: Vector3, yaw: float) -> Transform3D:
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var left := Vector3(forward.z, 0, -forward.x)
	var high: Array[float] = []
	for wheel: Vector3 in WHEELS:
		high.append(MoonGround.height(where + left * wheel.x + forward * wheel.z))
	var front := (high[0] + high[1]) / 2.0
	var back := (high[2] + high[3]) / 2.0
	var z := (forward * LONG + Vector3.UP * (front - back)).normalized()
	var x := (left * WHEELS[0].x * 2.0 + Vector3.UP * (high[0] + high[2] - high[1] - high[3]) / 2.0).normalized()
	x = (x - z * x.dot(z)).normalized()
	return Transform3D(Basis(x, z.cross(x), z), Vector3(where.x, (front + back) / 2.0, where.z))


func step(delta: float, stick: Vector2, brake: bool) -> void:
	struck = 0.0
	landed = 0.0
	pedal = -stick.y
	var before := velocity
	_look_for_rocks()
	_steer(-stick.x, delta)
	var planes: Array[Vector3] = [] # The ground under each wheel, as a flat piece: slopes in x and z, and height.
	var spots: Array[Vector3] = []
	var now := place()
	for wheel: Vector3 in WHEELS:
		var spot := now * wheel
		spots.append(spot)
		planes.append(_plane(spot))
	var lows: Array[float] = []
	for corner: Vector3 in CORNERS:
		lows.append(MoonGround.height(now * corner))
	if touching.count(true) == 0:
		_look_ahead()
	var from := at
	var small := delta / STEPS
	for i: int in STEPS:
		_small_step(small, brake, planes, spots, lows)
	_hold_back(delta)
	_go(from, at - from)
	_upright(delta)
	_get_free(delta)
	_count_air(delta)
	speed = velocity.dot(turned.z)
	push = push.lerp((velocity - before) / delta + Vector3.UP * GRAVITY, 0.35)
	for i: int in 4:
		rolled[i] = wrapf(rolled[i] + whirl[i] / RADIUS * delta, -PI, PI)


func _steer(wanted: float, delta: float) -> void:
	# The faster she goes the less the wheels turn, or she would only slide.
	var most := minf(TURN, atan(LONG * 4.7 / (2.0 * maxf(speed * speed, 0.5))))
	var rate := 1.5 if absf(wanted) > 0.05 else 2.4
	steer = move_toward(steer, wanted * most, rate * delta)


## Which way a wheel is turned. The back ones turn against the front, less at speed.
func angle_of(wheel: int) -> float:
	return steer if wheel < 2 else -steer * lerpf(1.0, 0.55, smoothstep(3.0, 9.0, absf(speed)))


func _small_step(delta: float, brake: bool, planes: Array[Vector3], spots: Array[Vector3], lows: Array[float]) -> void:
	var force := Vector3.DOWN * (GRAVITY + (CLING if touching.count(true) > 0 else 0.0))
	var twist := Vector3.ZERO
	var up := turned.y
	var here := place()
	braking = brake or (pedal * speed < 0.0 and absf(speed) > 0.5 and absf(pedal) > 0.05)
	slip = 0.0
	for i: int in 4:
		var hub := here * (WHEELS[i] + Vector3(0, RADIUS - SAG, 0)) # With the spring let out.
		var plane := planes[i]
		var normal := Vector3(-plane.x, 1.0, -plane.y).normalized()
		var ground := plane.z + (hub.x - spots[i].x) * plane.x + (hub.z - spots[i].z) * plane.y
		var give := (ground + RADIUS / maxf(normal.y, 0.6) - hub.y) / maxf(up.dot(Vector3.UP), 0.5)
		var facing := turned.z.rotated(up, angle_of(i))
		touching[i] = give > 0.0 and up.y > 0.25
		if not touching[i]:
			squeeze[i] = move_toward(squeeze[i], 0.0, delta * 1.6)
			load_on[i] = 0.0
			var free := pedal * TOP if not brake else 0.0
			whirl[i] = move_toward(whirl[i], free, delta * (9.0 if absf(pedal) > 0.05 or brake else 0.6))
			continue
		squeeze[i] = minf(give, TRAVEL)
		var foot := hub - normal * (RADIUS - 0.02) + up * minf(give, TRAVEL)
		var arm := foot - at
		var moving := velocity + spin.cross(arm)
		var into := -moving.dot(normal)
		var hold := STIFF * give + (2.1 if into < 0.0 else 0.95) * into + 85.0 * maxf(give - TRAVEL * 0.72, 0.0)
		hold = clampf(hold, 0.0, 7.0)
		load_on[i] = hold
		force += normal * hold
		twist += arm.cross(normal * hold)
		# Along the ground.
		facing = (facing - normal * facing.dot(normal)).normalized()
		var side := normal.cross(facing)
		var along := moving.dot(facing)
		var across := moving.dot(side)
		var pull := 0.0
		if brake:
			pull = -signf(along) * minf(absf(along) * 14.0, BRAKE / 4.0)
		elif pedal * along < 0.0 and absf(along) > 0.4:
			pull = signf(pedal) * absf(pedal) * BRAKE / 4.0
		elif absf(pedal) > 0.05:
			var top := TOP if pedal > 0.0 else TOP_BACK
			pull = pedal * PULL / 4.0 * clampf(1.0 - pow(absf(along) / top, 4.0), -0.4, 1.0)
		else:
			pull = -signf(along) * minf(absf(along) * 10.0, 0.13 + absf(along) * 0.01)
		var grip := GRIP * minf(hold, 1.6)
		var sideways := -across * 9.0
		var side_grip := grip * (0.35 if brake and absf(speed) > 2.0 and i > 1 else 1.0) # Braking, the back lets go first.
		if absf(sideways) > side_grip:
			slip = maxf(slip, clampf((absf(sideways) - side_grip) / 6.0 + absf(across) * 0.2, 0.0, 1.0))
			sideways = signf(sideways) * side_grip * 0.9
		var wanted := Vector2(clampf(pull, -grip, grip), sideways) # Sliding doesn't stop her pulling.
		var rub := facing * wanted.x + side * wanted.y
		force += rub
		twist += (arm - up * arm.dot(up) * LIFT).cross(rub)
		whirl[i] = lerpf(whirl[i], 0.0 if brake and absf(along) > 1.0 else along + pedal * slip * 3.0, 0.3)
	# The frame, when it gets that far.
	for i: int in CORNERS.size():
		var corner := here * CORNERS[i]
		var deep := lows[i] - corner.y
		if deep <= 0.0:
			continue
		var arm := corner - at
		var moving := velocity + spin.cross(arm)
		var hold := clampf(deep * 45.0 - moving.y * 5.0, 0.0, 18.0)
		var flat := Vector3(moving.x, 0, moving.z)
		var rub := -flat.limit_length(1.0) * minf(hold * 0.35, 3.0)
		force += Vector3.UP * hold + rub
		twist += arm.cross(Vector3.UP * hold + rub)
		if -moving.y > struck:
			struck = -moving.y
			struck_at = corner
	# Level with the ground below, gently in the air and hard once she is over too far.
	var ground_way := Vector3.UP
	for plane: Vector3 in planes:
		ground_way += Vector3(-plane.x, 1.0, -plane.y).normalized()
	var flying := touching.count(true) == 0
	ground_way = _below if flying else ground_way.normalized()
	var over := up.angle_to(ground_way)
	if flying or over > 0.5:
		var axis := up.cross(ground_way)
		if axis.length() < 0.01 and over > 1.0:
			axis = turned.z
		var strong := 1.1 if flying and over < 0.8 else 6.0
		twist += axis.normalized() * minf(over, 1.0) * strong
		var tumbling := spin - up * spin.dot(up)
		twist -= tumbling * (0.9 if strong < 2.0 else 2.6)
		if flying:
			twist += up * (steer * 0.8 + _drift * 0.7 - spin.dot(up) * 0.9)
	velocity += force * delta
	var inner := turned.transposed() * twist
	spin += turned * (inner / INERTIA) * delta
	spin = spin.limit_length(5.0)
	at += velocity * delta
	if spin.length() > 0.0001:
		turned = (Basis(spin.normalized(), spin.length() * delta) * turned).orthonormalized()


## Kindly, near the last of the flags.
func _hold_back(delta: float) -> void:
	var out := Vector3(at.x - MoonBase.middle.x, 0, at.z - MoonBase.middle.z)
	var past := out.length() - LIMIT
	at_limit = past > 0.0
	if not at_limit:
		return
	out = out.normalized()
	var going := velocity.dot(out)
	velocity -= out * (past * 0.9 + maxf(going, 0.0) * 2.4) * delta
	if past > 9.0:
		at -= out * (past - 9.0)
		velocity -= out * maxf(going, 0.0)


## Moves, and slides along whatever is in the way.
func _go(from: Vector3, way: Vector3) -> void:
	if _body == null:
		return
	_ask.from = Transform3D(turned, from - turned * HEAVY)
	_ask.motion = way
	_ask.margin = 0.02
	_ask.max_collisions = 5
	_ask.recovery_as_collision = true
	_ask.exclude_bodies = _skip
	if not PhysicsServer3D.body_test_motion(_body.get_rid(), _ask, _answer):
		return
	var moved := _answer.get_travel()
	var rest := _answer.get_remainder()
	for i: int in _answer.get_collision_count():
		var normal := _answer.get_collision_normal(i)
		var point := _answer.get_collision_point(i)
		rest -= normal * minf(rest.dot(normal), 0.0)
		var arm := point - from
		var into := (velocity + spin.cross(arm)).dot(normal)
		if into >= 0.0:
			continue
		var inner := (turned.transposed() * arm.cross(normal)) / INERTIA
		var hard := -into * 1.3 / (1.0 + (turned * inner).cross(arm).dot(normal))
		velocity += normal * hard
		spin += turned * inner * hard * 0.6
		if -into > struck:
			struck = -into
			struck_at = point
	_ask.from = Transform3D(turned, from + moved - turned * HEAVY)
	_ask.motion = rest
	if PhysicsServer3D.body_test_motion(_body.get_rid(), _ask, _answer):
		rest = _answer.get_travel()
	at = from + (moved + rest).limit_length(way.length() + 0.12)
	var lowest := MoonGround.height(at) + HEAVY.y * turned.y.y - 0.45
	if at.y < lowest: # Never pressed into the ground by what stands on it.
		at.y = lowest
		velocity.y = maxf(velocity.y, 0.0)


## On her side or back for two seconds, she is set on her wheels again.
func _upright(delta: float) -> void:
	_tipped = _tipped + delta if turned.y.y < 0.35 and velocity.length() < 1.5 else 0.0
	if _tipped < 1.6:
		return
	var yaw := atan2(turned.z.x, turned.z.z)
	var right := parked(at, yaw)
	take(right.translated(Vector3.UP * 0.35))


## Landed on top of something, or inside it, no wheel can help. After two seconds she is set on
## the nearest clear ground. A wall in front of her doesn't count: she can back away from that.
func _get_free(delta: float) -> void:
	if at.distance_to(_held_at) > 0.4:
		_held_at = at
		_held = 0.0
		return
	_held += delta
	if _held < 2.0:
		return
	_held = 0.0
	if touching.count(true) >= 3 and is_clear(place()):
		return
	var yaw := atan2(turned.z.x, turned.z.z)
	for ring: int in range(1, 13):
		for i: int in 12:
			var away := Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * ring * 0.6
			var spot := parked(at + away, yaw)
			if is_clear(spot):
				take(spot.translated(Vector3.UP * 0.1))
				return


## Whether the frame would stand there without being in anything solid.
func is_clear(spot: Transform3D) -> bool:
	var space := _body.get_world_3d().direct_space_state
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.collision_mask = 1
	ask.exclude = _skip + [_body.get_rid()]
	for owner_id: int in _body.get_shape_owners():
		for i: int in _body.shape_owner_get_shape_count(owner_id):
			ask.shape = _body.shape_owner_get_shape(owner_id, i)
			ask.transform = spot * _body.shape_owner_get_transform(owner_id).scaled_local(Vector3.ONE * 0.95)
			if not space.intersect_shape(ask, 1).is_empty():
				return false
	return true


func _count_air(delta: float) -> void:
	if touching.count(true) == 0:
		if air_time == 0.0:
			took_off = at
		air_time += delta
		fell = maxf(-velocity.y, 0.0)
	elif air_time > 0.0:
		landed = air_time
		leapt = Vector2(at.x - took_off.x, at.z - took_off.z).length()
		air_time = 0.0


## In the air she turns her wheels to where she will land, which a real one would not.
func _look_ahead() -> void:
	var high := maxf(at.y - HEAVY.y - MoonGround.height(at), 0.0)
	var left := (velocity.y + sqrt(velocity.y * velocity.y + 2.0 * GRAVITY * high)) / GRAVITY
	_below = MoonGround.normal(at + Vector3(velocity.x, 0, velocity.z) * minf(left, 5.0), 1.4)
	_drift = 0.0
	if Vector2(velocity.x, velocity.z).length() > 2.0:
		_drift = wrapf(atan2(velocity.x, velocity.z) - atan2(turned.z.x, turned.z.z), -PI, PI)
		if absf(_drift) > 1.4: # Backward, or as good as.
			_drift = 0.0


func _plane(spot: Vector3) -> Vector3:
	const NEAR := 0.55
	var east := _high(spot + Vector3.RIGHT * NEAR)
	var west := _high(spot - Vector3.RIGHT * NEAR)
	var south := _high(spot + Vector3.BACK * NEAR)
	var north := _high(spot - Vector3.BACK * NEAR)
	return Vector3((east - west) / (2.0 * NEAR), (south - north) / (2.0 * NEAR), (_high(spot) * 2.0 + east + west + south + north) / 6.0)


## The ground with the small rocks on it. Large ones stop the frame instead.
func _high(spot: Vector3) -> float:
	var high := MoonGround.height(spot)
	for rock: Vector3 in _rocks:
		var wide := rock.z * 0.7
		var away := Vector2(rock.x + MoonBase.middle.x - spot.x, rock.y + MoonBase.middle.z - spot.z).length() / wide
		if away < 1.0:
			high += (1.0 - away * away) * minf(rock.z * 0.28, 0.2)
	return high


func _look_for_rocks() -> void:
	if _ground == null or at.distance_squared_to(_rocks_at) < 9.0:
		return
	_rocks_at = at
	_rocks = _ground.rocks_near(at, 6.0)
