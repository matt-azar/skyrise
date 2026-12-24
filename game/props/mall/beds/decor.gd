extends Prop
## The window with the tall bed in it, the posters and the paper clouds at
## Perchance. It stands at the middle of the floor, in plan coordinates.

const Painter := preload("res://game/props/mall/golf/painter.gd")


func _ready() -> void:
	var p := Painter.new()
	_tall_bed(p)
	for spot: Vector2 in [Vector2(-8.0, -11.4), Vector2(-3.6, -12.0), Vector2(0.0, -9.6), Vector2(3.4, -12.0), Vector2(8.0, -11.4)]:
		_cloud(p, Vector3(spot.x, 3.12, spot.y))
	_posters(p)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.85
	part(p.commit(paint), Vector3.ZERO)
	words("PERCHANCE", 0.52, Vector3(0, 3.28, -7.27), Color("ffd9a0") * 1.5, "script").double_sided = false
	words("BEDS   *   BEDDING   *   PILLOWS", 0.1, Vector3(0, 2.9, -7.27), Color("58e0d8"), "sign").double_sided = false
	for word: Array in [["nine mattresses", 0.15, Vector3(-4.95, 0.7, -7.6)], ["THE PEA", 0.07, Vector3(-6.15, 0.24, -7.585)]]:
		var label := words(word[0], word[1], word[2], Color("ffd890"), "script" if word[1] > 0.1 else "sign")
		label.double_sided = false


## Nine mattresses and a pea.
func _tall_bed(p: Painter) -> void:
	p.rounded(Vector3(4.0, 0.32, 0.7), 0.03, Vector3(-5.8, 0.16, -7.93), "#4a2246")
	var tints: Array[String] = ["#d86c9c", "#f6f0e6", "#1f8a86", "#f0b040", "#eaa888", "#6a3a62", "#58b8c0", "#f6f0e6", "#d86c9c"]
	for i: int in tints.size():
		var off := Vector3(sin(i * 2.1) * 0.05, 0.42 + i * 0.165, sin(i * 1.3) * 0.02)
		p.rounded(Vector3(1.75, 0.155, 0.56), 0.05, Vector3(-6.4, 0, -7.95) + off, tints[i])
		for z: float in [-0.283, 0.283]:
			p.box(Vector3(1.66, 0.012, 0.006), Vector3(-6.4, 0, -7.95 + z) + off, "#fff8ec" if i % 2 == 0 else "#d8a8b8")
	p.rounded(Vector3(0.5, 0.13, 0.36), 0.06, Vector3(-7.0, 1.92, -7.95), "#ffffff", 1.0, Vector3(0, 0, 5))
	p.ball(Vector3.ONE * 0.05, Vector3(-5.5, 0.345, -7.72), "#4ab030")
	for x: float in [-5.42, -5.16]: # The ladder up.
		p.tube([Vector3(x, 0.32, -7.62), Vector3(x - 0.06, 2.0, -7.74)] as Array[Vector3], 0.016, "#c08a50", 1.0, 8)
	for i: int in 8:
		p.tube([Vector3(-5.43 - i * 0.007, 0.52 + i * 0.19, -7.635 - i * 0.013), Vector3(-5.17 - i * 0.007, 0.52 + i * 0.19, -7.635 - i * 0.013)] as Array[Vector3], 0.012, "#c08a50", 1.0, 6)
	# A moon to go with it.
	var moon := PackedVector2Array()
	for i: int in 25:
		moon.append(Vector2.from_angle(deg_to_rad(60.0 + i * 10.0)) * 0.46)
	for i: int in range(24, -1, -1):
		moon.append(Vector2(0.2, 0.0) + Vector2.from_angle(deg_to_rad(76.0 + i * 8.68)) * 0.385)
	p.prism(moon, 0.07, Vector3(-4.5, 1.75, -7.9), "#ffe2a0", 1.0, Vector3(0, 0, -12))
	p.tube([Vector3(-4.55, 2.18, -7.9), Vector3(-4.55, 3.74, -7.9)] as Array[Vector3], 0.004, "#8a8080", 1.0, 4)
	for i: int in 7:
		var at := Vector3(-7.6 + i * 0.58, 2.45 + 0.17 * sin(i * 2.4), -7.95 + 0.1 * cos(i * 3.0))
		p.prism(Painter.star(0.08), 0.03, at, "#ffe2a0", 1.0, Vector3(0, i * 25 - 60, 0))
		p.tube([at, Vector3(at.x, 3.74, at.z)] as Array[Vector3], 0.003, "#8a8080", 1.0, 4)


func _cloud(p: Painter, at: Vector3) -> void:
	for puff: Vector4 in [Vector4(0, 0, 0, 0.5), Vector4(-0.32, -0.04, 0.05, 0.38), Vector4(0.33, -0.03, -0.04, 0.4), Vector4(0.12, 0.08, 0.18, 0.36), Vector4(-0.14, 0.06, -0.18, 0.36), Vector4(0.57, -0.08, 0.02, 0.24), Vector4(-0.55, -0.09, 0.0, 0.22)]:
		p.ball(Vector3(puff.w, puff.w * 0.72, puff.w), at + Vector3(puff.x, puff.y, puff.z), "#fff4ea", 1.0, 16)
	p.tube([at + Vector3.UP * 0.15, Vector3(at.x, 3.74, at.z)] as Array[Vector3], 0.005, "#d8c8c0", 1.0, 4)


## Place, which way it faces, and the picture.
func _posters(p: Painter) -> void:
	for poster: Array in [
			[Vector3(-10.035, 1.75, -13.4), 90.0, "MATTRESSES", "SIX KINDS TO TRY", "#1f8a86", 0], [Vector3(10.035, 1.75, -13.3), -90.0, "8 HOURS", "THE SLEEP YOU NEED", "#4a2246", 1],
			[Vector3(-9.0, 1.7, -7.31), 180.0, "BED FRAMES", "WOOD AND STEEL", "#d86c9c", 2], [Vector3(9.0, 1.7, -7.31), 180.0, "DELIVERY", "FREE IN THE CITY", "#f0b040", 3],
			[Vector3(-2.7, 1.7, -7.31), 180.0, "TRY ONE", "BEFORE YOU BUY", "#eaa888", 1], [Vector3(2.7, 1.7, -7.31), 180.0, "SPRING", "SALE", "#58b8c0", 4]]:
		var turn := Basis(Vector3.UP, deg_to_rad(poster[1]))
		var piece := Painter.new()
		piece.box(Vector3(0.98, 1.36, 0.02), Vector3(0, 0, 0.012), "#3a2030")
		piece.box(Vector3(0.92, 1.3, 0.022), Vector3(0, 0, 0.014), "#f4e6d4")
		piece.box(Vector3(0.84, 0.82, 0.024), Vector3(0, 0.18, 0.015), poster[4])
		match int(poster[5]):
			0: # Someone's horizon.
				piece.rod(0.2, 0.004, Vector3(0.0, 0.12, 0.028), "#ffd890", 1.0, Vector3(90, 0, 0), 32)
				piece.box(Vector3(0.84, 0.36, 0.006), Vector3(0, -0.05, 0.029), "#eaa888")
				for i: int in 4:
					piece.box(Vector3(0.6 - i * 0.12, 0.012, 0.004), Vector3(0, 0.08 - i * 0.05, 0.033), "#ffd890")
			1: # A clock with a pillow.
				piece.rod(0.25, 0.004, Vector3(0, 0.2, 0.028), "#f4e6d4", 1.0, Vector3(90, 0, 0), 36)
				for i: int in 12:
					var way := Vector2.from_angle(TAU * i / 12.0)
					piece.rod(0.012, 0.005, Vector3(way.x * 0.21, 0.2 + way.y * 0.21, 0.03), "#d86c9c", 1.0, Vector3(90, 0, 0), 10)
				piece.box(Vector3(0.018, 0.15, 0.004), Vector3(0, 0.265, 0.032), "#3a2030")
				piece.box(Vector3(0.11, 0.018, 0.004), Vector3(0.05, 0.2, 0.032), "#3a2030")
			2: # A floor.
				for i: int in 5:
					piece.box(Vector3(0.84, 0.014, 0.004), Vector3(0, -0.02 - i * i * 0.011, 0.028), "#4a2246")
				piece.prism(PackedVector2Array([Vector2(-0.16, 0.0), Vector2(0.16, 0.0), Vector2(0.12, 0.05), Vector2(-0.12, 0.05)]), 0.004, Vector3(0, 0.16, 0.028), "#f4e6d4")
			3: # The ceiling.
				for puff: Vector3 in [Vector3(-0.12, 0.2, 0.13), Vector3(0.05, 0.25, 0.17), Vector3(0.2, 0.19, 0.11), Vector3(0.04, 0.15, 0.13)]:
					piece.rod(puff.z, 0.004, Vector3(puff.x, puff.y, 0.028 + puff.z * 0.005), "#ffffff", 1.0, Vector3(90, 0, 0), 28)
			4: # Springs.
				for i: int in 3:
					var path: Array[Vector3] = []
					for j: int in 33:
						path.append(Vector3(-0.24 + i * 0.24 + cos(j * 0.8) * 0.07, 0.0 + j * 0.0125 * (1.0 - i * 0.22), 0.036 + sin(j * 0.8) * 0.008))
					piece.tube(path, 0.008, "#4a2246", 1.0, 6)
		var arrays := piece.commit(null).surface_get_arrays(0)
		p._points.append_array(Transform3D(turn, poster[0]) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		p._normals.append_array(Transform3D(turn, Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		p._colors.append_array(arrays[Mesh.ARRAY_COLOR])
		for line: Array in [[poster[2], 0.12, -0.37, "#3a2030", "round"], [poster[3], 0.062, -0.5, "#a03860", "sign"]]:
			var label := words(line[0], line[1], (poster[0] as Vector3) + turn * Vector3(0, line[2], 0.028), Color(String(line[3])), line[4])
			label.basis = turn
			label.double_sided = false
			label.visibility_range_end = 14.0
