extends PenthouseKitchenProp
## A standing or table lamp with its own switch. The shade is made here so it
## can go dark.

@export var standing := false
@export var lit := true

var _shade: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	if standing:
		_shade = lathe([Vector2(0, 0.1), Vector2(0.17, 0.125), Vector2(0.18, 0.15), Vector2(0, 0.18)], Vector3(0, 1.57, 0), "#ffffff")
		_light = lamp(Vector3(0, 1.95, 0), Color("ffc07a"), 0.9, 4.5)
		_handle = handle("", Vector3(0.3, 1.3, 0.3), Vector3(0, 1.15, 0), _switch)
	else:
		_shade = lathe([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.12, 0.07), Vector2(0.09, 0.07), Vector2(0.09, 0.13), Vector2(0.06, 0.13), Vector2(0.06, 0.18), Vector2(0, 0.18)], Vector3(0, 0.25, 0), "#ffffff")
		_light = lamp(Vector3(0, 0.45, 0.12), Color("ffc07a"), 0.6, 3.0)
		_handle = handle("", Vector3(0.26, 0.46, 0.26), Vector3(0, 0.23, 0), _switch)
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _switch(_player: Player) -> void:
	lit = not lit
	sound("click", _handle.position, -10.0, 1.2)
	_show()


func _show() -> void:
	_handle.prompt = "Turn off the lamp" if lit else "Turn on the lamp"
	_light.visible = lit
	_shade.material_override = Blocks.material("#ffd9a0 r0.5 g1.6" if lit else "#d8cdb0 r0.4")
