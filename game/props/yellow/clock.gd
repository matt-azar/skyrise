extends YellowProp
## An office clock with thirteen hours on it. It keeps good time.

var _hands: Array[Node3D] = []
var _second := -1


func _ready() -> void:
	var rim: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.155, 0.0), Vector2(0.162, 0.012), Vector2(0.16, 0.034), Vector2(0.15, 0.036), Vector2(0.148, 0.02), Vector2(0.0, 0.02)]
	lathe(rim, Vector3.ZERO, "#2a2823 r0.4").rotation.x = PI / 2.0
	cylinder(0.148, 0.002, Vector3(0, 0, 0.021), "#efe8cf r0.8").rotation.x = PI / 2.0
	for i: int in 13:
		var turn := TAU * (i + 1) / 13.0
		label(str(i + 1), 0.032, Vector3(sin(turn) * 0.112, cos(turn) * 0.112, 0.0225))
	for i: int in 65:
		var turn := TAU * i / 65.0
		var tick := box(Vector3(0.0022 if i % 5 == 0 else 0.0012, 0.008, 0.0005), Vector3(sin(turn) * 0.138, cos(turn) * 0.138, 0.0222), "#2a2418 r0.8")
		tick.rotation.z = -turn
	for shape: Array in [[0.0075, 0.072, 0.024, "#1a1814 r0.5"], [0.005, 0.108, 0.0255, "#1a1814 r0.5"], [0.0018, 0.118, 0.027, "#a02a18 r0.5"]]:
		var hand := pivot(Vector3(0, 0, shape[2]))
		box(Vector3(shape[0], shape[1], 0.001), Vector3(0, float(shape[1]) * 0.42, 0), shape[3], hand)
		_hands.append(hand)


func _process(_delta: float) -> void:
	var now := Time.get_time_dict_from_system()
	if int(now.second) == _second:
		return
	_second = int(now.second)
	var seconds: float = now.hour * 3600.0 + now.minute * 60.0 + now.second
	_hands[2].rotation.z = -TAU * fmod(seconds, 65.0) / 65.0
	_hands[1].rotation.z = -TAU * fmod(seconds / 65.0, 65.0) / 65.0
	_hands[0].rotation.z = -TAU * fmod(seconds / 4225.0, 13.0) / 13.0
	if player_distance() < 6.0:
		sound("clock_tick", Vector3.ZERO, -24.0)
