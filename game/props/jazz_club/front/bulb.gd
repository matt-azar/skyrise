class_name LullFrontBulb
extends Prop
## A bare bulb on a cord, with a chain. The origin is on the ceiling, and it hangs down.

@export var drop := 1.0
@export var on := true

var _light: OmniLight3D
var _glass: MeshInstance3D
var _dark: MeshInstance3D


func _ready() -> void:
	remember()
	tube([Vector3.ZERO, Vector3(0, -drop, 0)], 0.004, LullFront.BLACK)
	cylinder(0.05, 0.02, Vector3(0, -0.01, 0), LullFront.IRON)
	cylinder(0.02, 0.06, Vector3(0, -drop - 0.03, 0), LullFront.BRASS)
	_glass = ball(0.034, Vector3(0, -drop - 0.09, 0), "#ffe2ac g2.4")
	_dark = ball(0.034, Vector3(0, -drop - 0.09, 0), "#d8d2c2 r0.15")
	tube([Vector3(0.018, -drop - 0.04, 0), Vector3(0.022, -drop - 0.36, 0)], 0.0015, LullFront.BRASS)
	ball(0.008, Vector3(0.022, -drop - 0.37, 0), LullFront.BRASS)
	_light = lamp(Vector3(0, -drop - 0.1, 0), Color("ffd9a0"), 0.9, 4.5)
	handle("Pull the chain", Vector3(0.14, 0.42, 0.14), Vector3(0.02, -drop - 0.22, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, -drop, 0), -8.0, 1.3)
		_show(not on))
	_show(on)


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_glass.visible = now
	_dark.visible = not now


func capture() -> bool:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
