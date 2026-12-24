extends Prop
## A reading lamp with a switch. The shade glows when it is lit.

## How high the bulb is, and how wide the shade.
@export var height := 0.36
@export var shade := 0.3
@export var energy := 1.5
@export var reach := 3.6
@export var color := "#ffc987"
@export var lit := true

var _light: OmniLight3D
var _glow: MeshInstance3D


func _ready() -> void:
	remember()
	_light = lamp(Vector3(0, height - 0.05, 0), Color(color), energy, reach)
	_glow = ball(0.03, Vector3(0, height, 0), "lamp_glow")
	handle("Lamp switch", Vector3(shade, 0.42, shade), Vector3(0, height - 0.12, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, height, 0), -8.0)
		_set_lit(not lit))
	_set_lit(lit)


func capture() -> bool:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func _set_lit(on: bool) -> void:
	lit = on
	_light.visible = on
	_glow.visible = on
