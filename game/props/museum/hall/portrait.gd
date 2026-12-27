extends Prop
## Rubens Peale with a Geranium, by his brother Rembrandt, in a gilt frame.
## tools/museum/portrait.py fetches it.

const PICTURE := "res://art/textures/museum_portrait/rubens_peale.webp"
const SIZE := Vector2(1.0, 1.175)


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PICTURE) as Texture2D
	paint.roughness = 0.45
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 0, 0.022))
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.11, SIZE.y + 0.2, 0.06), 0.02, Vector3(side * (SIZE.x / 2.0 + 0.05), 0, 0.03), "#9a7434 r0.4 m0.7")
		rounded(Vector3(SIZE.x + 0.2, 0.11, 0.06), 0.02, Vector3(0, side * (SIZE.y / 2.0 + 0.05), 0.03), "#9a7434 r0.4 m0.7")
	box(Vector3(0.4, 0.06, 0.01), Vector3(0, -SIZE.y / 2.0 - 0.05, 0.063), "museum_brass")
	words("RUBENS PEALE, BY REMBRANDT PEALE, 1801", 0.0135, Vector3(0, -SIZE.y / 2.0 - 0.05, 0.07), Color("2a1c12"), "serif_bold")
	# A picture light over the frame.
	tube([Vector3(0, SIZE.y / 2.0 + 0.08, 0.05), Vector3(0, SIZE.y / 2.0 + 0.16, 0.12), Vector3(0, SIZE.y / 2.0 + 0.15, 0.2)], 0.009, "museum_brass")
	rounded(Vector3(0.42, 0.045, 0.045), 0.02, Vector3(0, SIZE.y / 2.0 + 0.14, 0.21), "museum_brass")
	lamp(Vector3(0, SIZE.y / 2.0 + 0.05, 0.42), Color(1.0, 0.84, 0.6), 0.7, 1.9)
