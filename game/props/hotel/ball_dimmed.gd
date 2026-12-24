class_name HotelBallDimmed
extends Prop
## Something the lighting board controls: a chandelier or the footlights.

const GROUP := &"hotel_ball_lights"

@export_enum("chandeliers", "footlights") var channel := "chandeliers"

var level := 1.0

var _glow: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group(GROUP)
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color(0.95, 0.88, 0.74)
	_glow.roughness = 0.5
	_glow.emission_enabled = true
	_glow.emission = Color(1, 0.76, 0.46)
	if channel == "chandeliers":
		_build_chandelier()
		_light = lamp(Vector3(0, -1.05, 0), Color(1, 0.82, 0.58), 1.0, 6.5)
	else:
		for i: int in 11:
			_shine(Shapes.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.055, 0.03), Vector2(0.04, 0.07), Vector2(0.0001, 0.085)]), _glow, 12), Vector3(-2.25 + i * 0.45, 0.02, 0.02))
		_light = lamp(Vector3(0, 0.35, 0.5), Color(1, 0.8, 0.55), 1.0, 4.0)
	dim(1.0)


func dim(amount: float) -> void:
	level = amount
	var warm := Color(1, 0.5, 0.2).lerp(Color(1, 0.78, 0.5), amount)
	_glow.emission = warm
	_glow.emission_energy_multiplier = 0.02 + amount * 1.7
	_light.light_color = warm
	_light.light_energy = amount * (2.4 if channel == "chandeliers" else 1.1)
	_light.visible = amount > 0.01


## Three tiers of frosted glass blades around a gold stem.
func _build_chandelier() -> void:
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier: Array in [[0.62, 28, 0.26, -0.62], [0.43, 20, 0.3, -0.8], [0.24, 12, 0.34, -0.99]]:
		for i: int in int(tier[1]):
			var turn := Basis(Vector3.UP, TAU * i / int(tier[1]))
			var blade := Shapes.prism(PackedVector2Array([Vector2(-0.045, float(tier[2])), Vector2(0.045, float(tier[2])), Vector2(0.045, 0.05), Vector2(0, 0), Vector2(-0.045, 0.05)]), 0.012, null)
			blades.append_from(Shapes.loose(blade), 0, Transform3D(turn * Basis(Vector3.RIGHT, 0.12), turn * Vector3(0, float(tier[3]), float(tier[0]))))
	blades.set_material(_glow)
	_shine(blades.commit(), Vector3.ZERO)
	_shine(Shapes.sphere(Vector3.ONE * 0.2, _glow, 16), Vector3(0, -1.05, 0))


func _shine(mesh: Mesh, at: Vector3) -> void:
	part(mesh, at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
