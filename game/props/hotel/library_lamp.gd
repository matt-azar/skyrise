extends Prop
## A green-shaded desk lamp with a pull chain.

@export var is_lit := true

const LIT := "#2f9a5c r0.2 g0.55"
const DARK := "#123a26 r0.15"

var _shade: MeshInstance3D
var _bulb: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var outline := PackedVector2Array()
	for i: int in 13:
		outline.append(Vector2(cos(PI * i / 12.0) * 0.075, sin(PI * i / 12.0) * 0.062))
	for i: int in 13:
		outline.append(Vector2(-cos(PI * i / 12.0) * 0.069, sin(PI * i / 12.0) * 0.056))
	_shade = part(Shapes.prism(outline, 0.27, Blocks.material(LIT)), Vector3(0, 0.31, 0.03))
	_shade.rotation.y = PI / 2.0
	_bulb = cylinder(0.014, 0.2, Vector3(0, 0.325, 0.03), "#ffd9a0 g2.5")
	_bulb.rotation.z = PI / 2.0
	_light = lamp(Vector3(0, 0.3, 0.05), Color("ffcf90"), 0.9, 1.9)
	tube([Vector3(0.09, 0.33, 0.06), Vector3(0.09, 0.2, 0.06)], 0.0018, "hotel_gold")
	ball(0.007, Vector3(0.09, 0.197, 0.06), "hotel_gold")
	_handle = handle("", Vector3(0.3, 0.26, 0.2), Vector3(0, 0.29, 0.04), func(_player: Player) -> void:
		sound("switch", Vector3(0, 0.3, 0), -12.0, 1.3)
		_switch(not is_lit))
	_switch(is_lit)


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	is_lit = now
	_light.visible = now
	_bulb.visible = now
	_shade.mesh.surface_set_material(0, Blocks.material(LIT if now else DARK))
	_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"
