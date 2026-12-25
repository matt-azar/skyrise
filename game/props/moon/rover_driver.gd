class_name MoonRoverDriver
extends PropStation
## The left-hand seat. Walking keys drive, Space brakes, and the mouse looks around, from the seat
## or from behind. Whatever the driver looks at and can reach works with E or a click.
##
## Leaving brakes to a stop first, then sets the driver down beside the rover.

const KEYS := "W S  Drive     A D  Steer     Space  Brake     C  View     F  Lamps     Q  Beacon     Esc  Get out"
const EYE := Vector3(0.42, 1.55, -0.24)
const BEHIND := 5.4

var rover: MoonRover
var stopping := false
var from_behind := false

var _yaw := 0.0
var _pitch := 0.0
var _shake := 0.0
var _nod := Vector3.ZERO
var _aimed: Interactable
var _swing := 0.0 # Which way the view from behind faces, following late.
var _back := 0.0
var _wait := 0.0


func _ready() -> void:
	prompt = "Get in to drive"
	hint = KEYS
	process_priority = -10 # Before the player's camera follows.


func brakes() -> bool:
	return stopping or (player != null and Input.is_action_pressed(&"hop"))


func _begin() -> void:
	super()
	stopping = false
	_wait = 0.0
	_yaw = 0.0
	_pitch = -0.1
	_back = 1.0 if from_behind else 0.0
	_swing = rover.global_rotation.y
	rover.begin_driving(player)
	look(0.0)


func leave() -> void:
	if player == null:
		return
	if is_inside_tree() and not is_queued_for_deletion() and not rover.motion.is_at_rest() and not stopping:
		stopping = true
		return
	stopping = false
	_point_at(null)
	super()


func _finish() -> void:
	player.yaw = rover.global_rotation.y + PI + _yaw
	rover.end_driving(player)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if stopping:
		_wait += delta
		if rover.motion.is_at_rest() or _wait > 9.0:
			leave()
			return
	_point_at(null if from_behind else _find())


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"interact") and _aimed != null and _armed:
		_aimed.use(player)
	elif event.is_action_pressed(&"extra"):
		rover.next_beacon()
	elif event.is_action_pressed(&"crouch"):
		from_behind = not from_behind
	elif event.is_action_pressed(Hands.USE):
		rover.toggle_lamps()
	else:
		super(event)


func _turn(by: Vector2) -> void:
	_yaw = wrapf(_yaw + by.x, -PI, PI) if from_behind else clampf(_yaw + by.x, -2.7, 2.7)
	_pitch = clampf(_pitch + by.y, -1.25, 0.9)


## Looks a way at once, for pictures.
func face(yaw: float, pitch: float, behind: bool) -> void:
	from_behind = behind
	_back = 1.0 if behind else 0.0
	_yaw = yaw
	_pitch = pitch
	_swing = rover.global_rotation.y
	see(0.0)


func jolt(hard: float) -> void:
	_shake = maxf(_shake, hard)


## Called by the rover once it has moved for this frame.
func look(delta: float) -> void:
	if player == null:
		return
	var stick_look := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn(stick_look * stick_look.length() * Player.STICK_RADIANS * delta)
	see(delta)


## Puts the view where the driver's head is, or behind the rover.
func see(delta: float) -> void:
	_back = move_toward(_back, 1.0 if from_behind else 0.0, delta * 2.6)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	var body := rover.visual.global_transform
	# Heads lag: down when she comes down, back when she pulls.
	var felt := body.basis.transposed() * rover.motion.push
	var goal := Vector3(-felt.x * 0.012, (MoonBase.GRAVITY - felt.y) * 0.016, -felt.z * 0.014).limit_length(0.13)
	_nod = _nod.lerp(goal, 1.0 - exp(-6.0 * delta))
	var time := Time.get_ticks_msec() / 1000.0
	var jitter := Vector3(sin(time * 61.0), sin(time * 73.0 + 1.0), 0) * _shake * _shake * 0.05
	jitter.y += sin(time * 47.0) * 0.0009 * clampf(absf(rover.motion.speed) / 6.0, 0.0, 1.0) * float(rover.motion.touching.count(true)) / 4.0
	# The neck keeps the head a little straighter than the seat.
	var sat := body.basis.orthonormalized().slerp(_level(body.basis.z), 0.3)
	var glance := clampf(rover.motion.steer * absf(rover.motion.speed) * 0.05, -0.12, 0.12)
	var seated := Transform3D(sat * Basis.from_euler(Vector3(_pitch, PI + _yaw + glance, 0)), body * EYE + body.basis * (_nod + jitter))
	field_of_view = Settings.field_of_view + 7.0 * smoothstep(4.0, 10.0, absf(rover.motion.speed))
	rover.show_figure(_back > 0.35)
	if _back <= 0.0:
		view.global_transform = seated
		return
	var heading := atan2(body.basis.z.x, body.basis.z.z)
	_swing = lerp_angle(_swing, heading, 1.0 - exp(-3.2 * delta))
	var way := Basis.from_euler(Vector3(clampf(_pitch - 0.12, -1.2, 0.35), PI + _swing + _yaw, 0))
	var spot := body.origin + Vector3.UP * 1.5 + way.z * BEHIND
	spot.y = maxf(spot.y, MoonGround.height(spot) + 0.5)
	var behind := Transform3D(Basis.looking_at(body.origin + Vector3.UP * 1.25 - spot), spot)
	view.global_transform = seated.interpolate_with(behind, smoothstep(0.0, 1.0, _back))


func _level(forward: Vector3) -> Basis:
	var z := Vector3(forward.x, 0, forward.z)
	z = z.normalized() if z.length() > 0.05 else Vector3.BACK
	return Basis(Vector3.UP.cross(z), Vector3.UP, z)


func _find() -> Interactable:
	var from := view.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - view.global_basis.z * 1.8, Interactable.LAYER, [player.get_rid()])
	query.collide_with_areas = true
	var found := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Interactable
	return found if found != null and found.enabled else null


func _point_at(thing: Interactable) -> void:
	if thing == _aimed:
		return
	_aimed = thing
	if player != null:
		player.prompt_changed.emit(thing.prompt if thing != null else "")
