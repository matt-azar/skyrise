class_name LibWallsLamp
extends Prop
## The lamp on Augusta's desk, with blue glass and a chain.

@export var on := true

var _shade: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	_shade = lathe([Vector2(0.13, 0), Vector2(0.14, 0.006), Vector2(0.11, 0.08), Vector2(0.05, 0.115), Vector2(0, 0.115)], Vector3(0, 0.3, 0), "#3f66c4 r0.2 g0.9")
	_light = lamp(Vector3(0.1, 0.34, 0.2), Color("ffcf94"), 1.0, 3.4)
	handle("Pull the chain", Vector3(0.3, 0.44, 0.3), Vector3(0, 0.21, 0), func(_player: Player) -> void:
		sound("lib_walls_chain", Vector3(0.05, 0.2, 0.05), -10.0)
		_show(not on))
	remember()
	_show(on)


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_shade.material_override = Blocks.material("#3f66c4 r0.2 g0.9" if now else "#22355c r0.2")


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
