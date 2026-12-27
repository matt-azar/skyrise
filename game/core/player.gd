class_name Player
extends CharacterBody3D
## First-person walking, looking and using things.
##
## The camera is top-level. It takes the mouse at once and smooths the body's
## position between physics steps, so looking never lags.

signal prompt_changed(text: String)
signal hint_changed(text: String)
signal pause_requested
signal station_changed(using: bool)
signal stepped(speed: float)
signal climbed_out
signal hopped
signal landed(speed: float) ## Back on the ground, and how fast they came down.

const WALK_SPEED := 2.6
const SPRINT_SPEED := 5.2
const CROUCH_SPEED := 1.3
const ACCELERATION := 14.0
const GRAVITY := 12.0
const RADIUS := 0.3
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1
const EYE_BELOW_TOP := 0.13
const REACH := 2.2
const BOWED_EYES := 0.55 # Lower by this, in meters.
const BOWED_LOOK := -34.0 # The highest a bent back can look, in degrees.
const MOUSE_RADIANS := 0.0022
const STICK_RADIANS := 2.6
const STATION_SECONDS := 0.45
const SIT_SECONDS := 0.55
const STEP_LENGTH := 0.75
## What the visitor weighs, dressed. Every scale in the building reads this, whatever is in their hands.
const POUNDS := 152
const SWIM_SPEED := 1.5
const SWIM_SPRINT := 1.9
const SWIM_DEPTH := 1.35 # Water this far above the feet lifts them off the ground.
const PUSH_OFF := 0.85 # Sprinting or crouching starts to swim in water this deep.
const TOO_SHALLOW := 0.62 # Nobody can go on swimming in less.
const STAND_UP_SECONDS := 0.45 # How long a swimmer in reach of the bottom lies still.
const FLOAT_EYES := 0.14 # Eyes above the water when nothing is pressed.
const DIVE_SPEED := 1.7 # Walking on the bottom in a weighted diving dress.
const DIVE_SPRINT := 2.5
const DIVE_RISE := 1.1
const DIVE_SINK := 0.9
const CLIMB_OUT := 0.75 # The highest edge above the water to climb out over.

var yaw := 0.0
var pitch := 0.0
## Stops walking and using things, but not looking.
var frozen := false
## True while the look controls turn what the player carries instead. Set by Hands.
var turning := false
## Camera vibration in metres, such as in a moving elevator.
var rumble := 0.0
var station: ActivityStation
var seat: Seat
var target: Interactable
## How high the water reaches where the player is, or -INF on dry land. Set by Water.
var water := -INF
## Meters a second, each second. Less on the Moon, where MoonBase sets it.
var gravity := GRAVITY
## How fast Space sends the player up, or 0 where nobody can jump.
var hop := 0.0
## Walking speed compared to usual. The finale changes it.
var pace := 1.0
## How far a load bends the back, from 0 to 1. Bent, the eyes are lower and only see the ground.
var bow := 0.0
## How soon walking gets up to speed and stops, on the ground and in the air.
var grip := ACCELERATION
var air_grip := ACCELERATION
## True while swimming rather than walking or wading.
var swimming := false
## True under water in a weighted diving dress. The feet go no higher than `dive_top`.
var diving := false
var dive_top := INF

var _crouch := 0.0
var _bob := 0.0
var _still := 0.0 # Seconds since a swimmer last moved.
var _station_blend := 0.0
var _station_view := Transform3D.IDENTITY
var _station_field := 0.0
var _eye_from := Transform3D.IDENTITY # Where sitting down or standing up began.
var _eye_blend := 1.0
var _may_stand := false # Once the walking keys have been let go.
var _was: Vector3
var _now: Vector3
var _prompt := ""

@onready var camera: Camera3D = $Camera
@onready var _collider: CollisionShape3D = $Shape
@onready var _capsule: CapsuleShape3D = _collider.shape


func _ready() -> void:
	add_to_group(&"player")
	camera.top_level = true
	place(global_position, rotation.y)


## Puts the player somewhere at once, facing `new_yaw`.
func place(at: Vector3, new_yaw: float = yaw, new_pitch: float = pitch) -> void:
	global_position = at
	_was = at
	_now = at
	velocity = Vector3.ZERO
	yaw = new_yaw
	pitch = new_pitch
	_update_camera(0.0)


## Sits down. Called by the seat.
func sit(new_seat: Seat) -> void:
	if seat != null:
		seat.sitter = null
	seat = new_seat
	seat.sitter = self
	_eye_from = camera.global_transform
	_eye_blend = 0.0
	_may_stand = false
	yaw = seat.facing()
	pitch = deg_to_rad(-6)
	hint_changed.emit("Walk to stand up")


## True while the eyes are under water.
func is_under_water() -> bool:
	return camera.global_position.y < water


func stand() -> void:
	if seat == null:
		return
	seat.sitter = null
	seat = null
	_eye_from = camera.global_transform
	_eye_blend = 0.0
	hint_changed.emit("")


## Moves the player along with something that jumped, keeping their motion.
func carry(offset: Vector3) -> void:
	global_position += offset
	_was += offset
	_now += offset
	_update_camera(0.0)


## Moves the feet up or down under a head that stays where it is.
func carry_feet(offset: float) -> void:
	global_position.y += offset
	_was.y += offset
	_now.y += offset


func enter_station(new_station: ActivityStation) -> void:
	station = new_station
	_station_view = station.view.global_transform if station.view != null \
			else camera.global_transform
	if station.wants_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_target(null)
	hint_changed.emit(station.hint)
	station_changed.emit(true)


## Called by the station. Use `station.leave()` to end an activity.
func exit_station() -> void:
	station = null
	hint_changed.emit("")
	station_changed.emit(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if station != null:
		if event.is_action_pressed(&"leave"):
			station.leave()
			get_viewport().set_input_as_handled()
		else:
			station._station_input(event)
		return
	if seat != null and event.is_action_pressed(&"leave"):
		stand()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause"):
		pause_requested.emit()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		if not turning:
			_look(-motion.screen_relative * MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"interact") and target != null and not frozen:
		target.use(self)


func _process(delta: float) -> void:
	if station == null and not turning:
		var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
		_look(stick * stick.length() * STICK_RADIANS * delta)
	_update_camera(delta)


func _physics_process(delta: float) -> void:
	var busy := frozen or station != null
	_update_crouch(delta, swimming or (not busy and Input.is_action_pressed(&"crouch")))
	var input := Vector2.ZERO if busy \
			else Input.get_vector(&"left", &"right", &"forward", &"back")
	if seat != null:
		if input == Vector2.ZERO:
			_may_stand = true
		elif _may_stand:
			stand()
		input = Vector2.ZERO
	swimming = seat == null and _is_swimming(delta, input, busy)
	if diving and seat == null and not swimming:
		_dive(delta, input, busy)
		_set_target(null if busy else _find_target())
		return
	if swimming:
		_swim(delta, input)
		_set_target(null if busy else _find_target())
		return
	var speed := WALK_SPEED
	if water > global_position.y + 0.3: # Wading.
		speed = SWIM_SPEED
	elif _crouch > 0.5:
		speed = CROUCH_SPEED
	elif Input.is_action_pressed(&"sprint"):
		speed = SPRINT_SPEED
	var wanted := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw) * speed * pace
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.lerp(wanted, 1.0 - exp(-(grip if is_on_floor() else air_grip) * delta))
	velocity = Vector3(flat.x, velocity.y - gravity * delta, flat.z)
	if hop > 0.0 and is_on_floor() and not busy and seat == null and Input.is_action_pressed(&"hop"):
		velocity.y = hop * (0.7 if _crouch > 0.5 else 1.0)
		hopped.emit()
	var falling := -velocity.y
	var was_up := not is_on_floor()
	move_and_slide()
	if was_up and is_on_floor():
		landed.emit(falling)
	_was = _now
	_now = global_position
	_count_steps(delta)
	_set_target(null if busy else _find_target())


func _count_steps(delta: float) -> void:
	if not is_on_floor():
		return
	var walked := get_real_velocity() - get_platform_velocity() # Not while carried.
	var speed_now := Vector2(walked.x, walked.z).length()
	var steps := floori(_bob / STEP_LENGTH)
	_bob += speed_now * delta
	if floori(_bob / STEP_LENGTH) > steps:
		stepped.emit(speed_now)


## Lead soles, and water that has to be pushed aside: slow to start, slow to stop,
## and slow to fall. Holding `rise` lets air into the dress and lifts the diver.
func _dive(delta: float, input: Vector2, busy: bool) -> void:
	var speed := DIVE_SPRINT if Input.is_action_pressed(&"sprint") else DIVE_SPEED
	var wanted := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw) * speed
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(wanted, 1.0 - exp(-(3.2 if is_on_floor() else 1.6) * delta))
	var up := -DIVE_SINK
	if not busy and Input.is_action_pressed(&"rise"):
		up = clampf((dive_top - global_position.y) * 2.0, -DIVE_SINK, DIVE_RISE)
	velocity = Vector3(flat.x, lerpf(velocity.y, up, 1.0 - exp(-2.2 * delta)), flat.z)
	move_and_slide()
	_was = _now
	_now = global_position
	_count_steps(delta)


## A swimmer lies along the water, so they can go on where they could also stand.
## They put their feet down when they stop.
func _is_swimming(delta: float, input: Vector2, busy: bool) -> bool:
	var deep := water - global_position.y
	if not swimming:
		_still = 0.0
		return deep > SWIM_DEPTH or (deep > PUSH_OFF and not busy and input != Vector2.ZERO
				and (Input.is_action_pressed(&"sprint") or Input.is_action_pressed(&"crouch")))
	if water == -INF:
		return false
	var moving := not busy and (input != Vector2.ZERO or Input.is_action_pressed(&"crouch"))
	_still = 0.0 if moving else _still + delta
	if _still < STAND_UP_SECONDS and not (is_on_floor() and deep < TOO_SHALLOW):
		return true
	var bottom := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 0.3, Vector3(global_position.x, water - SWIM_DEPTH, global_position.z), 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(bottom).is_empty()


## Swims the way the player looks. Let go, they float up. Crouch sinks.
func _swim(delta: float, input: Vector2) -> void:
	var floating := water - (_capsule.height - EYE_BELOW_TOP) + FLOAT_EYES
	var above := global_position.y > floating - 0.1
	# At the surface, looking a little up or down still swims level.
	var dive := 0.0 if above and pitch > -0.4 else pitch
	var speed := SWIM_SPRINT if Input.is_action_pressed(&"sprint") else SWIM_SPEED
	var wanted := Basis.from_euler(Vector3(dive, yaw, 0)) * Vector3(input.x, 0, input.y) * speed
	if not frozen and station == null and Input.is_action_pressed(&"crouch"):
		wanted.y -= 1.1
	elif global_position.y > floating or absf(dive) < 0.2 or input == Vector2.ZERO:
		wanted.y += clampf((floating - global_position.y) * 2.5, -1.2, 0.8)
	velocity = velocity.lerp(wanted, 1.0 - exp(-3.0 * delta))
	if above and input != Vector2.ZERO and is_on_wall() and _climb_out(Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)):
		return
	move_and_slide()
	_was = _now
	_now = global_position


## Climbs onto an edge just ahead, if there is room to stand there.
func _climb_out(way: Vector3) -> bool:
	way = way.normalized()
	if way.dot(-get_wall_normal()) < 0.5:
		return false
	var above := global_position - get_wall_normal() * (RADIUS * 2.0 + 0.1)
	above.y = water + CLIMB_OUT
	var query := PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * (CLIMB_OUT + 0.3), 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.8:
		return false
	var spot := (hit.position as Vector3) + Vector3.UP * 0.03
	var room := PhysicsShapeQueryParameters3D.new()
	var standing := CapsuleShape3D.new() # A swimmer's own shape is shorter.
	standing.radius = RADIUS
	standing.height = STAND_HEIGHT
	room.shape = standing
	room.collision_mask = 1
	room.exclude = [get_rid()]
	room.transform.origin = spot + Vector3.UP * (STAND_HEIGHT / 2.0 + 0.02)
	if not get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty():
		return false
	var from := camera.global_transform
	place(spot)
	_eye_from = from
	_eye_blend = 0.0
	climbed_out.emit()
	return true


func _look(amount: Vector2) -> void:
	yaw = wrapf(yaw + amount.x, -PI, PI)
	pitch = clampf(pitch + amount.y, deg_to_rad(-88), deg_to_rad(lerpf(88, BOWED_LOOK, bow)))


func _update_camera(delta: float) -> void:
	var between := _was.lerp(_now, Engine.get_physics_interpolation_fraction())
	var height := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, _crouch) - EYE_BELOW_TOP
	height -= bow * BOWED_EYES
	if Settings.head_bob:
		height += sin(_bob * TAU / (2.0 * STEP_LENGTH)) * lerpf(0.012, 0.035, bow)
	var eye := Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), between + Vector3.UP * height)
	if seat != null:
		eye.origin = seat.eye()
	if _eye_blend < 1.0:
		_eye_blend = move_toward(_eye_blend, 1.0, delta / SIT_SECONDS)
		eye = _eye_from.interpolate_with(eye, smoothstep(0.0, 1.0, _eye_blend))
	if rumble > 0.0:
		var time := Time.get_ticks_msec() / 1000.0
		eye.origin.y += (sin(time * 41.0) + sin(time * 67.0)) * 0.5 * rumble
	var goal := 1.0 if station != null else 0.0
	if station != null:
		_station_view = station.view.global_transform if station.view != null else _station_view
		_station_field = station.field_of_view
	_station_blend = move_toward(_station_blend, goal, delta / STATION_SECONDS)
	var blend := smoothstep(0.0, 1.0, _station_blend)
	camera.global_transform = eye.interpolate_with(_station_view, blend)
	camera.fov = lerpf(Settings.field_of_view, _station_field, blend) if _station_field > 0.0 \
			else Settings.field_of_view


func _update_crouch(delta: float, wanted: bool) -> void:
	if not wanted and _crouch > 0.0:
		# Stay down under anything too low to stand beneath.
		wanted = test_move(global_transform, Vector3.UP * (STAND_HEIGHT - _capsule.height))
	_crouch = move_toward(_crouch, 1.0 if wanted else 0.0, delta * 5.0)
	var taller := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, _crouch) - _capsule.height
	if water > global_position.y + 0.3 and not (is_on_floor() and taller > 0.0) and not is_zero_approx(taller):
		carry_feet(-taller) # In water the head stays where it is and the legs move.
	_capsule.height = lerpf(STAND_HEIGHT, CROUCH_HEIGHT, _crouch)
	_collider.position.y = _capsule.height / 2.0


## What the player is pointing at. A seat only counts if nothing else does.
func _find_target() -> Interactable:
	var found := _look_for(1 | Interactable.LAYER)
	return found if found != null else _look_for(1 | Interactable.LAYER | Seat.SEAT_LAYER)


func _look_for(layers: int) -> Interactable:
	var from := camera.global_position
	var ignored: Array[RID] = [get_rid()]
	if seat != null:
		ignored.append(seat.get_rid())
	var query := PhysicsRayQueryParameters3D.create(
			from, from - camera.global_basis.z * REACH, layers, ignored)
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var found := hit.get("collider") as Interactable
	return found if found != null and found.enabled else null


func _set_target(new_target: Interactable) -> void:
	target = new_target
	var text := target.prompt if target != null else ""
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
