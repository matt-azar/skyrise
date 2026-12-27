extends Prop
## The glowing part of the subway's lamps. The light itself is baked, except when
## the basement's power is off, and then there is none.

const WARM := "#ffd59a r0.4 g3.2"
const COLD := "#8f8878 r0.35"

@export_enum("chandelier", "bracket", "globe", "shade") var style := "chandelier"
## A burnt out one.
@export var dead := false

static var _meshes: Dictionary[String, Mesh] = {}

var _glow: MeshInstance3D


func _ready() -> void:
	if not _meshes.has(style):
		_meshes[style] = _make()
	_glow = part(_meshes[style], Vector3.ZERO)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var basement := Basement.of(self)
	basement.power_changed.connect(_show)
	_show(basement.power())
	if style == "bracket" and not dead:
		add_to_group(&"subway_lamps") # The train finds the ones it passes.


func _show(power: bool) -> void:
	_glow.material_override = Blocks.material(WARM if power and not dead else COLD)


func _make() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bulb := Shapes.lathe(PackedVector2Array([Vector2(0, -0.1), Vector2(0.026, -0.085), Vector2(0.036, -0.055), Vector2(0.014, 0.02), Vector2(0, 0.02)]), null, 10)
	match style:
		"chandelier":
			for i: int in 8:
				tool.append_from(Shapes.loose(bulb), 0, Transform3D(Basis.IDENTITY, Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 0.45 + Vector3.UP * 0.02))
		"bracket":
			tool.append_from(Shapes.loose(bulb), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.2)))
		"globe":
			tool.append_from(Shapes.loose(Shapes.sphere(Vector3.ONE * 0.26, null, 16)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0.26)))
		"shade":
			tool.append_from(Shapes.loose(bulb), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)))
	return tool.commit()
