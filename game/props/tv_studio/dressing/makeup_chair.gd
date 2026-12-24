extends Prop
## A padded chair that turns on its post, with whoever is in it.

const STEP := PI / 4.0

@export var color := "#c9652a r0.45"
@export var high := 0.56

var turned := 0

var _top: Node3D
var _seat: Seat
var _tween: Tween


func _ready() -> void:
	remember()
	_top = pivot(Vector3.ZERO)
	rounded(Vector3(0.5, 0.11, 0.48), 0.045, Vector3(0, high - 0.055, 0.0), color, _top)
	rounded(Vector3(0.46, 0.05, 0.44), 0.02, Vector3(0, high - 0.13, 0.0), "#b08a45 r0.3 m1", _top)
	var back := rounded(Vector3(0.46, 0.5, 0.09), 0.04, Vector3(0, high + 0.33, -0.25), color, _top)
	back.rotation.x = -0.12
	for i: int in 3: # The station's three bands.
		var band := rounded(Vector3(0.465, 0.035, 0.094), 0.015, Vector3(0, high + 0.4 + i * 0.045, -0.2575 - i * 0.0054), ["#c9652a r0.6", "#c79a3a r0.6", "#2f6f73 r0.6"][i], _top)
		band.rotation.x = -0.12
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.24, high - 0.1, 0.12), Vector3(side * 0.31, high - 0.02, 0.12), Vector3(side * 0.31, high + 0.17, 0.1), Vector3(side * 0.31, high + 0.19, -0.1), Vector3(side * 0.24, high + 0.18, -0.24)], 0.012, "chrome", _top)
		rounded(Vector3(0.05, 0.035, 0.28), 0.015, Vector3(side * 0.31, high + 0.205, 0.0), color, _top)
	tube([Vector3(-0.17, high - 0.14, 0.2), Vector3(-0.17, 0.2, 0.36), Vector3(0.17, 0.2, 0.36), Vector3(0.17, high - 0.14, 0.2)], 0.011, "chrome", _top)
	TvWeld.all(_top)
	_seat = Seat.new()
	_seat.position = Vector3(0, high, 0.02)
	_seat.size = Vector3(0.56, 1.1, 0.56)
	_top.add_child(_seat)
	handle("Turn the chair", Vector3(0.24, 0.3, 0.24), Vector3(0, 0.24, 0), func(_player: Player) -> void: _turn(turned + 1))


func capture() -> Variant:
	return turned


func restore(state: Variant) -> void:
	turned = int(state)
	_top.rotation.y = turned * STEP


func _turn(to: int) -> void:
	turned = to
	sound("tv_makeup_ratchet", Vector3(0, 0.4, 0), -16.0, 0.8)
	if _tween != null:
		_tween.kill()
	var before := _top.rotation.y
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(angle: float) -> void:
		if _seat.sitter != null:
			_seat.sitter.yaw += angle - _top.rotation.y
		_top.rotation.y = angle, before, turned * STEP, 0.6)
