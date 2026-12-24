extends Prop
## The studio clock. It is right.

var _hour: Node3D
var _minute: Node3D
var _second: Node3D


func _ready() -> void:
	_hour = _hand(Vector3(0.014, 0.09, 0.003), 0.004, "#1c1611 r0.5")
	_minute = _hand(Vector3(0.01, 0.138, 0.003), 0.008, "#1c1611 r0.5")
	_second = _hand(Vector3(0.004, 0.15, 0.002), 0.012, "#c8391f r0.4")
	cylinder(0.011, 0.008, Vector3(0, 0, 0.046), "#c8391f r0.4").rotation.x = PI / 2.0
	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.autostart = true
	timer.timeout.connect(_show)
	add_child(timer)
	_show()


func _hand(size: Vector3, depth: float, material: String) -> Node3D:
	var hand := pivot(Vector3(0, 0, 0.032 + depth))
	box(size, Vector3(0, size.y / 2.0 - 0.02, 0), material, hand)
	return hand


func _show() -> void:
	var now := Time.get_time_dict_from_system()
	var minute := float(now.minute) + float(now.second) / 60.0
	_hour.rotation.z = -TAU * (float(int(now.hour) % 12) + minute / 60.0) / 12.0
	_minute.rotation.z = -TAU * minute / 60.0
	_second.rotation.z = -TAU * float(now.second) / 60.0
