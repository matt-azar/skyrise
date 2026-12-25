extends HospitalXrayProp
## A cobalt reading lamp with a chain.

@export var on := true

var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _handle: Interactable


func _ready() -> void:
	var shade := pivot(Vector3(0, 0.355, 0.15))
	shade.rotation.x = 0.25
	lathe([Vector2(0.095, 0), Vector2(0.092, 0.004), Vector2(0.070, 0.050), Vector2(0.030, 0.085), Vector2(0.022, 0.10), Vector2(0, 0.10)], Vector3(0, -0.06, 0), BLUE, shade)
	_bulb = StandardMaterial3D.new()
	_bulb.albedo_color = Color("fff0d0")
	_bulb.emission_enabled = true
	_bulb.emission = Color("ffdca0")
	ball(0.028, Vector3(0, -0.045, 0), "#fff0d0 r0.3", shade).material_override = _bulb
	_light = lamp(Vector3(0, 0.27, 0.17), Color("ffd9a0"), 0.7, 2.4)
	_handle = handle("", Vector3(0.22, 0.26, 0.22), Vector3(0, 0.32, 0.12), func(_player: Player) -> void:
		sound("hospital_xray_switch", Vector3(0, 0.3, 0.1), -8.0, 1.2)
		_show(not on))
	remember()
	_show(on)


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_bulb.emission_energy_multiplier = 2.0 if now else 0.0
	_handle.prompt = "Switch off the lamp" if now else "Switch on the lamp"


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("on", on)))
