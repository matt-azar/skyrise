extends Prop
## A brass viewing glass on the gallery rail. It swings, and it shows the mammoth close up.

const TURN := 0.5 # Radians each second.
const MOUSE := 0.0006
const REST := Vector2(-0.32, -0.27)

var _aim := REST
var _tube: Node3D
var _station: PropStation


func _ready() -> void:
	_tube = pivot(Vector3(0, 1.36, 0))
	cylinder(0.035, 0.3, Vector3(0, 0, -0.02), "museum_brass", _tube).rotation.x = PI / 2.0
	cylinder(0.044, 0.05, Vector3(0, 0, -0.17), "museum_brass", _tube).rotation.x = PI / 2.0
	cylinder(0.037, 0.05, Vector3(0, 0, 0.13), "#15130f r0.5", _tube).rotation.x = PI / 2.0
	_station = station("Look through the glass", "[W] [A] [S] [D]  Swing the glass", Vector3(0.2, 0.24, 0.36), Vector3(0, 1.36, 0),
			Vector3(0, 1.36, -0.2), Vector3(0, 1.1, -3.0))
	_station.field_of_view = 16.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(set_process.bind(false))
	_station.began.connect(set_process.bind(true))
	set_process(false)
	_swing(Vector2.ZERO)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_swing(Vector2(-stick.x, -stick.y) * TURN * delta)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_swing(-(event as InputEventMouseMotion).screen_relative * MOUSE * Settings.mouse_sensitivity)


func _swing(by: Vector2) -> void:
	_aim = (_aim + by).clamp(Vector2(-0.9, -0.7), Vector2(0.9, 0.3))
	_tube.rotation = Vector3(_aim.y, _aim.x, 0)
	var turned := Basis.from_euler(_tube.rotation)
	_station.view.transform = Transform3D(turned, turned * Vector3(0, 0, -0.22))
