extends Prop
## Heavy curtains over a motel window, drawn or open.

@export var wide := 1.7
@export var drawn := false

var _halves: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * (wide / 2.0 + 0.06), 0, 0))
		part(RestStopParts.mesh("drapes", "half"), Vector3.ZERO, half)
		half.scale.x = -side
		_halves.append(half)
	part(RestStopParts.mesh("drapes", "rod"), Vector3.ZERO)
	_handle = handle("", Vector3(wide * 0.9, 1.4, 0.12), Vector3.ZERO, func(_player: Player) -> void:
		drawn = not drawn
		sound("reststop_curtain", Vector3.ZERO, -8.0, 0.9)
		_show(false))
	_show(true)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	drawn = bool(state)
	_show(true)


func _show(instant: bool) -> void:
	_handle.prompt = "Open the curtains" if drawn else "Close the curtains"
	var width := (wide / 2.0 + 0.08) if drawn else wide * 0.2
	for half: Node3D in _halves:
		var to := Vector3(signf(half.scale.x) * width, 1, 1)
		if instant:
			half.scale = to
		else:
			create_tween().tween_property(half, "scale", to, 0.7).set_trans(Tween.TRANS_SINE)
