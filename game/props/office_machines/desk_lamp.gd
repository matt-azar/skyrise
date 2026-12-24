extends Prop
## A desk lamp that switches on and off.

@export var on := true

var _handle: Interactable

@onready var _bulb: MeshInstance3D = $Bulb
@onready var _light: SpotLight3D = $Light


func _ready() -> void:
	remember()
	_handle = handle("", Vector3(0.2, 0.2, 0.24), Vector3(0, 0.73, -0.18), func(_player: Player) -> void:
		sound("click", _bulb.position, -8.0, 0.8 if on else 1.0)
		_switch(not on))
	Blocks.add_shape(_handle, "Arm", Vector3(0.1, 0.62, 0.12), Vector3(0, -0.38, 0.2))
	_switch(on)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	on = now
	_light.visible = now
	_bulb.material_override = null if now else Blocks.material("#e8e2d4 r0.3")
	_handle.prompt = "Switch off the lamp" if now else "Switch on the lamp"
