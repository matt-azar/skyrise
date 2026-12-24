extends Prop
## A brass desk lamp with a green shade and a chain.

var lit := false

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _shade: MeshInstance3D


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.155, 0.0), Vector2(0.15, 0.03), Vector2(0.07, 0.1), Vector2(0.03, 0.112), Vector2(0, 0.112)], Vector3(0.02, 0.33, 0), "#1f6a4c r0.25")
	_bulb = lathe([Vector2(0.0, 0.0), Vector2(0.148, 0.001), Vector2(0.0, 0.002)], Vector3(0.02, 0.335, 0), "#ffe2ac g2")
	tube([Vector3(0.1, 0.34, 0.06), Vector3(0.1, 0.24, 0.062)], 0.0015, "pent_brass")
	ball(0.007, Vector3(0.1, 0.235, 0.062), "pent_brass")
	_light = lamp(Vector3(0.02, 0.31, 0), Color("ffd29a"), 0.9, 2.4)
	handle("Pull the lamp's chain", Vector3(0.32, 0.34, 0.3), Vector3(0.02, 0.32, 0), func(_player: Player) -> void:
		_switch(not lit)
		sound("click", Vector3(0, 0.3, 0), -8.0, 1.2))
	_switch(false)


func capture() -> bool:
	return lit


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	lit = now
	_light.visible = now
	_bulb.visible = now
	_shade.material_override = Blocks.material("#2f8f66 r0.25 g0.35" if now else "#1f6a4c r0.25")
