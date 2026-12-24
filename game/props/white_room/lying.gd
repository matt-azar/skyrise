class_name WhiteRoomLying
extends PropStation
## Somewhere to lie down. The head can turn, and walking gets up.

const REACH := Vector2(1.3, 0.7) # How far the head turns, in radians.

var rest := Basis.IDENTITY

var _turn := Vector2.ZERO
var _since := 0.0


## The key that began this does not count until it has been let go.
func is_ready_for_more() -> bool:
	return _armed and _since > 0.5


func _begin() -> void:
	super()
	_turn = Vector2.ZERO
	_since = 0.0
	view.global_basis = rest


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_since += delta
	var turning := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	if turning != Vector2.ZERO:
		_look(turning * delta * 1.6)


func _station_input(event: InputEvent) -> void:
	super(event)
	if _since > 0.6:
		for key: StringName in [&"forward", &"back", &"left", &"right"]:
			if event.is_action_pressed(key):
				leave()
				return
	if event is InputEventMouseMotion:
		_look(-(event as InputEventMouseMotion).screen_relative * 0.0016 * Settings.mouse_sensitivity)


func _look(by: Vector2) -> void:
	_turn = (_turn + by).clamp(-REACH, REACH)
	view.global_basis = Basis(Vector3.UP, _turn.x) * rest * Basis(Vector3.RIGHT, _turn.y)
