extends Prop
## A desk lamp with a switch on its foot. The still parts are in the prop's data.

@export var bulb := Vector3(0.1, 0.33, 0.06)
@export var on := true

var _light: OmniLight3D
var _glow: StandardMaterial3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_light = lamp(bulb + Vector3(0, -0.06, 0.02), Color("ffcf90"), 0.7, 2.6)
	var globe := ball(0.026, bulb, "#fff0d0 r0.3 g1.4")
	_glow = globe.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	globe.material_override = _glow
	_handle = handle("", Vector3(0.24, 0.4, 0.22), Vector3(0.04, 0.2, 0.02), func(_player: Player) -> void:
		sound("switch", Vector3.ZERO, -12.0, 1.2)
		_show(not on))
	_show(on)


func capture() -> bool:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	on = now
	_light.visible = on
	_glow.emission_energy_multiplier = 2.4 if on else 0.02
	_handle.prompt = "Turn off the lamp" if on else "Turn on the lamp"
