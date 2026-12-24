extends Prop
## The club's badge in glazed tiles, for the bottom of the pool. It lies flat,
## its top toward -Z, with the origin at its middle.

const ACROSS := 2.6
const SIDES := 64

static var _tiles: StandardMaterial3D


func _ready() -> void:
	if _tiles == null:
		_tiles = StandardMaterial3D.new()
		_tiles.albedo_texture = load("res://art/textures/gym_graphics/mosaic.webp")
		_tiles.roughness = 0.2
		_tiles.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in SIDES:
		for point: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / SIDES), Vector2.from_angle(TAU * (i + 1) / SIDES)]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(0.5, 0.5) + point / 2.0)
			tool.add_vertex(Vector3(point.x, 0, point.y) * ACROSS / 2.0)
	var laid := part(tool.commit(), Vector3.ZERO)
	laid.material_override = _tiles
	laid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
