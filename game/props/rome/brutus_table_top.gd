extends Prop
## The carved face of the garden table: the four winds, and the sunrise of each month.


func _ready() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://art/pictures/rome_brutus/table.webp") as Texture2D
	stone.roughness = 0.75
	stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_normal(Vector3.UP)
	const SIDES := 48
	for i: int in SIDES:
		for point: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / SIDES), Vector2.from_angle(TAU * (i + 1) / SIDES)]:
			made.set_uv(point * 0.49 + Vector2(0.5, 0.5))
			made.add_vertex(Vector3(point.x, 0, point.y) * 0.635)
	made.set_material(stone)
	part(made.commit(), Vector3.ZERO)
