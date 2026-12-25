extends Prop
## A swivel chair on casters with somebody's name taped to the back. It turns to
## face wherever its sitter looks.

@export var owner_name := "LAMB"

var _top: Node3D
var _seat: Seat


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	rounded(Vector3(0.48, 0.08, 0.46), 0.036, Vector3(0, 0.455, 0), "#d2571e r0.6", _top)
	rounded(Vector3(0.4, 0.025, 0.38), 0.01, Vector3(0, 0.405, 0), "#dfe2dc r0.45", _top)
	var back := pivot(Vector3(0, 0.5, -0.2), _top)
	back.rotation.x = -0.12
	rounded(Vector3(0.42, 0.32, 0.055), 0.026, Vector3(0, 0.3, 0), "#d2571e r0.6", back)
	rounded(Vector3(0.44, 0.34, 0.022), 0.01, Vector3(0, 0.3, -0.032), "#dfe2dc r0.45", back)
	box(Vector3(0.06, 0.24, 0.012), Vector3(0, 0.06, -0.04), "#b4b9bb r0.38 m0.75", back)
	rounded(Vector3(0.2, 0.045, 0.004), 0.0015, Vector3(0, 0.38, -0.0445), "#2a2d2e r0.7", back)
	if not owner_name.is_empty():
		words(owner_name, 0.027, Vector3(0, 0.38, -0.0475), Color("eef0ea"), "sign", back).rotation.y = PI
	_seat = find_children("*", "Seat", false)[0] as Seat
	_seat.used.connect(func(_player: Player) -> void:
		sound("radio_ctl_chair", Vector3(0, 0.4, 0), -16.0)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	if _seat.sitter == null:
		set_process(false)
		return
	_top.rotation.y = lerp_angle(_top.rotation.y, wrapf(_seat.sitter.yaw - _seat.facing(), -PI, PI), 1.0 - exp(-5.0 * delta))
