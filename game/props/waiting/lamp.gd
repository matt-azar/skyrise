extends Prop
## A desk lamp with a pull.

@export var is_on := true

var _bulb: OmniLight3D
var _shade: MeshInstance3D


func _ready() -> void:
	remember()
	_shade = part(Shapes.lathe(PackedVector2Array([Vector2(0.05, 0.42), Vector2(0.115, 0.29), Vector2(0.112, 0.288), Vector2(0.047, 0.417)]), Blocks.material("#d98a4a r0.7"), 20), Vector3.ZERO)
	_bulb = lamp(Vector3(0, 0.3, 0), Color("ffc27a"), 0.9, 2.6)
	handle("Pull the lamp's cord", Vector3(0.24, 0.4, 0.24), Vector3(0, 0.24, 0), func(_player: Player) -> void:
		is_on = not is_on
		sound("click", Vector3(0, 0.3, 0), -10.0, 0.9)
		_show())
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _show() -> void:
	_bulb.visible = is_on
	(_shade.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#f0a45c r0.7 g0.9" if is_on else "#b87a48 r0.7"))
