extends Prop
## A swivel chair on casters with somebody's name taped to the back. It turns to
## face wherever its sitter looks.

@export var owner_name := "LAMB"

var _top: Node3D
var _seat: Seat


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	MoonControlParts.add(self, "top", Vector3.ZERO, _top, 1.0, "chair")
	if not owner_name.is_empty():
		words(owner_name, 0.024, Vector3(0, 0.872, -0.2715), Color("2a2d2e"), "sign", _top).rotation.y = PI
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
