extends Prop
## The wall clock. It shows the computer's time.

const FACE := 0.0455

var _hands: Array[Node3D] = []
var _last := -1


func _ready() -> void:
	for hand: String in ["hour", "minute", "second"]:
		var middle := pivot(Vector3(0, 0, FACE + 0.0025 * _hands.size()))
		part(WaitingKit.model("clock/hands", hand), Vector3.ZERO, middle)
		_hands.append(middle)


func _process(_delta: float) -> void:
	var now := _now()
	var second := int(now)
	if second != _last:
		_last = second
		_point(second)
		if _is_close():
			sound("waiting_clack", Vector3.ZERO, -20.0, 1.0 if second % 2 == 0 else 0.93)


func _is_close() -> bool:
	var player := WaitingKit.player(self)
	return player != null and player.global_position.distance_to(global_position) < 11.0


static func _now() -> float:
	var time := Time.get_time_dict_from_system()
	return time.hour * 3600.0 + time.minute * 60.0 + time.second


func _point(seconds: float) -> void:
	_hands[0].rotation.z = -TAU * seconds / 43200.0
	_hands[1].rotation.z = -TAU * seconds / 3600.0
	_hands[2].rotation.z = -TAU * seconds / 60.0
