class_name GarageDriver
extends PropStation
## The driver's seat of a car that runs. Walking keys drive, Space is the handbrake,
## Q the horn, F the lights, and the mouse looks around. Whatever the driver looks at
## and can reach works with E or a click.
##
## Leaving brakes to a stop first, then sets the driver down beside the car.

const KEYS := "W and S drive     A and D steer     Space  Handbrake     Q  Horn     F  Lights     Esc  Get out"

var car: GarageCar
## Braking to a stop, to get out.
var stopping := false

var _yaw := 0.0
var _pitch := 0.0
var _shake := 0.0
var _nod := Vector3.ZERO
var _aimed: Interactable
var _going := false


func _ready() -> void:
	prompt = "Get in"
	hint = KEYS
	event_name = &"device_used"
	process_priority = -10 # Before the player's camera follows.


func wheel() -> Vector2:
	return stick()


func handbrake() -> bool:
	return player != null and Input.is_action_pressed(&"fire") and not Input.is_action_pressed(&"interact")


func _begin() -> void:
	super()
	stopping = false
	_going = false
	_yaw = 0.0
	_pitch = -0.1
	view.transform = _head()
	car.begin_driving(player)


func leave() -> void:
	if player == null:
		return
	if is_inside_tree() and not is_queued_for_deletion() and absf(car.motion.speed) > 0.7 and not stopping:
		stopping = true
		return
	stopping = false
	_point_at(null)
	super()


func _finish() -> void:
	player.yaw = car.global_rotation.y + PI + _yaw
	car.end_driving(player)


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	if stopping and absf(car.motion.speed) < 0.3:
		leave()
		return
	if not car.engine_on and absf(stick().y) > 0.1 and not stopping:
		car.start_engine()
	_point_at(_find())


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := -(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_turn(by)
	elif event.is_action_pressed(&"interact") and _aimed != null and _armed:
		_aimed.use(player)
	elif event.is_action_pressed(&"extra"):
		car.honk()
	elif event.is_action_pressed(Hands.USE):
		car.toggle_lights()
	else:
		super(event)


func _turn(by: Vector2) -> void:
	_yaw = clampf(_yaw + by.x, -2.6, 2.6)
	_pitch = clampf(_pitch + by.y, -1.2, 0.8)


func jolt(hard: float) -> void:
	_shake = maxf(_shake, hard)


## Called by the car once it has moved for this frame.
func look(delta: float) -> void:
	if player == null:
		return
	var stick_look := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn(stick_look * stick_look.length() * Player.STICK_RADIANS * delta)
	# Heads lag behind cars.
	var motion := car.motion
	var goal := Vector3(-motion.lean.y * 0.9, 0, -motion.lean.x * 1.4)
	_nod = _nod.lerp(goal, 1.0 - exp(-7.0 * delta))
	_shake = move_toward(_shake, 0.0, delta * 1.8)
	view.transform = _head()


func _head() -> Transform3D:
	var time := Time.get_ticks_msec() / 1000.0
	var jitter := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * _shake * _shake * 0.05
	if car.engine_on:
		jitter.y += sin(time * 61.0) * 0.0004 + sin(time * 13.0) * absf(car.motion.speed) * 0.00007
	var eye := Vector3(car.spec.eye[0], car.spec.eye[1], car.spec.eye[2])
	# Look a little into the turn, and lean out to look back.
	var glance := clampf(car.motion.steer * absf(car.motion.speed) * 0.02, -0.12, 0.12)
	var turned := Basis.from_euler(Vector3(_pitch, PI + _yaw + glance, 0))
	eye += Vector3(0.0, 0.0, 0.1) * smoothstep(1.4, 2.4, absf(_yaw))
	return Transform3D(turned, eye + _nod + jitter)


func _find() -> Interactable:
	var from := view.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - view.global_basis.z * 1.8, 1 | Interactable.LAYER, [car.get_rid(), player.get_rid()])
	query.collide_with_areas = true
	var found := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Interactable
	return found if found != null and found.enabled else null


func _point_at(thing: Interactable) -> void:
	if thing == _aimed:
		return
	_aimed = thing
	if player != null:
		player.prompt_changed.emit(thing.prompt if thing != null else "")
