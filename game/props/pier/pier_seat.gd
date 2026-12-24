class_name PierSeat
extends PropStation
## A seat on a ride. The part the player uses stays at the gate, while their eyes
## go along in `mount`, a node in the moving car facing -Z. They can look around.
##
## The body waits at the gate, so nobody is ever left inside a ride. Esc gets off
## at any moment, behind a short blink when the gate is far away.

const BLINK_FROM := 2.5 # Metres.

## How far the rider can turn their head, in degrees each way: sideways, and up or down.
var turn_limit := Vector2(150, 75)
## Where to put the player afterwards, instead of at the gate. For slides.
var way_out: Node3D

var _look := Vector2.ZERO


## Makes one. `size` and `at` are the space to point at beside the gate, from the
## prop's origin, and `yaw` in degrees turns its front, which people must be able to
## stand before. `eye` is where the rider's eyes are in `mount`.
static func add(to: Prop, prompt_text: String, hint_text: String, space: Vector3, at: Vector3, mount: Node3D, eye: Vector3, yaw := 0.0) -> PierSeat:
	var made := PierSeat.new()
	made.name = "Seat"
	made.prompt = prompt_text
	made.hint = hint_text
	made.position = at
	made.rotation.y = deg_to_rad(yaw)
	made.process_priority = -1 # Before the player's camera, after the ride if that is -2.
	to.add_child(made, true)
	Blocks.add_shape(made, "Shape", space, Vector3.ZERO)
	made.view = Marker3D.new()
	made.view.position = eye
	mount.add_child(made.view)
	return made


func leave() -> void:
	if player == null:
		return
	var rider := player
	if not rider.is_inside_tree(): # The game is closing.
		super()
		return
	var far := rider.camera.global_position.distance_to(rider.global_position) > BLINK_FROM
	super()
	if way_out != null and is_instance_valid(way_out) and way_out.is_inside_tree():
		rider.place(way_out.global_position + Vector3.UP * 0.02, way_out.global_rotation.y, 0.0)
		far = true
	if far and is_inside_tree():
		Blink.over(rider)


func _begin() -> void:
	super()
	_look = Vector2.ZERO
	view.rotation = Vector3.ZERO


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	var pad := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn(pad * pad.length() * Player.STICK_RADIANS * delta)


func _station_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_turn(-motion.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	else:
		super(event)


func _turn(by: Vector2) -> void:
	_look.x = clampf(_look.x + by.x, -deg_to_rad(turn_limit.x), deg_to_rad(turn_limit.x))
	_look.y = clampf(_look.y + by.y, -deg_to_rad(turn_limit.y), deg_to_rad(turn_limit.y))
	view.rotation = Vector3(_look.y, _look.x, 0)


## Black for as long as the camera takes to come back.
class Blink extends CanvasLayer:
	var _left := 1.0
	var _black := ColorRect.new()

	static func over(rider: Player) -> void:
		rider.get_parent().add_child(Blink.new())

	func _init() -> void:
		name = "Blink"
		layer = 5
		_black.color = Color.BLACK
		_black.set_anchors_preset(Control.PRESET_FULL_RECT)
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_black)

	func _process(delta: float) -> void:
		_left -= delta / 0.95
		_black.color.a = clampf(_left * 2.0, 0.0, 1.0)
		if _left <= 0.0:
			queue_free()
