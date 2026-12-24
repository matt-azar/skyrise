extends Prop
## A small brass lamp on a bent neck, for reading a script in the dark.

@export var on := true

var _bulb: MeshInstance3D
var _lamp: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_bulb = ball(0.02, Vector3(0, 0.285, 0.115), "#ffd9a0 g3")
	_lamp = lamp(Vector3(0, 0.24, 0.13), Color("#ffce8c"), 0.5, 1.7)
	_handle = handle("", Vector3(0.16, 0.36, 0.26), Vector3(0, 0.18, 0.04), func(_player: Player) -> void:
		on = not on
		sound("switch", Vector3(0, 0.05, 0), -12.0, 1.3)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_lamp.visible = on
	_bulb.material_override = Blocks.material("#ffd9a0 g3" if on else "#8a8272 r0.4")
	_handle.prompt = "Turn off the lamp" if on else "Turn on the lamp"
