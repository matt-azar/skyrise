extends Prop
## A lamp with a switch, or a ceiling light with its switch by the door.

@export var bulb := Vector3(0, 0.42, 0)
@export var color := "#ffc98a"
@export var energy := 1.4
@export var reach := 5.0
@export var on := true
@export var title := "lamp"
@export var grip := Vector3(0.3, 0.5, 0.3)
@export var grip_at := Vector3(0, 0.3, 0)
## The shade, or "" for a lamp whose glass is in its boxes.
@export var shade := 0.14

var _light: OmniLight3D
var _shade: MeshInstance3D
var _handle: Interactable
var _halo: MeshInstance3D


func _ready() -> void:
	remember()
	_light = lamp(bulb, Color(color), energy, reach)
	if shade > 0.0:
		_shade = lathe([Vector2(shade, -shade * 0.8), Vector2(shade * 0.72, shade * 0.8)], bulb, "#f0dcb8 r0.9")
	_handle = handle("", grip, grip_at, func(_player: Player) -> void:
		on = not on
		sound("reststop_toggle", grip_at, -10.0, 1.2)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_light.visible = on
	_handle.prompt = "Turn %s the %s" % ["off" if on else "on", title]
	if _shade != null:
		_shade.material_override = Blocks.material(color + " r0.9 g1.1") if on else null
