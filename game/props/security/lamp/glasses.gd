extends Prop
## Field glasses on a post, for reading the signs across the yard.

const EYE := Vector3(0, 1.52, -0.32)
const FIELDS: Array[float] = [26.0, 12.0, 5.5]

var _net: SecurityNet
var _station: PropStation
var _head: Node3D
var _way := Vector2(0.4, -0.42)
var _near := 0
var _seen := -1


func _ready() -> void:
	_net = SecurityNet.of(self)
	_head = pivot(Vector3(0, 1.42, 0))
	for side: float in [-1.0, 1.0]:
		for tube_part: Array in [[0.034, 0.13, -0.11], [0.026, 0.1, 0.02], [0.02, 0.05, 0.095]]:
			cylinder(tube_part[0], tube_part[1], Vector3(side * 0.045, 0.05, tube_part[2]), "#1f2624 r0.4" if tube_part[0] > 0.021 else "hotel_brass", _head).rotation.x = PI / 2.0
		cylinder(0.029, 0.004, Vector3(side * 0.045, 0.05, -0.176), "#6a4a8a r0.05 m0.6", _head).rotation.x = PI / 2.0
	box(Vector3(0.05, 0.02, 0.12), Vector3(0, 0.05, -0.02), "#1f2624 r0.4", _head)
	box(Vector3(0.03, 0.05, 0.03), Vector3(0, 0.02, 0), "hotel_brass", _head)
	_station = station("Look through the field glasses", "", Vector3(0.26, 0.26, 0.36), Vector3(0, 1.46, 0), EYE, EYE + Vector3(0, -0.9, -3))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_turn((event as InputEventMouseMotion).screen_relative * -0.0005 * Settings.mouse_sensitivity)
		elif event.is_action_pressed(&"fire") and _station.is_held():
			_near = (_near + 1) % FIELDS.size()
			_station.field_of_view = FIELDS[_near]
			sound("click", EYE, -16.0, 1.3))
	_station.began.connect(func() -> void:
		_near = 0
		_seen = -1
		_station.field_of_view = FIELDS[0]
		_say("")
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	_turn(Vector2.ZERO)


func _turn(by: Vector2) -> void:
	_way = Vector2(clampf(_way.x + by.x, -1.35, 1.35), clampf(_way.y + by.y, -1.0, 0.25))
	_head.rotation = Vector3(_way.y, _way.x, 0)
	_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(_way.y, _way.x, 0)), EYE))


func _say(what: String) -> void:
	_station.say_hint(what + "[Arrows] or mouse  Look     [Space]  Nearer")


func _process(delta: float) -> void:
	_turn(_station.stick() * Vector2(-1, -1) * delta * 0.02 * FIELDS[_near])
	# The cell nearest to the middle of the view
	var eye := _station.view.global_transform
	var home := (get_parent() as Node3D).global_transform
	var best := 0.985
	var found := -1
	for i: int in _net.cells.size():
		var way := (home * _net.place_of(_net.cells[i]) * Vector3(0, 1.6, 0) - eye.origin).normalized()
		var near := way.dot(-eye.basis.z)
		if near > best:
			best = near
			found = i
	if found != _seen:
		_seen = found
		_say("" if found < 0 else "Cell %d   %s     " % [int(_net.cells[found].number), _net.cells[found].title])
