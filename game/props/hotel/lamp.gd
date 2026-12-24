extends Prop
## A lamp to switch on and off. The stand is the prop's boxes.

@export var on := true

## The shade's [radius, height] outline, and how high it sits.
var shade: Array[Vector2] = [Vector2(0.155, 0), Vector2(0.15, 0.012), Vector2(0.1, 0.17), Vector2(0.075, 0.2)]
var shade_at := 0.3
var reach := 3.4
var energy := 0.9

var _shade: MeshInstance3D
var _light: OmniLight3D
var _switch: Interactable


func _ready() -> void:
	remember()
	_shade = lathe(shade, Vector3(0, shade_at, 0), "hotel_shade")
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low := shade[0]
	var high := shade[-1]
	lathe([Vector2(low.x - 0.004, 0), Vector2(low.x + 0.003, 0), Vector2(low.x + 0.003, 0.008), Vector2(low.x - 0.004, 0.008)], Vector3(0, shade_at, 0), "hotel_gold")
	lathe([Vector2(0, 0), Vector2(high.x, 0), Vector2(high.x, 0.006), Vector2(0.008, 0.012), Vector2(0.011, 0.03), Vector2(0, 0.04)], Vector3(0, shade_at + high.y, 0), "hotel_gold")
	cylinder(0.0015, 0.11, Vector3(low.x * 0.45, shade_at - 0.03, low.x * 0.45), "hotel_gold")
	ball(0.007, Vector3(low.x * 0.45, shade_at - 0.09, low.x * 0.45), "hotel_gold")
	_light = lamp(Vector3(0, shade_at + 0.08, 0), Color("#ffc887"), energy, reach)
	_switch = handle("", Vector3(low.x * 2.0, high.y + 0.16, low.x * 2.0), Vector3(0, shade_at + high.y / 2.0 - 0.04, 0), _on_used)
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _on_used(_player: Player) -> void:
	on = not on
	sound("switch", Vector3(0, shade_at, 0), -12.0, 1.25)
	_show()


func _show() -> void:
	_light.visible = on
	_shade.material_override = null if on else Blocks.material("#cdb991 r0.9")
	_switch.prompt = "Turn off the lamp" if on else "Turn on the lamp"
