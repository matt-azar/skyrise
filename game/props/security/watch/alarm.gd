extends Prop
## An alarm clock that is always set for ten past three.

var _shakes: Tween
var _body: Node3D


func _ready() -> void:
	_body = pivot(Vector3(0, 0.07, 0.027))
	cylinder(0.05, 0.002, Vector3.ZERO, "#efe8d2 r0.6", _body).rotation.x = PI / 2.0
	for i: int in 12:
		var turn := TAU * i / 12.0
		var tick := box(Vector3(0.0025, 0.007, 0.001), Vector3(sin(turn) * 0.042, cos(turn) * 0.042, 0.0015), "#1b1e1d r0.5", _body)
		tick.rotation.z = -turn
	var now := Time.get_time_dict_from_system()
	var minutes := int(now.hour) % 12 * 60 + int(now.minute)
	for hand: Array in [[TAU * minutes / 720.0, 0.022, 0.004, "#1b1e1d r0.5"], [TAU * (minutes % 60) / 60.0, 0.034, 0.0025, "#1b1e1d r0.5"], [TAU * 190.0 / 720.0, 0.02, 0.0015, "#a03020 r0.5"]]:
		var turn: float = hand[0]
		var long: float = hand[1]
		box(Vector3(hand[2], long, 0.001), Vector3(sin(turn) * long / 2.0, cos(turn) * long / 2.0, 0.003), hand[3], _body).rotation.z = -turn
	handle("Try the alarm", Vector3(0.16, 0.17, 0.12), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		sound("security_watch_alarm", Vector3(0, 0.1, 0), -10.0)
		if _shakes != null:
			_shakes.kill()
		_shakes = create_tween().set_loops(20)
		_shakes.tween_property(_body, "rotation:z", 0.05, 0.05)
		_shakes.tween_property(_body, "rotation:z", 0.0, 0.05)
		Captions.say(self, "It is set for 3:10. The knob that sets it has been taken off.")).name = "Alarm"
