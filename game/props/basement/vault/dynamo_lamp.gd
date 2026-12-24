class_name VaultDynamoLamp
extends Prop
## A caged bulkhead lamp on the shelter's own circuit, and a ribbon on the vent
## beside it. Dead until somebody cranks the blower or starts the generator.
## Faces +Z.

@export var energy := 1.5
@export var reach := 8.0

var _light: OmniLight3D
var _glass: MeshInstance3D
var _ribbon: MeshInstance3D
var _glow: StandardMaterial3D
var _level := 0.0


func _ready() -> void:
	add_to_group(&"vault_dynamo_lamps")
	cylinder(0.1, 0.05, Vector3(0, 0, 0.025), "#e2b834 r0.5").rotation.x = PI / 2.0
	for i: int in 4:
		var bar := tube([Vector3(-0.085, 0, 0.05), Vector3(-0.07, 0, 0.13), Vector3(0, 0, 0.16), Vector3(0.07, 0, 0.13), Vector3(0.085, 0, 0.05)], 0.004, "#3a423a r0.5")
		bar.rotation.z = i * PI / 4.0
	BarMesh.merge(self)
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color("d8d2b0")
	_glow.emission_enabled = true
	_glow.emission = Color("ffc860")
	_glass = ball(0.062, Vector3(0, 0, 0.07), "#d8d2b0 r0.3")
	_glass.material_override = _glow
	_light = lamp(Vector3(0, -0.05, 0.35), Color("ffc060"), 0.0, reach)
	_light.distance_fade_begin = 34.0
	_light.distance_fade_length = 8.0
	FloorManager.when_complete(show_level.bind(0.0))


func show_level(level: float) -> void:
	_level = level
	_light.visible = level > 0.01
	_light.light_energy = energy * level
	_light.light_color = Color("ff9a3c").lerp(Color("ffe4b0"), level)
	_glow.emission_energy_multiplier = 3.0 * level


func level_now() -> float:
	return _level
