extends YellowProp
## The standing lamp in the quiet room.

const UP := Vector3(0, 1.42, 0)

var is_on := true

var _shade: MeshInstance3D
var _bulb: MeshInstance3D
var _lit: ShaderMaterial
var _unlit: ShaderMaterial
var _cold: ShaderMaterial


func _ready() -> void:
	remember()
	piece("furniture/lamp")
	piece("furniture/shade_trim")
	_shade = piece("furniture/shade")
	_lit = YellowLook.paint(Color(0.95, 0.72, 0.42), 0.0, 1.25)
	_unlit = YellowLook.paint(Color(0.80, 0.70, 0.52), 0.0, 0.0)
	_cold = YellowLook.paint(Color(0.86, 0.84, 0.76), 0.3)
	_bulb = ball(0.033, UP - Vector3(0, 0.01, 0), "#fff0d0 r0.5 g2.5")
	handle("Turn the lamp off", Vector3(0.46, 0.5, 0.46), Vector3(0, 1.36, 0), func(_by: Player) -> void: switch(not is_on))
	FloorManager.when_complete(switch.bind(true, true))


func switch(on: bool, silent := false) -> void:
	is_on = on
	if not silent:
		sound("click", UP, -10.0)
	_shade.material_override = _lit if on else _unlit
	_bulb.material_override = null if on else _cold
	(get_children().filter(func(one: Node) -> bool: return one is Interactable)[0] as Interactable).prompt = "Turn the lamp off" if on else "Turn the lamp on"
	yellow().light.set_lamp("quiet", global_position, 1.25 if on else 0.0, 10.0)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	FloorManager.when_complete(switch.bind(bool(state), true))
