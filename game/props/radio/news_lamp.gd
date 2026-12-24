extends Prop
## An orange mushroom lamp for a desk.

var lit := true

var _shade: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.03, 0.36), Vector2(0.09, 0.352), Vector2(0.15, 0.315), Vector2(0.18, 0.25), Vector2(0.172, 0.25), Vector2(0.142, 0.305), Vector2(0.085, 0.34), Vector2(0.0, 0.345)], Vector3.ZERO, "#d8642a r0.3")
	_light = lamp(Vector3(0, 0.27, 0), Color("ffb060"), 0.9, 3.2)
	_handle = handle("", Vector3(0.3, 0.4, 0.3), Vector3(0, 0.2, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.1, 0), -10.0, 0.8)
		_set_lit(not lit))
	_set_lit(true)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func _set_lit(now: bool) -> void:
	lit = now
	_light.visible = now
	_shade.material_override = Blocks.material("#e87030 r0.3 g0.7") if now else null
	_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"
