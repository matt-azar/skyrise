extends Prop
## A green desk lamp with a switch.

@export var on := true

const BULB := Vector3(0, 0.31, 0)

var _light: OmniLight3D
var _glow: MeshInstance3D
var _switch: Interactable


func _ready() -> void:
	remember()
	_light = lamp(BULB, Color("ffc27a"), 1.0, 3.0)
	_glow = ball(0.026, BULB, "#ffcf8a g4")
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_switch = handle("", Vector3(0.25, 0.4, 0.25), Vector3(0, 0.2, 0), func(_player: Player) -> void:
		sound("click", BULB, -10.0)
		_set_on(not on))
	_switch.name = "Switch"
	_set_on(on)


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	_set_on(bool(state.get("on", on)))


func _set_on(now: bool) -> void:
	on = now
	_light.visible = on
	_glow.visible = on
	_switch.prompt = "Turn off the lamp" if on else "Turn on the lamp"
