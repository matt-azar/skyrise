class_name HauntedPaperFan
## A paper fan on a stick, with the firm's compliments on it.


static func build() -> Node3D:
	var fan := Node3D.new()
	var paper := PackedVector2Array([Vector2(-0.04, 0.1), Vector2(0.04, 0.1)])
	for i: int in 13:
		var angle := PI * i / 12.0
		paper.append(Vector2(cos(angle) * 0.105, 0.19 + sin(angle) * 0.095))
	Blocks.add_mesh(fan, "Edge", HauntedShapes.prism(paper, 0.002, Blocks.material("#15100f r0.9")), Vector3.ZERO)
	var inner := PackedVector2Array()
	for point: Vector2 in paper:
		inner.append((point - Vector2(0, 0.18)) * 0.92 + Vector2(0, 0.18))
	Blocks.add_mesh(fan, "Paper", HauntedShapes.prism(inner, 0.003, Blocks.material("#e6dcc4 r0.95")), Vector3.ZERO)
	Blocks.add_mesh(fan, "Stick", Blocks.box_mesh(Vector3(0.012, 0.2, 0.005), "#8d6a44 r0.8"), Vector3(0, 0.1, 0))
	for way: float in [0.0, PI]:
		var label := Label3D.new()
		label.text = "MERROW\n& DAUGHTER\nUndertakers" if way == 0.0 else "With our\ncompliments"
		label.font = Lettering.font("serif_bold")
		label.font_size = 48
		label.outline_size = 0
		label.pixel_size = 0.021 / 48.0
		label.modulate = Color("2a1c20")
		label.transform = Transform3D(Basis(Vector3.UP, way), Vector3(0, 0.19, 0.0025 if way == 0.0 else -0.0025))
		label.visibility_range_end = 5.0
		fan.add_child(label)
	return fan
