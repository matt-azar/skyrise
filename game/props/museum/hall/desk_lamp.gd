extends Prop
## A brass desk lamp with a green glass shade and a pull chain.

var lit := true

var _light: OmniLight3D
var _shade: MeshInstance3D
var _bulb: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0.085, 0), Vector2(0.085, 0.012), Vector2(0.03, 0.028), Vector2(0.011, 0.04), Vector2(0.011, 0.3), Vector2(0, 0.3)], Vector3.ZERO, "museum_brass")
	tube([Vector3(0, 0.29, 0), Vector3(0, 0.35, -0.01), Vector3(0, 0.37, 0.03)], 0.008, "museum_brass")
	_shade = rounded(Vector3(0.27, 0.075, 0.12), 0.034, Vector3(0, 0.35, 0.05), "#1f6a48 r0.15 g0.9")
	_bulb = rounded(Vector3(0.24, 0.02, 0.09), 0.009, Vector3(0, 0.312, 0.05), "#ffe2a8 g3")
	tube([Vector3(0.09, 0.32, 0.09), Vector3(0.09, 0.22, 0.09)], 0.0022, "museum_brass")
	ball(0.007, Vector3(0.09, 0.216, 0.09), "museum_brass")
	_light = lamp(Vector3(0, 0.25, 0.08), Color(1.0, 0.82, 0.55), 0.9, 2.6)
	_handle = handle("", Vector3(0.3, 0.42, 0.22), Vector3(0, 0.21, 0.04), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.3, 0), -8.0)
		_switch(not lit))
	_switch(lit)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	lit = now
	_light.visible = now
	_bulb.visible = now
	_shade.mesh.surface_set_material(0, Blocks.material("#1f6a48 r0.15 g0.9" if now else "#12402c r0.15"))
	_handle.prompt = "Turn off lamp" if now else "Turn on lamp"
