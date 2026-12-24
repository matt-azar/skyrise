extends YellowProp
## The standing lamp in the quiet room. The room keeps it on.

const UP := Vector3(0, 1.42, 0)

var is_on := true

var _shade: MeshInstance3D
var _lit: ShaderMaterial
var _unlit: ShaderMaterial


func _ready() -> void:
	remember()
	lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.014), Vector2(0.03, 0.03), Vector2(0.012, 0.05), Vector2(0.0, 0.05)], Vector3.ZERO, "#8a6a34 r0.35 m0.6")
	cylinder(0.011, 1.32, Vector3(0, 0.68, 0), "#8a6a34 r0.35 m0.6")
	_shade = lathe([Vector2(0.215, 0.0), Vector2(0.14, 0.27), Vector2(0.137, 0.27), Vector2(0.212, 0.0), Vector2(0.215, 0.0)], Vector3(0, 1.3, 0), "yellow_paper")
	_lit = YellowLook.paint(Color(0.95, 0.72, 0.42), 0.0, 1.25)
	_unlit = YellowLook.paint(Color(0.80, 0.70, 0.52), 0.0, 0.0)
	ball(0.035, UP - Vector3(0, 0.02, 0), "#fff0d0 r0.5 g2.5")
	tube([Vector3(0.06, 1.31, 0), Vector3(0.06, 1.12, 0)], 0.0015, "#8a6a34 r0.4")
	handle("Turn the lamp off", Vector3(0.46, 0.5, 0.46), Vector3(0, 1.36, 0), func(_by: Player) -> void: switch(not is_on))
	FloorManager.when_complete(switch.bind(true, true))
	every(4.0, func() -> void:
		if not is_on and player_distance() > 7.0:
			switch(true, true))


func switch(on: bool, silent := false) -> void:
	is_on = on
	if not silent:
		sound("click", UP, -10.0)
	_shade.material_override = _lit if on else _unlit
	(get_children().filter(func(one: Node) -> bool: return one is Interactable)[0] as Interactable).prompt = "Turn the lamp off" if on else "Turn the lamp on"
	yellow().light.set_lamp("quiet", global_position, 1.25 if on else 0.0, 10.0)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	FloorManager.when_complete(switch.bind(bool(state), true))
