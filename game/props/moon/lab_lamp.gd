extends Prop
## The lamp by the microscope.

var on := true
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_bulb = ball(0.026, Vector3(0, 0.385, 0.11), "#ffe9c4 g2")
	_light = lamp(Vector3(0, 0.3, 0.16), Color("ffd9a6"), 0.7, 2.6)
	_handle = handle("Turn off the lamp", Vector3(0.2, 0.5, 0.26), Vector3(0, 0.25, 0.05), func(_player: Player) -> void:
		_show(not on)
		sound("click", Vector3(0, 0.4, 0.1), -10.0))
	remember()


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_bulb.visible = now
	_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
