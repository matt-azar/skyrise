extends Prop
## A brass coin viewer by a window. The mouse aims it and the wheel zooms.

const EYE := Vector3(0, 1.42, 0.2)
const LIMIT := Vector2(1.1, 0.45)
const NEAREST := 5.0
const WIDEST := 24.0

var _station: PropStation
var _aim := Vector2.ZERO
var _head: Node3D


func _ready() -> void:
	_head = pivot(Vector3(0, 1.42, 0))
	var barrel := cylinder(0.075, 0.34, Vector3(0, 0, -0.02), "aq_tile_green", _head)
	barrel.rotation.x = PI / 2.0
	for x: float in [-0.036, 0.036]:
		var tube_out := cylinder(0.03, 0.08, Vector3(x, 0.01, 0.17), "aq_brass", _head)
		tube_out.rotation.x = PI / 2.0
	var rim := cylinder(0.082, 0.03, Vector3(0, 0, -0.19), "aq_brass", _head)
	rim.rotation.x = PI / 2.0
	_station = station("Look through the viewer", "Mouse  Aim      Wheel  Zoom", Vector3(0.36, 0.5, 0.44), Vector3(0, 1.4, 0), EYE, EYE + Vector3.FORWARD)
	_station.field_of_view = 14.0
	_station.wants_mouse = false
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
			sound("aquarium_ratchet", EYE, -14.0)
			_head.hide())
	_station.finished.connect(_head.show)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative
		_aim = (_aim - motion * 0.00005 * _station.field_of_view).clamp(-LIMIT, LIMIT)
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		var step := float(button == MOUSE_BUTTON_WHEEL_DOWN) - float(button == MOUSE_BUTTON_WHEEL_UP)
		_station.field_of_view = clampf(_station.field_of_view + step * 1.5, NEAREST, WIDEST)
	_head.basis = Basis.from_euler(Vector3(_aim.y, _aim.x, 0))
	# Out in front of the barrel, so that nothing of the viewer shows.
	_station.view.transform = Transform3D(_head.basis, Vector3(0, 0.02, 0) + _head.basis * Vector3(0, 0, -0.3))
