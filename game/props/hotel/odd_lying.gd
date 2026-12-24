class_name HotelOddLying
extends PropStation
## Somewhere to lie down. The head can turn a little, and walking gets up.

const REACH := Vector2(1.25, 0.75) # How far the head turns, in radians.

var rest := Basis.IDENTITY

var _turn := Vector2.ZERO
var _since := 0.0


func _begin() -> void:
	super()
	_turn = Vector2.ZERO
	_since = 0.0
	view.basis = rest


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_since += delta
	var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	if stick != Vector2.ZERO:
		_look(stick * delta * 1.6)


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
	view.basis = rest * Basis.from_euler(Vector3(_turn.y, _turn.x, 0))
