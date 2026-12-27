extends Prop
## A battery lamp on the wall, facing +Z. It comes on when the basement's power
## goes off.

const PAINT := "#b9b7a6 r0.5"

@export var energy := 1.6
@export var reach := 11.0

var _heads: Array[MeshInstance3D] = []
var _light: OmniLight3D


func _ready() -> void:
	# A steel battery box on a bracket, with louvres, a test button and two lamps on stems.
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.36, 0.22, 0.012), 0.004, Vector3(0, 0, 0.006), "#3b3d3a r0.5 m0.5")
	made.rounded(Vector3(0.33, 0.19, 0.082), 0.018, Vector3(0, 0, 0.051), PAINT)
	made.rounded(Vector3(0.3, 0.16, 0.008), 0.004, Vector3(0, 0, 0.093), PAINT)
	for i: int in 5:
		made.rounded(Vector3(0.14, 0.008, 0.006), 0.002, Vector3(-0.055, 0.035 - i * 0.022, 0.098), "#2c2d2a r0.6")
	made.cylinder(0.014, 0.012, Vector3(0.075, 0.025, 0.099), "#7c1f16 r0.35", Vector3(90, 0, 0), 10)
	made.cylinder(0.02, 0.006, Vector3(0.075, 0.025, 0.098), "#a9aca9 r0.3 m0.8", Vector3(90, 0, 0), 10)
	made.box(Vector3(0.012, 0.012, 0.004), Vector3(0.12, -0.055, 0.098), "#4dff7a r0.4 g2")
	for x: float in [-0.165, 0.165]:
		for y: float in [-0.095, 0.095]:
			made.cylinder(0.008, 0.008, Vector3(x, y, 0.014), "#a9aca9 r0.3 m0.8", Vector3(90, 0, 0), 8)
	for side: float in [-1.0, 1.0]:
		made.tube(PackedVector3Array([Vector3(side * 0.09, 0.09, 0.05), Vector3(side * 0.1, 0.13, 0.05), Vector3(side * 0.1, 0.14, 0.06)]), 0.011, "#a9aca9 r0.3 m0.8", 6)
		var turn := Vector3(rad_to_deg(PI / 2.0 + 0.35), rad_to_deg(side * 0.5), 0)
		var at := Vector3(side * 0.1, 0.145, 0.065)
		made.lathe([Vector2(0, -0.04), Vector2(0.026, -0.036), Vector2(0.046, -0.016), Vector2(0.056, 0.018), Vector2(0.061, 0.022), Vector2(0.061, 0.032), Vector2(0.052, 0.032), Vector2(0.048, 0.02)], at, PAINT, turn, 16)
		var lens := BowlingAssembly.new()
		lens.lathe([Vector2(0.05, 0), Vector2(0.036, 0.011), Vector2(0.016, 0.017), Vector2(0, 0.018)], Vector3.ZERO, "#d8d2c0 r0.15", Vector3.ZERO, 16)
		var glass := part(lens.build(), at + Basis.from_euler(Vector3(PI / 2.0 + 0.35, side * 0.5, 0)) * Vector3(0, 0.02, 0))
		glass.rotation = Vector3(PI / 2.0 + 0.35, side * 0.5, 0)
		_heads.append(glass)
	part(made.build(), Vector3.ZERO)
	_light = lamp(Vector3(0, 0.05, 0.4), Color("ffd9a0"), energy, reach)
	var basement := Basement.of(self)
	basement.power_changed.connect(_show)
	_show(basement.power())


func _show(power: bool) -> void:
	_light.visible = not power
	for lens: MeshInstance3D in _heads:
		lens.material_override = null if power else Blocks.material("#fff0d0 r0.3 g4")
