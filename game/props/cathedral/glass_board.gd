extends Prop
## Two drawings by French glaziers of the 1800s, for a Last Supper and a Nativity, pinned up.

const SHEETS: Array[Array] = [["cartoon_supper.jpg", Vector2(0.78, 1.045)], ["cartoon_nativity.jpg", Vector2(0.72, 1.12)]]


func _ready() -> void:
	for i: int in 4: # Two on each side
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(CathedralGlassThings.SHOP + String(SHEETS[i % 2][0]))
		paint.roughness = 0.95
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		var sheet := part(CathedralGlassThings.quad(SHEETS[i % 2][1], paint), Vector3(-0.4 + i % 2 * 0.8, 1.38, 0.024 if i < 2 else -0.024))
		sheet.rotation = Vector3(0, 0.0 if i < 2 else PI, 0.012 - i % 2 * 0.03)
