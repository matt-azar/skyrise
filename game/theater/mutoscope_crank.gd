class_name MutoscopeCrank
extends RefCounted
## Turns keys, the wheel or a circling mouse into a hand on a crank.

const EASE := 4.0
const FULL := 5.2 # Radians a second with a key held.

## Radians turned so far. Clockwise is forward.
var angle := 0.0
var speed := 0.0

var _way := Vector2.ZERO
var _push := 0.0


func feel(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.relative.length() > 1.0:
		var way := _way.lerp(motion.relative.normalized(), 0.5)
		if _way.length() > 0.2:
			_push += clampf(_way.angle_to(way), -0.6, 0.6)
		_way = way
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		match click.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_push += 0.5
			MOUSE_BUTTON_WHEEL_DOWN:
				_push -= 0.5


func turn(delta: float) -> void:
	var held := Input.get_axis(&"back", &"forward")
	if Input.is_action_pressed(&"interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		held = 1.0
	var wanted := held * FULL + clampf(_push / maxf(delta, 0.001), -11.0, 11.0)
	speed = lerpf(speed, wanted, 1.0 - exp(-EASE * delta))
	_push = 0.0
	angle += speed * delta


func let_go() -> void:
	speed = 0.0
	_push = 0.0
	_way = Vector2.ZERO
