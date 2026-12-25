extends Prop
## A clock on the wall. It has no works of its own: the one in the office moves it.

var _hands: Array[Node3D] = []


func _ready() -> void:
	part(SchoolKit.shape("walls/small", "Clock"), Vector3.ZERO)
	part(SchoolKit.disc("sign_clock", 0.32), Vector3(0, 0, 0.046))
	for i: int in 2:
		_hands.append(pivot(Vector3(0, 0, 0.049 + i * 0.003)))
		part(SchoolKit.shape("walls/small", ["HourHand", "MinuteHand"][i]), Vector3.ZERO, _hands[i])
	FloorManager.when_complete(_find)


func _find() -> void:
	var school := School.of(self)
	if school == null:
		_show(School.START)
		return
	_show(school.now)
	school.minute_passed.connect(func(now: int) -> void:
		_show(now)
		var player := SchoolKit.player(self)
		if player != null and player.global_position.distance_to(global_position) < 12.0:
			sound("school_clunk", Vector3.ZERO, -15.0, randf_range(0.97, 1.03)))


func _show(now: int) -> void:
	_hands[0].rotation.z = -TAU * (now % 720) / 720.0
	_hands[1].rotation.z = -TAU * (now % 60) / 60.0
