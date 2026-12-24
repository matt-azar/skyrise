class_name GymBall
extends Node3D
## A basketball that is nobody's: it flies, bounces, rolls to rest and then costs
## nothing. The world is felt with a sphere swept along its path, so it cannot pass
## through a wall however fast it goes, and the hoops do their own part.

signal landed ## The first touch of a floor after a throw.

const RADIUS := GymShot.RADIUS
const KEEP := 1 << 8 ## The layer of what stops balls and not people.
const NEAR_STEPS := 8 ## Steps in a tick beside a hoop, where 5 mm matter.
const ROLL_DRAG := 0.26
const GRAB := 0.19
const SOFT := &"gym_soft" ## Group of bodies that take the bounce out of a ball.

static var _mesh: SphereMesh

var court: GymCourt
var velocity := Vector3.ZERO
var spin := Vector3.ZERO
var resting := false ## On something level, rolling or still.
var kept := true ## Inside the court, where the nets hold it.
## Who threw it: "", "you", "visitor" or "machine".
var by := ""
var from := Vector3.ZERO ## Where the thrower's feet were.
var touched := false ## Has met the rim or the board since it was thrown.
var down := true ## Has met a floor since it was thrown.
var scored := false
var free := 1.0 ## Seconds since it left somebody's hands.
var still := 0.0 ## Seconds asleep.
var air := 1.0 ## How well it bounces. A flat one is about 0.6.
var handle: Interactable

var _look: MeshInstance3D
var _was := Vector3.ZERO
var _query := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _quiet := 0.0
var _slow := 0.0


## What a basketball looks like, with its middle at the origin.
static func look() -> MeshInstance3D:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = GymShot.RADIUS
		_mesh.height = GymShot.RADIUS * 2.0
		_mesh.radial_segments = 40
		_mesh.rings = 20
		_mesh.material = load("res://art/materials/gym_court_ball.tres") as Material
	var node := MeshInstance3D.new()
	node.mesh = _mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


func _init(home: GymCourt) -> void:
	court = home
	name = "Ball"
	_look = look()
	_look.basis = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0))
	add_child(_look)
	handle = Interactable.new()
	handle.prompt = "Pick up the ball"
	add_child(handle)
	var reach := CollisionShape3D.new()
	reach.shape = SphereShape3D.new()
	(reach.shape as SphereShape3D).radius = GRAB
	handle.add_child(reach)
	handle.used.connect(func(player: Player) -> void: court.take(self, player))
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	_query.shape = sphere


func _ready() -> void:
	_was = global_position
	sleep()


func is_awake() -> bool:
	return is_physics_processing()


## Lets go of the ball. `who` is written on the shot if it goes in.
func throw(at: Vector3, new_velocity: Vector3, new_spin: Vector3, who := "", feet := Vector3.INF) -> void:
	global_position = at
	_was = at
	velocity = new_velocity
	spin = new_spin
	by = who
	from = feet if feet.is_finite() else at
	touched = false
	scored = false
	down = false
	free = 0.0
	kept = court.holds(at)
	wake()


## Puts it down somewhere without a sound.
func rest_at(at: Vector3) -> void:
	throw(at, Vector3.ZERO, Vector3.ZERO)
	free = 1.0
	down = true
	resting = true
	sleep()


func wake() -> void:
	resting = false
	still = 0.0
	_slow = 0.0
	set_physics_process(true)
	set_process(true)


func sleep() -> void:
	velocity = Vector3.ZERO
	spin = Vector3.ZERO
	_was = global_position
	if _look != null:
		_look.position = Vector3.ZERO
	set_physics_process(false)
	set_process(false)


func _process(delta: float) -> void:
	_look.position = (_was - global_position) * (1.0 - Engine.get_physics_interpolation_fraction())
	if spin.length_squared() > 0.0001:
		_look.basis = (Basis(spin.normalized(), spin.length() * delta) * _look.basis).orthonormalized()


func _physics_process(delta: float) -> void:
	_was = global_position
	free += delta
	_quiet -= delta
	if not kept and court.holds(global_position):
		kept = true
	_query.collision_mask = 1 | (KEEP if kept else 0)
	_meet_others()
	if resting:
		_roll(delta)
		return
	var hoop := court.hoop_near(global_position)
	var steps := NEAR_STEPS if hoop != null else 1
	var step := delta / steps
	for i: int in steps:
		if hoop != null:
			hoop.meet(self, step)
		_fly(step)
		if resting:
			return
	if not kept:
		_float(delta)
	# A ball caught on something high is helped off it.
	_slow = _slow + delta if velocity.length() < 0.5 else 0.0
	if _slow > 0.6 or free > 25.0:
		_slow = 0.0
		free = 1.0
		velocity += (court.middle() - global_position).normalized() * 1.2 + Vector3.UP * 0.8


func _fly(seconds: float) -> void:
	var left := seconds
	for i: int in 4:
		var path := velocity * left + Vector3.DOWN * GymShot.GRAVITY * left * left / 2.0
		var space := get_world_3d().direct_space_state
		_query.transform.origin = global_position
		_query.motion = path
		var how_far := space.cast_motion(_query)
		if how_far.is_empty() or how_far[0] >= 1.0:
			global_position += path
			velocity.y -= GymShot.GRAVITY * left
			return
		global_position += path * how_far[0]
		velocity.y -= GymShot.GRAVITY * left * how_far[0]
		left *= 1.0 - how_far[0]
		_query.transform.origin = global_position + path.normalized() * 0.004
		_query.motion = Vector3.ZERO
		var hit := space.get_rest_info(_query)
		if hit.is_empty():
			global_position += path.normalized() * 0.001
			continue
		var normal: Vector3 = hit.normal
		var away: Vector3 = global_position - hit.point
		if away.length() > 0.02 and away.dot(normal) < 0.0: # From behind a thin face.
			normal = away.normalized()
		var deep := RADIUS - away.dot(normal)
		if deep > -0.01:
			global_position += normal * (deep + 0.0005)
		_strike(normal, instance_from_id(hit.collider_id) as Node)


func _strike(normal: Vector3, what: Node) -> void:
	var into := -velocity.dot(normal)
	if into <= 0.0:
		return
	var level := normal.y > 0.9
	var spring := (0.77 if level else 0.62) * air
	var sound := "bounce_%d" % (randi() % 4)
	if what is CollisionObject3D and (what as CollisionObject3D).collision_layer & KEEP:
		spring = 0.12
		sound = ""
	elif what != null and what.is_in_group(SOFT):
		spring = 0.4
		sound = "pad"
	elif not level:
		sound = "pad"
	if into < 0.28:
		spring = 0.0
	_apply(normal, spring, 0.6)
	if sound.begins_with("bounce") and air < 0.8:
		sound = "pad"
	if level and velocity.dot(normal) < 0.3:
		velocity -= normal * velocity.dot(normal)
		resting = true
	if not sound.is_empty():
		say(sound, into)
	if level and not down:
		down = true
		landed.emit()
		court.on_landed(self)


func _apply(normal: Vector3, spring: float, grip: float) -> void:
	var after := GymShot.bounce(velocity, spin, normal, spring, grip)
	velocity = after[0]
	spin = after[1]


## Hits something the ball knows by its shape: a hoop, another ball, a person.
func push(normal: Vector3, spring: float, grip: float) -> float:
	var into := -velocity.dot(normal)
	if into > 0.0:
		_apply(normal, spring if into > 0.25 else 0.1, grip)
	return maxf(into, 0.0)


func say(sound: String, into: float) -> void:
	if into < 0.45 or _quiet > 0.0:
		return
	_quiet = 0.045
	Sounds.play(court, "gym_court_" + sound, court.to_local(global_position), remap(clampf(into, 0.4, 7.0), 0.4, 7.0, -27.0, -1.0), randf_range(0.96, 1.04))


func _roll(delta: float) -> void:
	var speed := velocity.length()
	velocity = velocity.move_toward(Vector3.ZERO, (ROLL_DRAG + speed * 0.09) * delta)
	speed = velocity.length()
	spin = Vector3.UP.cross(velocity) / RADIUS
	var space := get_world_3d().direct_space_state
	_ray.from = global_position
	_ray.to = global_position + Vector3.DOWN * (RADIUS + 0.03)
	_ray.collision_mask = 1
	var ground := space.intersect_ray(_ray)
	if ground.is_empty() or (ground.normal as Vector3).y < 0.9:
		resting = false
		velocity += court.away_from_edges(global_position) * 0.02
		return
	global_position.y = ground.position.y + RADIUS + 0.001
	if speed < 0.045:
		sleep()
		return
	_query.transform.origin = global_position + Vector3.UP * 0.004
	_query.motion = velocity * delta
	var how_far := space.cast_motion(_query)
	if how_far.is_empty() or how_far[0] >= 1.0:
		global_position += velocity * delta
		return
	global_position += velocity * delta * how_far[0]
	_query.transform.origin += velocity * delta * how_far[0] + velocity.normalized() * 0.006
	_query.motion = Vector3.ZERO
	var hit := space.get_rest_info(_query)
	if hit.is_empty():
		return
	var normal := GymShot.flat(hit.normal)
	if normal == Vector3.ZERO:
		normal = -velocity.normalized()
	var into := push(normal, 0.5, 0.1)
	velocity.y = 0.0
	say("pad", into)


## Other balls, and the legs of whoever walks into it.
func _meet_others() -> void:
	for other: GymBall in court.balls:
		if other == self or not other.is_inside_tree():
			continue
		var apart := global_position - other.global_position
		var gap := apart.length()
		if gap > RADIUS * 2.0 or gap < 0.001:
			continue
		var normal := apart / gap
		var into := (other.velocity - velocity).dot(normal)
		global_position += normal * (RADIUS * 2.0 - gap) * 0.5
		if into > 0.02:
			if not other.is_awake():
				other.wake()
			velocity += normal * into * 0.86
			other.velocity -= normal * into * 0.86
			if resting:
				velocity.y = maxf(velocity.y, 0.0)
				resting = velocity.y < 0.3
			say("kick", into)
	var player := court.player
	if player == null or free < 0.35 or player.swimming:
		return
	var feet := player.global_position
	var at := global_position
	at.y = clampf(at.y, feet.y + Player.RADIUS, feet.y + Player.STAND_HEIGHT - Player.RADIUS)
	var off := global_position - Vector3(feet.x, at.y, feet.z)
	var reach := Player.RADIUS + RADIUS
	if off.length() > reach or off.length() < 0.001:
		return
	var way := off.normalized()
	if resting:
		way = GymShot.flat(way)
	global_position += way * minf(reach - off.length(), 0.06)
	var bump := (player.velocity - velocity).dot(way)
	if bump > 0.0:
		velocity += way * bump * (1.5 if resting else 1.35)
		say("kick", bump)


## Balls carried to the pool float.
func _float(delta: float) -> void:
	for water: Water in court.waters:
		if not is_instance_valid(water) or not water.holds(global_position + Vector3.DOWN * RADIUS):
			continue
		var under := clampf((water.global_position.y - global_position.y + RADIUS) / (RADIUS * 2.0), 0.0, 1.0)
		if velocity.y < -1.5 and under < 0.7:
			Sounds.play(court, "mop_dip", court.to_local(global_position), 2.0, 0.7)
		velocity.y += GymShot.GRAVITY * under * 3.2 * delta
		velocity *= exp(-3.4 * under * delta)
		spin *= exp(-2.0 * under * delta)
		down = true
		_slow = 0.0
		if free > 20.0:
			sleep()
