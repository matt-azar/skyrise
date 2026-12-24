class_name LullOfficeFish
## A mounted lake trout, built from its outline: 19 pounds, or 22 if you ask Gus.

## Along its length from nose to tail: [where, half its height, half its width, how high the middle is].
const RIBS: Array[Array] = [[-0.38, 0.004, 0.004, -0.004], [-0.365, 0.017, 0.013, -0.004], [-0.335, 0.032, 0.022, -0.002], [-0.29, 0.05, 0.032, 0.0], [-0.23, 0.068, 0.04, 0.002], [-0.15, 0.083, 0.045, 0.003], [-0.06, 0.088, 0.045, 0.003],
	[0.03, 0.08, 0.04, 0.004], [0.11, 0.063, 0.031, 0.006], [0.18, 0.044, 0.021, 0.008], [0.23, 0.031, 0.013, 0.01], [0.27, 0.026, 0.008, 0.011]]
const ROUND := 20


static func build(parent: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = 0.22
	skin.metallic = 0.1
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(skin)
	for i: int in RIBS.size():
		for k: int in ROUND + 1:
			var angle := TAU * k / ROUND
			var up := cos(angle)
			tool.set_color(_tint(i, k, up))
			tool.add_vertex(Vector3(float(RIBS[i][0]), float(RIBS[i][3]) + up * float(RIBS[i][1]), sin(angle) * float(RIBS[i][2]) * (1.0 if up < 0.6 else 0.94)))
	for i: int in RIBS.size() - 1:
		for k: int in ROUND:
			var a := i * (ROUND + 1) + k
			var c := a + ROUND + 1
			for corner: int in [a, c, a + 1, a + 1, c, c + 1]:
				tool.add_index(corner)
	var next := RIBS.size() * (ROUND + 1)
	next = _fin(tool, [Vector2(0.262, 0.036), Vector2(0.31, 0.072), Vector2(0.385, 0.112), Vector2(0.362, 0.04), Vector2(0.35, 0.011), Vector2(0.362, -0.018), Vector2(0.385, -0.09), Vector2(0.31, -0.05), Vector2(0.262, -0.014)], Color("4a4a34"), 0.0, next)
	next = _fin(tool, [Vector2(-0.09, 0.086), Vector2(-0.075, 0.142), Vector2(-0.045, 0.148), Vector2(0.0, 0.118), Vector2(0.022, 0.08)], Color("3f4230"), 0.0, next)
	next = _fin(tool, [Vector2(0.155, 0.056), Vector2(0.178, 0.079), Vector2(0.192, 0.072), Vector2(0.185, 0.048)], Color("4a4a34"), 0.0, next)
	next = _fin(tool, [Vector2(0.09, -0.06), Vector2(0.115, -0.115), Vector2(0.145, -0.106), Vector2(0.158, -0.042)], Color("a8603a"), 0.0, next)
	next = _fin(tool, [Vector2(-0.03, -0.08), Vector2(-0.002, -0.124), Vector2(0.026, -0.112), Vector2(0.03, -0.074)], Color("a8603a"), 0.012, next)
	next = _fin(tool, [Vector2(-0.235, -0.045), Vector2(-0.16, -0.098), Vector2(-0.135, -0.086), Vector2(-0.2, -0.03)], Color("a8603a"), 0.045, next)
	tool.generate_normals()
	Blocks.add_mesh(parent, "Fish", tool.commit(), Vector3.ZERO)
	Blocks.add_mesh(parent, "Eye", Shapes.sphere(Vector3(0.019, 0.019, 0.008), Blocks.material("#c9a23a r0.08"), 14), Vector3(-0.333, 0.009, 0.0205))
	Blocks.add_mesh(parent, "Pupil", Shapes.sphere(Vector3(0.0105, 0.0105, 0.006), Blocks.material("#0a0a0a r0.05"), 12), Vector3(-0.334, 0.009, 0.0232))
	var gill := PackedVector3Array()
	for i: int in 9:
		var t := i / 8.0
		gill.append(Vector3(-0.262 + 0.022 * sin(PI * t), 0.042 - 0.085 * t, 0.0365 * sqrt(1.0 - pow(absf(t - 0.5) * 1.35, 2.0))))
	Blocks.add_mesh(parent, "Gill", Shapes.tube(gill, 0.0022, Blocks.material("#2a2c20 r0.4"), 6), Vector3.ZERO)
	Blocks.add_mesh(parent, "Mouth", Shapes.tube(PackedVector3Array([Vector3(-0.379, -0.006, 0.003), Vector3(-0.35, -0.014, 0.0175), Vector3(-0.325, -0.02, 0.0225)]), 0.0016, Blocks.material("#241c18 r0.5"), 6), Vector3.ZERO)
	var spots: Array = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 19
	for i: int in 90: # Pale spots along the flank.
		var x := dice.randf_range(-0.26, 0.24)
		var up := dice.randf_range(-0.35, 0.85)
		var rib := _at(x)
		var size := dice.randf_range(0.003, 0.0065)
		spots.append([Shapes.sphere(Vector3(size, size, 0.0012), Blocks.material("#b9ac7a r0.3"), 6), Transform3D(Basis(Vector3.RIGHT, -asin(up) * 0.7), Vector3(x, rib.z + up * rib.x, sqrt(1.0 - up * up) * rib.y))])
	Blocks.add_mesh(parent, "Spots", LullAlley.joined(spots), Vector3.ZERO)


static func _at(x: float) -> Vector3:
	for i: int in RIBS.size() - 1:
		if x <= float(RIBS[i + 1][0]):
			var t := inverse_lerp(float(RIBS[i][0]), float(RIBS[i + 1][0]), x)
			return Vector3(lerpf(RIBS[i][1], RIBS[i + 1][1], t), lerpf(RIBS[i][2], RIBS[i + 1][2], t), lerpf(RIBS[i][3], RIBS[i + 1][3], t))
	return Vector3.ZERO


static func _tint(rib: int, around: int, up: float) -> Color:
	var back := Color("2c3322")
	var side := Color("6a6a44")
	var belly := Color("d8c8a0")
	var paint := side.lerp(back, smoothstep(0.1, 0.8, up)) if up > 0.0 else side.lerp(belly, smoothstep(0.1, 0.7, -up))
	return paint.darkened(0.08 * float((rib * 5 + around * 3) % 3)).srgb_to_linear()


static func _fin(tool: SurfaceTool, edge: Array[Vector2], tint: Color, z: float, start: int) -> int:
	var middle := Vector2.ZERO
	for point: Vector2 in edge:
		middle += point / edge.size()
	for i: int in edge.size():
		var corner := 0
		for point: Vector2 in [middle, edge[i], edge[(i + 1) % edge.size()]]:
			tool.set_color(tint.lightened(0.15 if point == middle else 0.0).srgb_to_linear())
			tool.add_vertex(Vector3(point.x, point.y, z + (0.006 if point == middle else 0.0)))
			tool.add_index(start + i * 3 + corner)
			corner += 1
	return start + edge.size() * 3
