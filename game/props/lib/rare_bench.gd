class_name LibRareBench
extends Prop
## Base for the desks in the rare books room where something is done by hand on a
## flat surface. It has a lamp that burns while someone works, a place for the
## hand, and calls for what the hand does. The hand follows the mouse, the arrow
## keys or the right stick, and works while the button or E is held.

## The surface, from the prop: its middle, and up and across along its sides.
var surface := Transform3D.IDENTITY
## Where the hand is on it, in meters from its middle: x to the right, y toward the player.
var hand := Vector2.ZERO
var reach := Vector2(0.3, 0.2)
var station_: PropStation

var _lamp: OmniLight3D
var _down := false
var _may_press := false


## Call in _ready. `eye` and `focus` are from the prop.
func set_up(prompt: String, hint: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field: float) -> void:
	station_ = station(prompt, hint, size, at, eye, focus)
	station_.field_of_view = field
	station_.wants_mouse = true
	station_.began.connect(_begin_work)
	station_.finished.connect(_end_work)
	station_.pressed.connect(_event)
	set_process(false)


## A small warm light over the work, lit only while the desk is in use.
func work_light(at: Vector3, energy := 0.5, reach_ := 1.6, color := Color("ffcf94")) -> void:
	_lamp = lamp(at, color, energy, reach_)
	_lamp.visible = false


func _begin_work() -> void:
	Hands.of(station_.player) # So that F has a meaning before anything was carried.
	_may_press = false
	_down = false
	if _lamp != null:
		_lamp.visible = true
	set_process(true)
	_started()


func _end_work() -> void:
	if _down:
		_down = false
		_let_go()
	if _lamp != null:
		_lamp.visible = false
	set_process(false)
	_stopped()


func _event(event: InputEvent) -> void:
	if event is InputEventMouse:
		_point((event as InputEventMouse).position)
	if event is InputEventMouseMotion:
		return
	var code := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return # They move the hand.
	_key(event)


func _point(at: Vector2) -> void:
	var camera := station_.player.camera
	var place := (global_transform * surface).affine_inverse()
	var from := place * camera.project_ray_origin(at)
	var way := place.basis * camera.project_ray_normal(at)
	if way.y < -0.01:
		var hit := from + way * (-from.y / way.y)
		hand = Vector2(hit.x, hit.z).clamp(-reach, reach)


func _process(delta: float) -> void:
	var arrows := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	arrows += Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	hand = (hand + arrows.limit_length() * delta * reach.x * 1.2).clamp(-reach, reach)
	var clicked := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_may_press = _may_press or not clicked
	var held := station_.is_held() or (clicked and _may_press)
	if held != _down:
		_down = held
		if held:
			_grip()
		else:
			_let_go()
	_work(delta, held)


## Where a point on the surface is, from the prop.
func over(point: Vector2, high := 0.0) -> Vector3:
	return surface * Vector3(point.x, high, point.y)


# For the desks themselves

func _started() -> void:
	pass


func _stopped() -> void:
	pass


func _grip() -> void:
	pass


func _let_go() -> void:
	pass


func _key(_event_: InputEvent) -> void:
	pass


func _work(_delta: float, _held: bool) -> void:
	pass
