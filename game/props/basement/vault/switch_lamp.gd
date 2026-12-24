class_name VaultLamp
extends Prop
## A lamp or light box with its own switch. The still parts are the prop's boxes.

@export var glow_size := Vector3(0.2, 0.02, 0.2)
@export var glow_at := Vector3(0, 0.3, 0)
@export var color := Color("ffdca0")
@export var energy := 1.0
@export var reach := 3.0
@export var light_at := Vector3(0, 0.25, 0.1)
@export var hold_size := Vector3(0.24, 0.4, 0.24)
@export var hold_at := Vector3(0, 0.2, 0)
@export var title := "lamp"
@export var is_on := false

var _light: OmniLight3D
var _glow: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_glow = box(glow_size, glow_at, "#%s r0.4 g1.6" % color.to_html(false))
	_light = lamp(light_at, color, energy, reach)
	_light.distance_fade_begin = 9.0
	_light.distance_fade_length = 4.0
	_handle = handle("", hold_size, hold_at, func(_player: Player) -> void:
		is_on = not is_on
		sound("switch", hold_at, -12.0)
		_show())
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _show())
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _show() -> void:
	var lit := is_on and Basement.of(self).power()
	_light.visible = lit
	_glow.material_override = null if lit else Blocks.material("#6a675c r0.5")
	_handle.prompt = "Turn %s the %s" % ["off" if is_on else "on", title]
