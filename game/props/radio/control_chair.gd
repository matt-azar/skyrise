extends Prop
## The operator's chair. It turns to face wherever its sitter looks.

const CREAK := 1.1 # Radians turned for each complaint.

var _top: Node3D
var _seat: Seat
var _turned := 0.0


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	rounded(Vector3(0.52, 0.09, 0.5), 0.04, Vector3(0, 0.46, 0), "radio_orange", _top)
	rounded(Vector3(0.47, 0.05, 0.45), 0.024, Vector3(0, 0.505, 0.005), "radio_orange", _top)
	rounded(Vector3(0.4, 0.03, 0.4), 0.012, Vector3(0, 0.405, 0), "radio_walnut", _top)
	var back := pivot(Vector3(0, 0.5, -0.22), _top)
	back.rotation.x = -0.14
	rounded(Vector3(0.5, 0.52, 0.07), 0.034, Vector3(0, 0.34, 0), "radio_orange", back)
	rounded(Vector3(0.47, 0.49, 0.025), 0.012, Vector3(0, 0.34, -0.042), "radio_walnut", back)
	for i: int in 3:
		box(Vector3(0.44, 0.004, 0.004), Vector3(0, 0.22 + i * 0.12, 0.0345), "#6a2c12 r0.9", back)
	box(Vector3(0.07, 0.2, 0.016), Vector3(0, 0.04, -0.045), "chrome", back)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.2, 0.41, 0.06), Vector3(side * 0.295, 0.42, 0.06), Vector3(side * 0.3, 0.63, 0.06)], 0.011, "chrome", _top)
		rounded(Vector3(0.055, 0.03, 0.27), 0.013, Vector3(side * 0.3, 0.645, 0.02), "radio_walnut", _top)
	_seat = find_children("*", "Seat", false)[0] as Seat
	_seat.used.connect(func(_player: Player) -> void:
		_top.rotation.y = 0.0
		sound("radio_ctl_chair", Vector3(0, 0.4, 0), -14.0)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	if _seat.sitter == null:
		set_process(false)
		return
	var goal := wrapf(_seat.sitter.yaw - _seat.facing(), -PI, PI)
	var before := _top.rotation.y
	_top.rotation.y = lerp_angle(before, goal, 1.0 - exp(-5.0 * delta))
	_turned += absf(angle_difference(before, _top.rotation.y))
	if _turned > CREAK:
		_turned = 0.0
		sound("radio_ctl_chair", Vector3(0, 0.4, 0), -24.0, randf_range(0.8, 1.25))
