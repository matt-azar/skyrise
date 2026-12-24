extends Prop
## Opera glasses on the desk by the window. They bring the city nearer than is
## polite.

const WIDEST := 30.0
const CLOSEST := 7.0

var _station: PropStation
var _look := Vector2.ZERO


func _ready() -> void:
	_station = station("Look through the opera glasses", "Look around      [W] [S]  Focus", Vector3(0.14, 0.12, 0.14), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.FORWARD)
	_station.began.connect(func() -> void:
		_look = Vector2(0, -0.28)
		_station.field_of_view = 18.0
		_aim())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			_look -= motion.screen_relative * Player.MOUSE_RADIANS * 0.3 * Settings.mouse_sensitivity
			_aim())


func _process(delta: float) -> void:
	if _station.in_use():
		var stick := _station.stick()
		_station.field_of_view = clampf(_station.field_of_view + stick.y * 14.0 * delta, CLOSEST, WIDEST)
		_look.x -= stick.x * 0.2 * delta
		_aim()


## At the pane, wherever the glasses lie, and always out of the window.
func _aim() -> void:
	_look = Vector2(clampf(_look.x, -0.9, 0.9), clampf(_look.y, -0.6, 0.35))
	var eye := get_parent_node_3d().to_global(Vector3(16.55, position.y + 0.75, -15.16))
	_station.aim(Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, 0)), eye))
