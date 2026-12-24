extends Prop
## A clock on the wall. It has no works of its own: the one in the office moves it.

var _hands: Array[Node3D] = []


func _ready() -> void:
	part(SchoolKit.picture("sign_clock", Vector2(0.31, 0.31)), Vector3(0, 0, 0.046))
	for i: int in 2:
		_hands.append(pivot(Vector3(0, 0, 0.05 + i * 0.003)))
		var long: float = [0.08, 0.122][i]
		box(Vector3(0.014 - i * 0.005, long, 0.002), Vector3(0, long / 2.0 - 0.014, 0), "#1c1a17 r0.4", _hands[i])
	_find.call_deferred()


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
