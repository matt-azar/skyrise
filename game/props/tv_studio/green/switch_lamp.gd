extends Prop
## A lamp with a switch: a tall one for the floor or a squat one for a table.

@export var tall := false
@export var tint := "#c9652a r0.35"
@export var on := true
@export var strength := 0.8

var _light: OmniLight3D
var _shade: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var high := 1.42 if tall else 0.27
	if tall:
		AtticKit.lathe(self, [Vector2(0.15, 0), Vector2(0.15, 0.015), Vector2(0.03, 0.03), Vector2(0.012, 0.05), Vector2(0.012, high)], Vector3.ZERO, AtticKit.BRASS)
		AtticKit.lathe(self, [Vector2(0.014, 0.62), Vector2(0.03, 0.68), Vector2(0.03, 0.78), Vector2(0.014, 0.84)], Vector3.ZERO, "wood")
	else:
		AtticKit.lathe(self, [Vector2(0.075, 0), Vector2(0.1, 0.03), Vector2(0.105, 0.09), Vector2(0.06, 0.16), Vector2(0.024, 0.2), Vector2(0.012, 0.22), Vector2(0.012, high)], Vector3.ZERO, tint)
		AtticKit.lathe(self, [Vector2(0.106, 0.075), Vector2(0.107, 0.085), Vector2(0.105, 0.095)], Vector3.ZERO, AtticKit.CREAM_GLOSS)
	AtticKit.fuse(self)
	var wide := 0.24 if tall else 0.17
	_shade = AtticKit.lathe(self, [Vector2(wide, 0), Vector2(wide * 0.78, wide * 1.1), Vector2(wide * 0.77, wide * 1.1), Vector2(wide * 0.985, 0.0)], Vector3(0, high - 0.02, 0), "#e8d0a0 r0.9 g0.9")
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = lamp(Vector3(0, high + wide * 0.5, 0), Color("ffc684"), strength, 4.2 if tall else 3.0)
	_handle = handle("", Vector3(wide * 2.2, high + 0.3 if not tall else 1.0, wide * 2.2), Vector3(0, (high + 0.3) / 2.0 if not tall else high - 0.2, 0), func(_by: Player) -> void:
		on = not on
		sound("switch", Vector3(0, high, 0), -8.0, 1.2)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Turn off the lamp" if on else "Turn on the lamp"
	_light.visible = on
	(_shade.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#e8d0a0 r0.9 g0.9" if on else "#d9cfb8 r0.95"))
