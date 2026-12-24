extends Prop
## A lamp with a switch. The shade glows and the light is real.

@export var height := 0.42
## 1 is a desk lamp's shade.
@export var shade_scale := 1.0
@export var tint := "#ffd9a0"
@export var energy := 1.1
@export var reach := 4.0
@export var on := true
@export var title := "Lamp"

var bulb: Vector3

var _light: OmniLight3D
var _warm: MeshInstance3D
var _cold: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	bulb = Vector3(0, height, 0)
	var shade := Vector3(0.16, 0.11, 0.2) * shade_scale # Radius at the bottom and top, and height.
	var outline: Array[Vector2] = [Vector2(shade.x, 0), Vector2(shade.y, shade.z), Vector2(shade.y - 0.004, shade.z), Vector2(shade.x - 0.004, 0)]
	var low := bulb - Vector3(0, shade.z * 0.45, 0)
	_warm = lathe(outline, low, tint + " r0.9 g1.1")
	_cold = lathe(outline, low, "#d9cfb8 r0.9")
	_light = lamp(bulb, Color(tint), energy, reach)
	_handle = handle("", Vector3(shade.x * 2.0, shade.z + 0.2, shade.x * 2.0), bulb, func(_player: Player) -> void:
		on = not on
		sound("click", bulb, -8.0)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_warm.visible = on
	_cold.visible = not on
	_light.visible = on
	_handle.prompt = ("Turn off the " if on else "Turn on the ") + title.to_lower()
