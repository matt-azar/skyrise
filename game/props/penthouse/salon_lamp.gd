extends Prop
## The switch, shade and light of a lamp. Its stand is the prop's boxes.

## "table" has a stepped shade over the bulb, "floor" throws light at the ceiling.
@export var style := "table"
@export var is_on := true
## How far the light carries.
@export var reach := 0.0

var _shade: StandardMaterial3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_shade = StandardMaterial3D.new()
	_shade.albedo_color = Color(0.85, 0.74, 0.55)
	_shade.emission = Color(1.0, 0.68, 0.36)
	_shade.roughness = 0.8
	_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	if style == "floor":
		for step: Array in [[0.1, 1.53], [0.16, 1.6], [0.23, 1.67]]:
			var radius: float = step[0]
			lathe([Vector2(radius - 0.05, 0), Vector2(radius, 0.02), Vector2(radius + 0.03, 0.07)], Vector3(0, step[1], 0), "pent_brass").material_override = _shade
			lathe([Vector2(radius + 0.028, 0.066), Vector2(radius + 0.034, 0.066), Vector2(radius + 0.034, 0.074), Vector2(radius + 0.028, 0.074)], Vector3(0, step[1], 0), "pent_brass")
		_light = lamp(Vector3(0, 1.95, 0), Color("ffc07a"), 1.5, reach if reach > 0.0 else 5.0)
		_handle = handle("", Vector3(0.3, 0.75, 0.3), Vector3(0, 1.45, 0), _pressed)
	else:
		for step: Array in [[0.19, 0.3], [0.15, 0.38], [0.105, 0.45]]:
			var radius: float = step[0]
			lathe([Vector2(radius, 0), Vector2(radius - 0.012, 0.08), Vector2(radius - 0.045, 0.08)], Vector3(0, step[1], 0), "pent_brass").material_override = _shade
			lathe([Vector2(radius - 0.002, 0), Vector2(radius + 0.004, 0), Vector2(radius + 0.004, 0.008), Vector2(radius - 0.002, 0.008)], Vector3(0, step[1], 0), "pent_brass")
		cylinder(0.062, 0.006, Vector3(0, 0.53, 0), "pent_brass")
		ball(0.014, Vector3(0, 0.547, 0), "pent_brass")
		tube([Vector3(0.05, 0.31, 0.04), Vector3(0.05, 0.22, 0.04)], 0.002, "pent_brass")
		ball(0.008, Vector3(0.05, 0.215, 0.04), "pent_brass")
		_light = lamp(Vector3(0, 0.42, 0.12), Color("ffc07a"), 1.1, reach if reach > 0.0 else 3.6)
		_handle = handle("", Vector3(0.36, 0.5, 0.36), Vector3(0, 0.3, 0), _pressed)
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _pressed(_player: Player) -> void:
	is_on = not is_on
	sound("penthouse_switch", Vector3(0, 0.3, 0), -16.0, 1.5)
	_show()


func _show() -> void:
	_handle.prompt = "Turn off the lamp" if is_on else "Turn on the lamp"
	_light.visible = is_on
	_shade.emission_enabled = is_on
	_shade.emission_energy_multiplier = 2.2
