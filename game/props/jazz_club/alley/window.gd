extends Prop
## A lit window over the lane, with its blind half down and a plant on the sill.


func _ready() -> void:
	box(Vector3(0.98, 0.6, 0.004), Vector3(0, 1.08, 0.075), "#d9a860 g0.42 r0.9")
	ball(0.012, Vector3(0, 0.75, 0.079), "#6a4a2a r0.6")
	var leaves := pivot(Vector3(0.42, 0.12, 0.14))
	for i: int in 9:
		var leaf := part(Shapes.prism(PackedVector2Array([Vector2(-0.016, 0), Vector2(0.016, 0), Vector2(0.02, 0.08), Vector2(0, 0.15), Vector2(-0.02, 0.08)]), 0.003, Blocks.material("#2f4a30 r0.6")), Vector3.ZERO, leaves)
		leaf.rotation = Vector3(0.35 + 0.1 * (i % 3), i * 2.4, 0)
