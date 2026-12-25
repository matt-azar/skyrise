extends YellowProp
## An office clock. It keeps good time.

var _hands: Array[Node3D] = []
var _second := -1


func _ready() -> void:
	piece("walls/clock")
	for i: int in 12:
		var turn := TAU * (i + 1) / 12.0
		label(str(i + 1), 0.032, Vector3(sin(turn) * 0.112, cos(turn) * 0.112, 0.0230))
	for id: String in ["hour", "minute", "second"]:
		var hand := pivot(Vector3(0, 0, 0.0250 + _hands.size() * 0.0020))
		piece("walls/hand_" + id, Vector3.ZERO, hand)
		_hands.append(hand)


func _process(_delta: float) -> void:
	var now := Time.get_time_dict_from_system()
	if int(now.second) == _second:
		return
	_second = int(now.second)
	var seconds: float = now.hour * 3600.0 + now.minute * 60.0 + now.second
	_hands[2].rotation.z = -TAU * fmod(seconds, 60.0) / 60.0
	_hands[1].rotation.z = -TAU * fmod(seconds / 60.0, 60.0) / 60.0
	_hands[0].rotation.z = -TAU * fmod(seconds / 3600.0, 12.0) / 12.0
	if player_distance() < 6.0:
		sound("clock_tick", Vector3.ZERO, -24.0)
