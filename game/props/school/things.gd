class_name SchoolThings
## Small things children leave behind: their shapes, and carrying them.

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func held(id: String, title: String, words: String) -> Held:
	var shape := mesh(id)
	var size := shape.get_aabb().size.max(Vector3.ONE * 0.04)
	var made := Held.new(StringName("school_" + id), title, size)
	Blocks.add_mesh(made, "Mesh", shape, Vector3(0, -shape.get_aabb().position.y, 0))
	made.verb = "Look"
	made.on_use = func(by: Player) -> void: Captions.say(by, words)
	return made


static func mesh(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		_meshes[id] = SchoolKit.join(_pieces(id))
	return _meshes[id]


static func _pieces(id: String) -> Array[Array]:
	var made: Array[Array] = []
	match id:
		"lunchbox":
			made.append([Blocks.rounded_mesh(Vector3(0.23, 0.17, 0.1), 0.02, "#b23a2c r0.35 m0.3"), SchoolKit.at(0, 0.085, 0)])
			made.append([SchoolKit.bar([Vector3(-0.05, 0.17, 0), Vector3(-0.045, 0.2, 0), Vector3(0.045, 0.2, 0), Vector3(0.05, 0.17, 0)], 0.006, "#2b2924 r0.5"), Transform3D.IDENTITY])
			made.append([SchoolKit.picture("sign_heron", Vector2(0.12, 0.12)), SchoolKit.at(0, 0.085, 0.051)])
		"mirror":
			made.append([Blocks.rounded_mesh(Vector3(0.13, 0.17, 0.008), 0.003, "#d98aa0 r0.5"), SchoolKit.at(0, 0.085, 0)])
			made.append([Blocks.box_mesh(Vector3(0.105, 0.145, 0.002), "#dfe6e8 r0.02 m1"), SchoolKit.at(0, 0.085, 0.0045)])
		"nest", "paper":
			for i: int in 5 if id == "paper" else 34:
				var a := i * 2.4
				var far := 0.02 if id == "paper" else 0.05 + 0.05 * float((i * 7) % 5) / 5.0
				var size := Vector3(0.05, 0.045, 0.05) if id == "paper" else Vector3(0.09, 0.006, 0.012)
				made.append([Blocks.box_mesh(size, "#ece6d2 r0.9" if i % 3 else "#dcd3ba r0.9"), SchoolKit.at(sin(a) * far, 0.03 + (i % 6) * 0.007, cos(a) * far, Vector3(0.3 * sin(i * 1.7), a, 0.4 * cos(i * 2.1)))])
		"sneakers":
			for side: float in [-1.0, 1.0]:
				var big := 1.0 if side < 0.0 else 0.8
				var turn := Vector3(0, side * 0.12, 0)
				var x := side * 0.055
				made.append([Blocks.rounded_mesh(Vector3(0.085, 0.022, 0.24) * big, 0.01, "#efeadb r0.7"), SchoolKit.at(x, 0.011, 0, turn)])
				made.append([Blocks.rounded_mesh(Vector3(0.078, 0.05, 0.13) * big, 0.022, "#3a5f86 r0.85"), SchoolKit.at(x, 0.045, 0.045, turn)])
				made.append([Blocks.rounded_mesh(Vector3(0.076, 0.085, 0.11) * big, 0.02, "#3a5f86 r0.85"), SchoolKit.at(x, 0.06, -0.05, turn)])
				made.append([Blocks.box_mesh(Vector3(0.05, 0.004, 0.07) * big, "#efeadb r0.8"), SchoolKit.at(x, 0.072, 0.03, turn)])
		"apple":
			made.append([Shapes.sphere(Vector3(0.075, 0.07, 0.075), Blocks.material("#a8322a r0.3"), 14), SchoolKit.at(0, 0.035, 0)])
			made.append([Shapes.sphere(Vector3(0.035, 0.035, 0.02), Blocks.material("#efe3bd r0.8"), 10), SchoolKit.at(0, 0.036, 0.031)])
			made.append([Blocks.box_mesh(Vector3(0.004, 0.02, 0.004), "#4a3320 r0.8"), SchoolKit.at(0, 0.076, 0, Vector3(0, 0, 0.3))])
		"mitten", "mitten_left":
			var side := 1.0 if id == "mitten" else -1.0
			made.append([Blocks.rounded_mesh(Vector3(0.085, 0.022, 0.12), 0.01, "#b23a2c r1"), SchoolKit.at(0, 0.011, -0.02)])
			made.append([Blocks.rounded_mesh(Vector3(0.03, 0.02, 0.06), 0.009, "#b23a2c r1"), SchoolKit.at(-side * 0.052, 0.011, 0.0, Vector3(0, side * 0.5, 0))])
			made.append([Blocks.rounded_mesh(Vector3(0.078, 0.026, 0.05), 0.01, "#efe6d0 r1"), SchoolKit.at(0, 0.013, 0.06)])
		"umbrella":
			made.append([Shapes.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.03, 0.12), Vector2(0.035, 0.3), Vector2(0.012, 0.42), Vector2(0, 0.42)]), Blocks.material("#e0b040 r0.35"), 10), SchoolKit.at(0, 0, 0)])
			made.append([SchoolKit.bar([Vector3(0, 0.42, 0), Vector3(0, 0.52, 0), Vector3(0.015, 0.545, 0), Vector3(0.04, 0.545, 0), Vector3(0.052, 0.52, 0)], 0.007, "#2b2924 r0.4"), Transform3D.IDENTITY])
		"book":
			made.append([Blocks.box_mesh(Vector3(0.17, 0.022, 0.21), "#efe8d6 r0.9"), SchoolKit.at(0.002, 0.0135, 0)])
			for y: float in [0.0015, 0.0255]:
				made.append([Blocks.box_mesh(Vector3(0.18, 0.003, 0.22), "#3f6555 r0.6"), SchoolKit.at(0, y, 0)])
			made.append([Blocks.box_mesh(Vector3(0.003, 0.027, 0.22), "#3f6555 r0.6"), SchoolKit.at(-0.09, 0.0135, 0)])
			made.append([SchoolKit.picture("book_0", Vector2(0.15, 0.15)), SchoolKit.at(0.0, 0.0273, 0, Vector3(-PI / 2.0, 0, 0))])
		"jar":
			made.append([Blocks.cylinder_mesh(Vector3(0.085, 0.12, 0.085), "#cfe0dc r0.05 a0.25"), SchoolKit.at(0, 0.06, 0)])
			made.append([Blocks.cylinder_mesh(Vector3(0.088, 0.016, 0.088), "#c8b04a r0.3 m0.8"), SchoolKit.at(0, 0.128, 0)])
			made.append([SchoolKit.bar([Vector3(-0.02, 0.004, 0), Vector3(0.0, 0.06, 0.01), Vector3(0.025, 0.1, 0)], 0.003, "#6b4a2c r0.9", 5), Transform3D.IDENTITY])
		"ruler":
			made.append([Blocks.box_mesh(Vector3(0.03, 0.004, 0.305), "#d9ab62 r0.5"), SchoolKit.at(0, 0.002, 0)])
			for i: int in 13:
				made.append([Blocks.box_mesh(Vector3(0.012, 0.0006, 0.001), "#2b2924 r0.6"), SchoolKit.at(-0.009, 0.0043, -0.145 + i * 0.0242)])
		"hanger":
			made.append([SchoolKit.bar([Vector3(0, 0.02, 0), Vector3(0.14, -0.06, 0), Vector3(-0.14, -0.06, 0), Vector3(0, 0.02, 0), Vector3(0, 0.045, 0), Vector3(0.016, 0.065, 0), Vector3(0, 0.082, 0), Vector3(-0.014, 0.07, 0)], 0.0022, "#a9aca8 r0.3 m0.8", 5), Transform3D.IDENTITY])
		"pencil":
			made.append([Blocks.cylinder_mesh(Vector3(0.008, 0.13, 0.008), "#e0a92e r0.4"), SchoolKit.at(0, 0.004, 0, Vector3(PI / 2.0, 0, 0))])
			made.append([Blocks.cylinder_mesh(Vector3(0.0082, 0.014, 0.0082), "#d98aa0 r0.8"), SchoolKit.at(0, 0.004, 0.071, Vector3(PI / 2.0, 0, 0))])
		"sock":
			made.append([Blocks.rounded_mesh(Vector3(0.07, 0.02, 0.15), 0.009, "#ecebe4 r1"), SchoolKit.at(0, 0.01, 0)])
			made.append([Blocks.rounded_mesh(Vector3(0.11, 0.02, 0.07), 0.009, "#ecebe4 r1"), SchoolKit.at(0.03, 0.01, 0.075)])
			made.append([Blocks.box_mesh(Vector3(0.071, 0.021, 0.012), "#b23a2c r1"), SchoolKit.at(0, 0.01, -0.055)])
		"whistle":
			made.append([Blocks.cylinder_mesh(Vector3(0.026, 0.02, 0.026), SchoolKit.CHROME), SchoolKit.at(0, 0.013, 0, Vector3(0, 0, PI / 2.0))])
			made.append([Blocks.box_mesh(Vector3(0.018, 0.01, 0.035), SchoolKit.CHROME), SchoolKit.at(0, 0.02, 0.022)])
		"glasses":
			for side: float in [-1.0, 1.0]:
				made.append([SchoolKit.bar(_ring(Vector3(side * 0.028, 0.02, 0), 0.021), 0.0018, "#5b3a28 r0.4", 5), Transform3D.IDENTITY])
				made.append([Blocks.box_mesh(Vector3(0.0025, 0.003, 0.1), "#5b3a28 r0.4"), SchoolKit.at(side * 0.05, 0.024, -0.05)])
		"tooth":
			made.append([Blocks.box_mesh(Vector3(0.09, 0.003, 0.06), "#f0e8d0 r0.9"), SchoolKit.at(0, 0.0015, 0)])
			made.append([Shapes.sphere(Vector3(0.012, 0.012, 0.012), Blocks.material("#fbf6e6 r0.3"), 8), SchoolKit.at(0.01, 0.008, 0.005)])
		"milk":
			made.append([Blocks.box_mesh(Vector3(0.062, 0.085, 0.062), "#eef0ea r0.55"), SchoolKit.at(0, 0.0425, 0)])
			made.append([Blocks.box_mesh(Vector3(0.0628, 0.03, 0.0628), "#3a6f9c r0.55"), SchoolKit.at(0, 0.03, 0)])
			made.append([Shapes.prism(PackedVector2Array([Vector2(-0.031, 0), Vector2(0.031, 0), Vector2(0.002, 0.028), Vector2(0.002, 0.042), Vector2(-0.002, 0.042), Vector2(-0.002, 0.028)]), 0.062, Blocks.material("#eef0ea r0.55")), SchoolKit.at(0, 0.085, 0)])
		"sheet":
			made.append([Blocks.box_mesh(Vector3(0.21, 0.002, 0.27), "#f3efe2 r0.9"), SchoolKit.at(0, 0.001, 0)])
		"eraser":
			made.append([Blocks.rounded_mesh(Vector3(0.14, 0.022, 0.05), 0.004, "#a87c44 r0.7"), SchoolKit.at(0, 0.031, 0)])
			made.append([Blocks.box_mesh(Vector3(0.138, 0.02, 0.048), "#3b3a3a r1"), SchoolKit.at(0, 0.01, 0)])
		"recorder":
			made.append([Shapes.lathe(PackedVector2Array([Vector2(0.008, 0), Vector2(0.012, 0.01), Vector2(0.0115, 0.2), Vector2(0.014, 0.205), Vector2(0.014, 0.23), Vector2(0.0125, 0.24), Vector2(0.013, 0.29), Vector2(0.006, 0.325), Vector2(0, 0.325)]), Blocks.material("#e8dcb8 r0.35"), 14), Transform3D.IDENTITY])
			for i: int in 7:
				made.append([Blocks.cylinder_mesh(Vector3(0.007, 0.002, 0.007), "#3a2a18 r0.9"), SchoolKit.at(0, 0.04 + i * 0.023, 0.0118, Vector3(PI / 2.0, 0, 0))])
		"pass":
			made.append([Blocks.rounded_mesh(Vector3(0.13, 0.13, 0.014), 0.004, "#c9975a r0.6"), SchoolKit.at(0, 0.18, 0)])
			made.append([Blocks.rounded_mesh(Vector3(0.036, 0.13, 0.014), 0.004, "#c9975a r0.6"), SchoolKit.at(0, 0.055, 0)])
			made.append([SchoolKit.picture("sign_pass", Vector2(0.12, 0.12)), SchoolKit.at(0, 0.18, 0.0075)])
		_:
			push_error("No school thing called " + id)
			made.append([Blocks.box_mesh(Vector3.ONE * 0.05, "#808080"), Transform3D.IDENTITY])
	return made


static func _ring(middle: Vector3, radius: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 17:
		path.append(middle + Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * radius)
	return path
