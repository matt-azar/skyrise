extends Prop
## A small lamp with a pull chain.

@export var lit := false

var _shade := StandardMaterial3D.new()
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0.03, 0.03), Vector2(0.045, 0.08), Vector2(0.05, 0.12), Vector2(0.03, 0.18), Vector2(0.01, 0.2), Vector2(0.008, 0.26)], Vector3.ZERO, "#2f6f73 r0.2", self)
	_shade.albedo_color = Color("#e2d0a8")
	_shade.roughness = 0.9
	_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shade.emission = Color("#e2a65c")
	_shade.emission_energy_multiplier = 1.6
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.115
	cone.height = 0.15
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _shade
	part(cone, Vector3(0, 0.33, 0))
	tube([Vector3(0.05, 0.27, 0.03), Vector3(0.05, 0.19, 0.03)], 0.0015, "#b08a45 r0.3 m1")
	_light = lamp(Vector3(0, 0.36, 0.06), Color("#ffcf94"), 1.0, 2.6)
	_handle = handle("", Vector3(0.24, 0.42, 0.24), Vector3(0, 0.21, 0), func(_player: Player) -> void:
		lit = not lit
		sound("switch", Vector3(0, 0.25, 0), -10.0, 1.2)
		_show())
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	_light.visible = lit
	_handle.prompt = "Turn off the lamp" if lit else "Turn on the lamp"
	_shade.emission_enabled = lit
