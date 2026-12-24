extends Prop
## One of the hospital's clocks. They step together once a minute, and after 4:59
## it is four o'clock again. The origin is the middle of the clock, on the wall.

var _hour: Node3D
var _minute: Node3D
var _shown := -1


func _ready() -> void:
	for i: int in 12:
		var turn := i * TAU / 12.0
		var mark := box(Vector3(0.007, 0.024 if i % 3 else 0.034, 0.002), Vector3(sin(turn), cos(turn), 0) * 0.14 + Vector3(0, 0, 0.054), "#23211f r0.6")
		mark.rotation.z = -turn
	_hour = pivot(Vector3(0, 0, 0.056))
	box(Vector3(0.012, 0.1, 0.002), Vector3(0, 0.038, 0), "#23211f r0.6", _hour)
	_minute = pivot(Vector3(0, 0, 0.059))
	box(Vector3(0.008, 0.145, 0.002), Vector3(0, 0.058, 0), "#23211f r0.6", _minute)
	ball(0.008, Vector3(0, 0, 0.061), "#17307f r0.22")
	Hospital.listen_to(self, "loop_hospital_clock", "It is a little behind the others, and catching up.")
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_step)
	add_child(timer)
	timer.start()
	FloorManager.when_complete(_step)


func _step() -> void:
	var hospital := Hospital.of(self)
	var now := int(hospital.minutes()) if hospital != null else Hospital.FIRST_MINUTE
	if now == _shown:
		return
	if _shown >= 0:
		sound("hospital_clock_step", Vector3.ZERO, -14.0)
	_shown = now
	_hour.rotation.z = -TAU * now / 720.0
	_minute.rotation.z = -TAU * (now % 60) / 60.0
