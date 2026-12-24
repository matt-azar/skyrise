extends Prop
## A lamp with a switch. The shade glows when it is on.

## The tall lamp in the listening corner, instead of the one on the desk.
@export var tall := false
@export var energy := 1.2
@export var reach := 3.5

var on := true

var _light: OmniLight3D
var _glow: MeshInstance3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var bulb := Vector3(0.34, 1.44, 0) if tall else Vector3(0, 0.325, 0)
	var switch_at := Vector3(0.08, 0.9, 0) if tall else Vector3(0, 0.21, 0)
	var switch_size := Vector3(0.34, 1.6, 0.26) if tall else Vector3(0.27, 0.42, 0.27)
	_light = lamp(bulb, Color("ffc27a"), energy, reach)
	_glow = ball(0.045 if tall else 0.026, bulb, "#ffcf8a g4")
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_switch = handle("", switch_size, switch_at, func(_player: Player) -> void:
		sound("click", switch_at, -10.0)
		_set_on(not on))
	_set_on(true)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_set_on(bool(state))


func _set_on(now: bool) -> void:
	on = now
	_light.visible = on
	_glow.visible = on
	_switch.prompt = "Turn off the lamp" if on else "Turn on the lamp"
