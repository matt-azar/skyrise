extends Prop
## The master clock that every clock in the station follows. The second hand
## covers half of what is left, then half of that.

const START := 48.0

var _hand: Node3D
var _left := 60.0 - START
var _wait := 1.0


func _ready() -> void:
	cylinder(0.42, 0.06, Vector3(0, 0, 0.03), "#b08a45 r0.3 m1").rotation.x = PI / 2.0
	cylinder(0.385, 0.062, Vector3(0, 0, 0.032), "#e2d8c2 r0.5").rotation.x = PI / 2.0
	for i: int in 60:
		var mark := pivot(Vector3(0, 0, 0.065))
		mark.rotation.z = -TAU * i / 60.0
		var big := i % 5 == 0
		box(Vector3(0.016 if big else 0.005, 0.05 if big else 0.022, 0.002), Vector3(0, 0.345 if big else 0.36, 0), "#14213d r0.6", mark)
	for hour: int in 4:
		words(["12", "3", "6", "9"][hour], 0.085, Vector3(sin(TAU * hour / 4.0) * 0.27, cos(TAU * hour / 4.0) * 0.27, 0.066), Color("#14213d"), "round")
	words("VESPER", 0.045, Vector3(0, 0.13, 0.066), Color("#c9652a"), "round")
	words("MASTER", 0.028, Vector3(0, -0.13, 0.066), Color("#14213d"), "sign")
	_needle(5.0 + 59.0 / 60.0, 12.0, 0.2, 0.026)
	_needle(59.0, 60.0, 0.32, 0.016)
	_hand = pivot(Vector3(0, 0, 0.08))
	box(Vector3(0.006, 0.42, 0.003), Vector3(0, 0.13, 0), "#c9652a r0.5", _hand)
	cylinder(0.018, 0.01, Vector3.ZERO, "#c9652a r0.5", _hand).rotation.x = PI / 2.0
	_point()


func _needle(value: float, of: float, length: float, wide: float) -> void:
	var hand := pivot(Vector3(0, 0, 0.072))
	hand.rotation.z = -TAU * value / of
	box(Vector3(wide, length, 0.003), Vector3(0, length / 2.0 - 0.03, 0), "#14213d r0.5", hand)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += 1.0
	_left /= 2.0 if _left < 4.0 else 1.25
	if _left < 0.01: # Nobody ever sees it go back.
		_left = 60.0 - START
	_point()
	if get_viewport().get_camera_3d() != null and get_viewport().get_camera_3d().global_position.distance_to(global_position) < 6.0:
		sound("click", Vector3(0, 0, 0.1), -26.0, 0.8)


func _point() -> void:
	_hand.rotation.z = -TAU * (60.0 - _left) / 60.0
