class_name TableGame
extends Prop
## What the games in the billiard hall share: aiming with the mouse, holding to
## load a shot, and a camera that eases from place to place.

## Radians for each dot of mouse movement, slow and fast. Small movements are
## finer than their size, so a shot can be lined up to a hair.
const FINE := 0.00022
const COARSE := 0.0016
const COARSE_DOTS := 26.0

var desk: PropStation

var _ready_to_fire := false
var _camera := Transform3D.IDENTITY
var _goal := Transform3D.IDENTITY
var _ease := 4.0


## Sets up the place to play from. The size covers the whole table.
func open_desk(prompt: String, size: Vector3, at: Vector3) -> void:
	desk = station(prompt, "", size, at, at + Vector3(0, 0.6, 1.0), at)
	desk.began.connect(func() -> void: _ready_to_fire = false)


## True while the player holds the shot, with a key or the mouse. The press that
## started the game does not count.
func is_firing() -> bool:
	if not desk.in_use():
		return false
	var held := Input.is_action_pressed(&"fire") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not held:
		_ready_to_fire = true
	return held and _ready_to_fire


## Makes the player let go before the next press counts.
func disarm() -> void:
	_ready_to_fire = false


## Mouse movement as angles, slower than looking around.
static func steady(event: InputEvent) -> Vector2:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return Vector2.ZERO
	var moved := motion.screen_relative
	if moved == Vector2.ZERO:
		moved = motion.relative
	var rate := lerpf(FINE, COARSE, clampf(moved.length() / COARSE_DOTS, 0.0, 1.0))
	return moved * rate * Settings.mouse_sensitivity


## Turns of the mouse wheel: 1 for up, -1 for down.
static func wheel(event: InputEvent) -> int:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return 0
	return int(button.button_index == MOUSE_BUTTON_WHEEL_UP) - int(button.button_index == MOUSE_BUTTON_WHEEL_DOWN)


## Where the camera should go, in the prop's own space.
func look_from(eye: Vector3, focus: Vector3, quickness := 4.0, at_once := false) -> void:
	_goal = Transform3D(Basis.looking_at(focus - eye, Vector3.UP), eye)
	_ease = quickness
	if at_once:
		_camera = _goal
		desk.aim(global_transform * _camera)


func move_camera(delta: float) -> void:
	if not desk.in_use():
		return
	_camera = _camera.interpolate_with(_goal, 1.0 - exp(-_ease * delta))
	desk.aim(global_transform * _camera)


## The player's eyes in the prop's own space.
func player_place() -> Vector3:
	return to_local(desk.player.global_position) if desk.player != null else Vector3(0, 0, 1.5)


## A knock whose loudness follows how hard it was.
func knock(id: String, at: Vector3, force: float, full: float, volume_db := 0.0) -> void:
	var share := clampf(force / full, 0.0, 1.0)
	if share > 0.004:
		sound(id, at, volume_db + linear_to_db(pow(share, 0.8)), randf_range(0.96, 1.04) * lerpf(0.94, 1.05, share))
