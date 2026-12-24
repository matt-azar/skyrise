class_name HotelBankersLamp
extends Prop
## A green-shaded desk lamp on a pull chain.

@export var is_on := true

var _glow: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	remember()
	_glow = rounded(Vector3(0.21, 0.012, 0.06), 0.005, Vector3(0, 0.3, 0.02), "#ffe0a0 g3")
	_light = lamp(Vector3(0, 0.24, 0.06), Color("ffcf90"), 0.9, 2.6)
	handle("Pull the lamp chain", Vector3(0.28, 0.4, 0.18), Vector3(0, 0.2, 0.0), func(_player: Player) -> void:
		sound("switch", Vector3(0, 0.3, 0), -10.0, 1.3)
		_switch(not is_on))
	_switch(is_on)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	is_on = now
	_glow.visible = now
	_light.visible = now
