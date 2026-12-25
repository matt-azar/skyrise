class_name LibStacksLamp
extends Prop
## A small brass lamp with a blue glass shade and a chain. Its light is paint.

@export var on := true

var _shade: MeshInstance3D
var _bulb: MeshInstance3D


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.105, 0), Vector2(0.108, 0.006), Vector2(0.08, 0.05), Vector2(0.03, 0.078), Vector2(0.012, 0.085), Vector2(0, 0.086)], Vector3(0, 0.315, 0.075), "#3f66c4 r0.2 g0.9")
	_bulb = ball(0.028, Vector3(0, 0.325, 0.075), "#ffd9a0 g2.6")
	lathe([Vector2(0, 0.03), Vector2(0.07, 0.02), Vector2(0.1, 0.002)], Vector3(0, 0.313, 0.075), "#efe6cf r0.5", self)
	tube([Vector3(0.05, 0.32, 0.075), Vector3(0.05, 0.22, 0.075)], 0.0015, "lib_brass_loose")
	ball(0.006, Vector3(0.05, 0.215, 0.075), "lib_brass_loose")
	handle("Pull the chain", Vector3(0.24, 0.34, 0.24), Vector3(0, 0.24, 0.05), func(_player: Player) -> void:
		sound("lib_stacks_bulb_on" if not on else "lib_stacks_bulb_off", Vector3(0, 0.3, 0), -10.0)
		_show(not on))
	_show(on)


func _show(now: bool) -> void:
	on = now
	_shade.material_override = null if now else Blocks.material("#22355c r0.15")
	_bulb.material_override = null if now else Blocks.material("#b9b09a r0.2")


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
