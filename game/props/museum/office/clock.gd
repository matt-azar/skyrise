extends Prop
## A tall clock that keeps the right time.

@export var face := Vector3(0, 1.86, 0.16)
@export var long := 0.11

var _hours: Node3D
var _minutes: Node3D
var _wait := 0.0


func _ready() -> void:
	_hours = _hand(long * 0.62, 0.009)
	_minutes = _hand(long, 0.006)
	loop("loop_museum_off_clock", face, -14.0, 9.0).play()
	_tell()


func _process(delta: float) -> void:
	_wait += delta
	if _wait > 5.0:
		_wait = 0.0
		_tell()


func _tell() -> void:
	var now := Time.get_time_dict_from_system()
	var minutes := float(now.minute) / 60.0
	_minutes.rotation.z = -TAU * minutes
	_hours.rotation.z = -TAU * (float(int(now.hour) % 12) + minutes) / 12.0


func _hand(length: float, wide: float) -> Node3D:
	var node := pivot(face)
	box(Vector3(wide, length, 0.002), Vector3(0, length / 2.0 - 0.01, 0), "#1a1613 r0.4", node)
	return node
