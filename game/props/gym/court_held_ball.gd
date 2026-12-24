class_name GymHeldBall
extends Held
## The basketball in the player's hands. It is dribbled while they walk. Holding F,
## the right mouse button, Space or a click on nothing raises it; letting go shoots.
##
## Aim and timing both count. Looking at the hoop, or at the glass above it, picks
## what to shoot at, and part of any error is forgiven. Letting go as the arc meets
## its mark gives the right strength from wherever the player stands.

const SET := 0.72 ## Seconds held for a perfect shot.
const WINDOW := 0.035 ## This early or late is still perfect.
const FULL := 1.3 ## Seconds until the throw is as hard as it gets.
const PER_SECOND := 0.55 ## How much harder each second past the mark throws.
const FORGIVEN := 0.35 ## The share of an aiming error that is taken away.
const TAP := 0.16 ## Shorter than this is a soft toss.
const LOOK_AWAY := deg_to_rad(22) ## Farther from every hoop is just a throw.
const DUNK_REACH := 1.25
const DUNK_HEIGHT := 2.6

var court: GymCourt
var air := 1.0
var _player: Player
var _look: MeshInstance3D
var _held := -1.0 # Seconds the shot has been held, or -1.
var _armed := false # Once every shooting key has been let go.
var _dribble := 0.0 # From 0, in the hands, to 1, on the floor.
var _walking := false
var _beat := 0.0
var _dunking := false


func _init(home: GymCourt, new_air := 1.0) -> void:
	super(&"basketball", "Basketball" if new_air > 0.8 else "Flat basketball", Vector3.ONE * GymShot.RADIUS * 2.0)
	court = home
	air = new_air
	verb = "Hold to shoot"
	mass = 0.6
	pose = Transform3D(Basis.IDENTITY, Vector3(0, -0.36, -0.55))
	on_use = func(_by: Player) -> void: pass # Watched below, because it is held.
	_look = GymBall.look()
	_look.top_level = true
	add_child(_look)


func _enter_tree() -> void:
	var loose := get_parent() as Hands.Dropped
	if loose != null: # Put down: a real ball takes over.
		if _find_court():
			_let_fall.call_deferred(loose)
		else:
			_look.top_level = false
			_look.transform = Transform3D(Basis.IDENTITY, Vector3.UP * GymShot.RADIUS)
		return
	_look.top_level = true
	_player = get_tree().get_first_node_in_group(&"player") as Player


func _exit_tree() -> void:
	if _held >= 0.0 and is_instance_valid(court):
		court.meter.clear()
	_held = -1.0


## The court the ball belongs to. A ball taken along to another floor has none.
func _find_court() -> bool:
	if not is_instance_valid(court):
		court = GymCourt.of(self)
	return court != null


func _let_fall(loose: Hands.Dropped) -> void:
	if not is_instance_valid(loose):
		return
	var at := loose.global_position + Vector3.UP * GymShot.RADIUS
	court.release(at, loose.linear_velocity, Vector3.ZERO).air = air
	loose.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_free() or _held >= 0.0:
		return
	var idle := _player.target == null
	if event.is_action_pressed(Hands.USE) or (idle and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"))):
		if _armed:
			_held = 0.0


func _is_free() -> bool:
	return get_parent() is Hands and _find_court() and _player != null and _player.station == null and not _player.frozen and not _dunking


static func _is_pressed() -> bool:
	return Input.is_action_pressed(Hands.USE) or Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"fire")


func _process(delta: float) -> void:
	if not get_parent() is Hands or _player == null:
		return
	_look.visible = is_visible_in_tree()
	if not _is_free():
		if _held >= 0.0:
			_held = -1.0
			if is_instance_valid(court):
				court.meter.clear()
		if not _dunking:
			_place(delta)
		return
	if _held < 0.0:
		_armed = _armed or not _is_pressed()
	elif _is_pressed():
		_held = minf(_held + delta, FULL)
		court.meter.hold(_held)
	else:
		var held := _held
		_held = -1.0
		_shoot(held)
		return
	_place(delta)


## Where the ball is: in the hands, going up for a shot, or bouncing alongside.
func _place(delta: float) -> void:
	var camera := _player.camera
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var may_bounce := _held < 0.0 and is_instance_valid(court) and _player.is_on_floor() and _player.seat == null and not _player.swimming and _player.station == null
	var near_top := absf(_beat - 0.5) > 0.36
	if speed > 0.7 and may_bounce:
		_walking = true
	elif near_top or not may_bounce:
		_walking = false
	_dribble = move_toward(_dribble, 1.0 if _walking else 0.0, delta * (4.0 if _walking else 5.5))
	var raised := smoothstep(0.0, 1.0, clampf(_held / SET, 0.0, 1.0)) if _held >= 0.0 else 0.0
	var lag := (get_parent() as Hands).item.position - pose.origin
	var hands := Vector3(0.02, lerpf(-0.36, 0.27, raised), lerpf(-0.55, -0.5, raised)) + lag
	var at := camera.global_transform * hands
	if _dribble > 0.0:
		var fast := clampf((speed - 2.0) / 3.2, 0.0, 1.0)
		var before := _beat
		_beat = fmod(_beat + delta / lerpf(0.66, 0.48, fast), 1.0)
		var spot := _dribble_spot(fast)
		var up := absf(2.0 * _beat - 1.0)
		var bounce := spot + Vector3.UP * (GymShot.RADIUS + lerpf(0.86, 0.72, fast) * (1.0 - (1.0 - up) * (1.0 - up)) * clampf(air, 0.7, 1.0))
		at = at.lerp(bounce, smoothstep(0.0, 1.0, _dribble))
		if before < 0.5 and _beat >= 0.5 and _dribble > 0.5:
			court.tell_bounce(spot, 4.6 + fast * 1.4, air)
		_look.global_basis = Basis(camera.global_basis.x, -delta * 5.0) * _look.global_basis.orthonormalized()
	else:
		_beat = 0.0
	_look.global_position = at


## On the floor, ahead and to the right, but never through a wall.
func _dribble_spot(fast: float) -> Vector3:
	var turn := Basis(Vector3.UP, _player.yaw)
	var middle := _player.global_position + Vector3.UP * 0.7
	var reach := turn * Vector3(0.36, 0, lerpf(-1.05, -1.3, fast))
	var space := _player.get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle, middle + reach * 1.12, 1, [_player.get_rid()]))
	var spot := middle + reach
	if not wall.is_empty():
		spot = middle.lerp(wall.position, 0.75)
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 1.6, 1, [_player.get_rid()]))
	return ground.position if not ground.is_empty() else Vector3(spot.x, _player.global_position.y, spot.z)


func pump_up(to: float) -> void:
	air = to
	title = "Basketball" if air > 0.8 else "Flat basketball"
	Hands.of(_player).describe()


## Which hoop the player looks toward, or null.
func aimed_hoop() -> GymHoop:
	var eye := _player.camera.global_position
	var ahead := -_player.camera.global_basis.z
	var best: GymHoop = null
	var least := LOOK_AWAY
	for hoop: GymHoop in court.hoops:
		var way := hoop.rim() + Vector3.UP * 0.2 - eye
		if way.length() > 27.0:
			continue
		var off := ahead.angle_to(way)
		if way.length() < 2.5: # Close by, the hoop is overhead.
			off *= 0.6
		if off < least:
			least = off
			best = hoop
	return best


func _shoot(held: float) -> void:
	var camera := _player.camera
	var ahead := -camera.global_basis.z
	var flat := GymShot.flat(ahead) if absf(ahead.y) < 0.999 else Basis(Vector3.UP, _player.yaw) * Vector3.FORWARD
	var hoop := aimed_hoop()
	if hoop != null and hoop.height < DUNK_HEIGHT and held > TAP:
		var away := hoop.rim() - _player.global_position
		if Vector2(away.x, away.z).length() < DUNK_REACH and _player.is_on_floor():
			_dunk(hoop)
			return
	var start := _safe_start(camera.global_position + Vector3.UP * 0.24 + flat * 0.34)
	var velocity: Vector3
	var word := ""
	if hoop != null and held > TAP:
		velocity = aim(hoop, start, camera.global_position, ahead, held)
		var off := held - SET
		word = "Good" if absf(off) <= WINDOW else ("Early" if off < 0.0 else "Late")
	else:
		var strength := clampf(held / SET, 0.0, FULL / SET)
		velocity = (ahead + Vector3.UP * 0.35).normalized() * lerpf(3.2, 9.5, strength)
	velocity += Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.35
	court.meter.let_go(held, word)
	Sounds.play(camera, "gym_court_catch", Vector3(0, 0.1, -0.4), -16.0, 1.2)
	if _player.is_on_floor() and _player.seat == null and hoop != null and held > TAP:
		_player.velocity.y = 1.7 # Up on the toes.
	_leave(start, velocity, GymShot.backspin(velocity))


## The velocity of a shot, given how it was aimed and timed.
static func aim(hoop: GymHoop, start: Vector3, eye: Vector3, ahead: Vector3, held: float, luck := 1.0) -> Vector3:
	var target := hoop.rim()
	var seen := target
	var bank := GymShot.bank_spot(hoop.near_side(start))
	if bank.is_finite():
		var glass := hoop.in_world(bank)
		if ahead.angle_to(glass - eye) < ahead.angle_to(target - eye):
			target = glass
			seen = glass
	var off := held - SET
	var strength := 1.0
	if absf(off) > WINDOW:
		strength += (off - signf(off) * WINDOW) * PER_SECOND
	strength += randfn(0.0, 0.002) * luck
	# Looking wide sends it wide; looking high or low only bends the arc.
	var wanted := GymShot.flat(target - start)
	var looked := GymShot.flat(ahead)
	var wide := GymShot.flat(seen - eye).signed_angle_to(looked, Vector3.UP) * (1.0 - FORGIVEN) + deg_to_rad(randfn(0.0, 0.12)) * luck
	var line := seen - eye
	var high := asin(clampf(ahead.y, -1.0, 1.0)) - atan2(line.y, Vector2(line.x, line.z).length())
	var angle := clampf(GymShot.angle_to(start, target) + clampf(high * 0.35, -0.07, 0.1), 0.75, 1.45)
	if Vector2(target.x - start.x, target.z - start.z).length() < 0.35: # Straight underneath.
		return Vector3.UP * 6.0 + wanted * 0.4
	var speed := minf(GymShot.speed_to(start, target, angle), GymShot.TOP_SPEED)
	strength += signf(high) * maxf(absf(high) - deg_to_rad(4.0), 0.0) * 0.12
	return GymShot.launch(wanted.rotated(Vector3.UP, wide), angle, minf(speed * strength, GymShot.TOP_SPEED + 0.5))


## In front of the eyes, but not through a wall.
func _safe_start(wanted: Vector3) -> Vector3:
	var eye := _player.camera.global_position
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = GymShot.RADIUS
	query.shape = sphere
	query.collision_mask = 1
	query.transform.origin = eye
	query.motion = wanted - eye
	var how_far := _player.get_world_3d().direct_space_state.cast_motion(query)
	return eye + (wanted - eye) * (how_far[0] if not how_far.is_empty() else 1.0)


func _leave(at: Vector3, velocity: Vector3, spin: Vector3) -> void:
	var feet := _player.global_position
	Hands.of(_player).discard()
	court.release(at, velocity, spin, "you", feet).air = air


func _dunk(hoop: GymHoop) -> void:
	_dunking = true
	court.meter.clear()
	_player.velocity = GymShot.flat(hoop.rim() - _player.global_position) * 1.2 + Vector3.UP * 3.9
	var start := _look.global_position
	var top := hoop.rim() + Vector3.UP * 0.26
	var going := create_tween()
	going.tween_method(func(t: float) -> void:
		_look.global_position = start.lerp(top, t) + Vector3.UP * sin(t * PI) * 0.12, 0.0, 1.0, 0.26)
	going.tween_callback(func() -> void:
		Sounds.play(court, "gym_court_dunk", court.to_local(top), 2.0)
		hoop.rattle(9.0, Vector3(0, 0, 0.3))
		_leave(top, Vector3.DOWN * 5.0, Vector3.ZERO)
		court.on_dunk(hoop))
