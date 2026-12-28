class_name LibWallsClock
extends Prop
## The clock over the fire. It goes, and it is right.

const FACE := Vector3(0, 0.17, 0.0401) # On the dial, not in it.

var _hour: Node3D
var _minute: Node3D


func _ready() -> void:
	for i: int in 12:
		var angle := TAU * (i + 1) / 12.0
		words(["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][i], 0.026, FACE + Vector3(sin(angle), cos(angle), 0) * 0.104 + Vector3(0, 0, 0.0006), Color("1b1a19"), "serif_bold").visibility_range_end = 9.0
	_hour = pivot(FACE + Vector3(0, 0, 0.004))
	box(Vector3(0.008, 0.07, 0.002), Vector3(0, 0.026, 0), "#1b1a19 r0.4", _hour)
	_minute = pivot(FACE + Vector3(0, 0, 0.008))
	box(Vector3(0.005, 0.108, 0.002), Vector3(0, 0.042, 0), "#1b1a19 r0.4", _minute)
	cylinder(0.008, 0.012, FACE + Vector3(0, 0, 0.006), "lib_brass_loose").rotation.x = PI / 2.0
	loop("loop_hotel_tick", FACE, -16.0, 7.0).play()
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(_keep_time)
	add_child(timer)
	_keep_time()


func _keep_time() -> void:
	var now := Time.get_time_dict_from_system()
	_minute.rotation.z = -TAU * now.minute / 60.0
	_hour.rotation.z = -TAU * (now.hour % 12 + now.minute / 60.0) / 12.0
