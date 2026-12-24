extends HospitalChildrenProp
## A crib whose side slides down. It is made up, and the pillow is warm.

const RAIL := Vector3(0, 0.78, 0.36)

var is_down := false

var _rail: Node3D
var _handle: Interactable


func _ready() -> void:
	_rail = pivot(RAIL)
	var enamel := "#ece9de r0.22"
	for y: float in [-0.29, 0.29]:
		tube([Vector3(-0.6, y, 0), Vector3(0.6, y, 0)], 0.013, enamel, _rail)
	for i: int in 13:
		tube([Vector3(-0.54 + i * 0.09, -0.29, 0), Vector3(-0.54 + i * 0.09, 0.29, 0)], 0.0065, enamel, _rail)
	for side: float in [-1.0, 1.0]:
		ball(0.017, Vector3(side * 0.6, 0.29, 0), "#b58a3e r0.32 m0.85", _rail)
	_handle = handle("Lower the side", Vector3(1.2, 0.16, 0.12), Vector3(0, 0.27, 0), func(_by: Player) -> void:
		is_down = not is_down
		_handle.prompt = "Raise the side" if is_down else "Lower the side"
		sound(P + "rail_down", RAIL, -8.0, 0.9 if is_down else 1.1)
		create_tween().tween_property(_rail, "position:y", RAIL.y - (0.38 if is_down else 0.0), 0.5).set_trans(Tween.TRANS_BOUNCE), _rail)
	handle("Feel the pillow", Vector3(0.4, 0.14, 0.4), Vector3(-0.42, 0.68, 0), func(_by: Player) -> void:
		sound(P + "puff", Vector3(-0.4, 0.65, 0), -14.0, 1.2)
		say("Warm. Somebody has only just been carried off to be admired."))
