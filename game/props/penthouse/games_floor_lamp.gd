extends Prop
## A tall lamp beside the card table.

var _light: OmniLight3D
var _shade: MeshInstance3D


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.2, 1.4), Vector2(0.15, 1.6), Vector2(0.14, 1.605), Vector2(0.11, 1.68), Vector2(0.1, 1.68), Vector2(0.19, 1.4)], Vector3.ZERO, "lamp_glow")
	_light = lamp(Vector3(0, 1.56, 0), Color("ffc07a"), 1.0, 3.6)
	handle("Switch the lamp", Vector3(0.42, 0.6, 0.42), Vector3(0, 1.42, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 1.4, 0), -10.0)
		_shine(not _light.visible))


func capture() -> Variant:
	return _light.visible


func restore(state: Variant) -> void:
	_shine(bool(state))


func _shine(now: bool) -> void:
	_light.visible = now
	_shade.material_override = null if now else Blocks.material("pent_cream")
