extends Prop
## A framed sleeve on the wall, or the gold record.

@export var slug := "moth_lagoon"
@export var gold := false


func _ready() -> void:
	if gold:
		var disc := part(Shapes.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.15, 0), Vector2(0.15, 0.003), Vector2(0.052, 0.003),
				Vector2(0.05, 0.004), Vector2(0.004, 0.004)]), Blocks.material("#d9a441 r0.25 m1"), 64), Vector3(0, 0.36, 0.024))
		disc.rotation.x = PI / 2.0
		for i: int in 7:
			var out := 0.062 + 0.012 * i
			var ring := part(Shapes.lathe(PackedVector2Array([Vector2(out, 0), Vector2(out + 0.0025, 0), Vector2(out + 0.0025, 0.0008),
					Vector2(out, 0.0008)]), Blocks.material("#8a6a24 r0.45 m1"), 64), Vector3(0, 0.36, 0.027))
			ring.rotation.x = PI / 2.0
		for label: Array in [[0.048, "#8c2f22 r0.5", 0.028], [0.006, "#1d1512 r0.9", 0.0285]]:
			cylinder(label[0], 0.001, Vector3(0, 0.36, label[2]), label[1]).rotation.x = PI / 2.0
		words("PRESENTED TO DEL MARROW", 0.022, Vector3(0, 0.145, 0.026), Color("d9b46a"), "sign")
		words("for ten years on the air", 0.016, Vector3(0, 0.115, 0.026), Color("d9b46a"), "serif")
		words("1964 to 1974", 0.012, Vector3(0, 0.09, 0.026), Color("a08850"), "serif")
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	quad.material = SleeveArt.front(slug)
	part(quad, Vector3(0, 0.36, 0.0235))
