extends Prop
## A lamp with a switch.

@export var height := 1.4
@export var energy := 1.3
@export var reach := 4.0
@export var color := "#ffc987"

var lit := true

var _light: OmniLight3D
var _bulb: MeshInstance3D


func _ready() -> void:
	remember()
	_light = lamp(Vector3(0, height, 0), Color(color), energy, reach)
	_bulb = ball(0.045, Vector3(0, height, 0), "lamp_glow")
	handle("Lamp switch", Vector3(0.36, 0.5, 0.36), Vector3(0, height, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, height, 0), -8.0)
		_switch(not lit))


func capture() -> bool:
	return lit


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(on: bool) -> void:
	lit = on
	_light.visible = on
	_bulb.visible = on
