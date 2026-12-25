extends Prop
## Two of the aisle windows as full drawings, pinned up. The letters say which glass goes where.

const SHEET := Vector2(0.74, 1.13)


func _ready() -> void:
	for i: int in 4: # Two on each side
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(CathedralGlassThings.SHOP + ["cartoon_aisle_4.jpg", "cartoon_aisle_6.jpg"][i % 2])
		paint.roughness = 0.95
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		var sheet := part(CathedralGlassThings.quad(SHEET, paint), Vector3(-0.4 + i % 2 * 0.8, 1.38, 0.024 if i < 2 else -0.024))
		sheet.rotation = Vector3(0, 0.0 if i < 2 else PI, 0.012 - i % 2 * 0.03)
