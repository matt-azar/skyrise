class_name HospitalPharmacyContents
## What lies in a drawer. The space is 0.29 wide, 0.12 high and 0.34 deep, with the
## middle of its floor at the origin and the front at +Z.


static func make(kind: String, color: String, seed_number: int) -> Node3D:
	var whole := Node3D.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number * 31 + 5
	var dull := color + " r0.85"
	match kind:
		"powder":
			_put(whole, Shapes.sphere(Vector3(0.28, 0.1, 0.33), Blocks.material(dull), 18), Vector3(0, 0.022, 0))
			_put(whole, Shapes.sphere(Vector3(0.15, 0.07, 0.17), Blocks.material(dull), 14), Vector3(0.04, 0.052, -0.05))
			var scoop := _put(whole, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.004), Vector2(0.024, 0.016), Vector2(0.022, 0.016), Vector2(0.016, 0.006), Vector2(0, 0.003)]), Blocks.material(HospitalPharmacy.BRASS), 12), Vector3(-0.05, 0.07, 0.06))
			scoop.rotation = Vector3(0.3, 0, 0.2)
			_put(whole, Shapes.tube(PackedVector3Array([Vector3(-0.05, 0.084, 0.08), Vector3(-0.055, 0.1, 0.13)]), 0.003, Blocks.material(HospitalPharmacy.BRASS), 6), Vector3.ZERO)
		"leaves":
			_put(whole, Shapes.sphere(Vector3(0.28, 0.08, 0.33), Blocks.material("#%s r0.95" % Color(color).darkened(0.35).to_html(false)), 14), Vector3(0, 0.02, 0))
			_many(whole, Shapes.sphere(Vector3(0.032, 0.003, 0.018), Blocks.material(dull), 8), 90, dice, 0.045, 0.075, true)
		"sticks":
			_many(whole, Blocks.cylinder_mesh(Vector3(0.009, 0.15, 0.009), dull), 34, dice, 0.012, 0.055, false, Vector3(PI / 2.0, 0, 0))
		"balls":
			_many(whole, Shapes.sphere(Vector3(0.032, 0.03, 0.032), Blocks.material(color + " r0.5"), 9), 62, dice, 0.014, 0.05, true)
		"corks":
			_many(whole, Shapes.lathe(PackedVector2Array([Vector2(0, -0.014), Vector2(0.01, -0.014), Vector2(0.013, 0.014), Vector2(0, 0.014)]), Blocks.material(dull), 10), 55, dice, 0.014, 0.055, true)
		"rings":
			_many(whole, _hoop(0.017, 0.003, color), 60, dice, 0.006, 0.04, true)
		"papers":
			for i: int in 9:
				var sheet := _put(whole, Blocks.box_mesh(Vector3(0.17, 0.002, 0.24), "#%s r0.9" % Color(color).darkened(dice.randf_range(0, 0.09)).to_html(false)), Vector3(dice.randf_range(-0.02, 0.02), 0.012 + i * 0.004, dice.randf_range(-0.02, 0.02)))
				sheet.rotation.y = dice.randf_range(-0.12, 0.12)
		"string":
			var path := PackedVector3Array()
			for i: int in 90:
				var turn := i * 0.42
				var wide := 0.035 + 0.075 * (0.5 + 0.5 * sin(i * 0.11))
				path.append(Vector3(cos(turn) * wide, 0.01 + i * 0.0004, sin(turn) * wide * 1.15))
			_put(whole, Shapes.tube(path, 0.0028, Blocks.material(dull), 5), Vector3.ZERO)
		"key":
			var hoop := _put(whole, _hoop(0.017, 0.0035, color + " r0.35 m0.8"), Vector3(-0.03, 0.008, 0.02))
			hoop.rotation.y = 0.3
			_put(whole, Shapes.tube(PackedVector3Array([Vector3(-0.014, 0.008, 0.012), Vector3(0.055, 0.008, -0.02)]), 0.003, Blocks.material(color + " r0.35 m0.8"), 6), Vector3.ZERO)
			for i: int in 2:
				_put(whole, Blocks.box_mesh(Vector3(0.004, 0.004, 0.014), color + " r0.35 m0.8"), Vector3(0.053 - i * 0.011, 0.008, -0.026 + i * 0.005))
		"spoon":
			_put(whole, Shapes.sphere(Vector3(0.032, 0.008, 0.046), Blocks.material(color + " r0.2 m0.9"), 12), Vector3(0, 0.008, -0.06))
			_put(whole, Shapes.tube(PackedVector3Array([Vector3(0, 0.008, -0.04), Vector3(0, 0.014, 0.0), Vector3(0, 0.008, 0.08)]), 0.0032, Blocks.material(color + " r0.2 m0.9"), 6), Vector3.ZERO)
		"scissors":
			for side: float in [-1.0, 1.0]:
				_put(whole, _hoop(0.017, 0.0035, "#1c1a19 r0.4"), Vector3(side * 0.022, 0.008, 0.075))
				var blade := _put(whole, Blocks.box_mesh(Vector3(0.011, 0.003, 0.15), color + " r0.25 m0.9"), Vector3(-side * 0.005, 0.007 + side * 0.0016, -0.01))
				blade.rotation.y = side * 0.13
		"glasses":
			for side: float in [-1.0, 1.0]:
				_put(whole, _hoop(0.023, 0.002, HospitalPharmacy.BRASS), Vector3(side * 0.031, 0.02, 0)).rotation.x = 1.1
				_put(whole, Shapes.tube(PackedVector3Array([Vector3(side * 0.054, 0.024, 0), Vector3(side * 0.05, 0.02, -0.1), Vector3(side * 0.05, 0.006, -0.12)]), 0.0016, Blocks.material(HospitalPharmacy.BRASS), 5), Vector3.ZERO)
			_put(whole, Shapes.tube(PackedVector3Array([Vector3(-0.008, 0.026, 0), Vector3(0, 0.03, 0), Vector3(0.008, 0.026, 0)]), 0.0016, Blocks.material(HospitalPharmacy.BRASS), 5), Vector3.ZERO)
		"gloves":
			for each: int in 4:
				var glove := Node3D.new()
				whole.add_child(glove)
				glove.position = Vector3(-0.07 + each * 0.046, 0.012 + each * 0.007, dice.randf_range(-0.02, 0.02))
				glove.rotation.y = dice.randf_range(-0.4, 0.4)
				var leather: String = ["#6a2a24 r0.6", "#2c2620 r0.7", "#d8cfb8 r0.9", "#2a3a6a r0.9"][each]
				_put(glove, Shapes.sphere(Vector3(0.062, 0.014, 0.09), Blocks.material(leather), 12), Vector3.ZERO)
				_put(glove, Shapes.sphere(Vector3(0.016, 0.012, 0.055), Blocks.material(leather), 8), Vector3(0.036, 0, -0.01)).rotation.y = -0.6
				for finger: int in 4:
					_put(glove, Shapes.sphere(Vector3(0.015, 0.012, 0.068), Blocks.material(leather), 8), Vector3((finger - 1.5) * 0.015, 0, -0.06 - 0.006 * (1.5 - absf(finger - 1.5))))
	return whole


## An open box of birch, with its floor at the origin.
static func tray(size: Vector3) -> Mesh:
	var thick := 0.008
	var pieces: Array = [[Blocks.box_mesh(Vector3(size.x, thick, size.z), HospitalPharmacy.WOOD), Vector3(0, -thick / 2.0, 0)]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Blocks.box_mesh(Vector3(thick, size.y, size.z), HospitalPharmacy.WOOD), Vector3(side * (size.x - thick) / 2.0, size.y / 2.0, 0)])
		pieces.append([Blocks.box_mesh(Vector3(size.x, size.y, thick), HospitalPharmacy.WOOD), Vector3(0, size.y / 2.0, side * (size.z - thick) / 2.0)])
	return HospitalPharmacy.joined({HospitalPharmacy.WOOD: pieces})


static func _put(onto: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	onto.add_child(node)
	return node


static func _hoop(radius: float, thick: float, color: String) -> Mesh:
	var path := PackedVector3Array()
	for i: int in 15:
		path.append(Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0)) * radius)
	return Shapes.tube(path, thick, Blocks.material(color if color.contains(" ") else color + " r0.5"), 6)


static func _many(onto: Node3D, mesh: Mesh, count: int, dice: RandomNumberGenerator, low: float, high: float, tumbled: bool, lying := Vector3.ZERO) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	var room := Vector2(0.128, 0.15) if lying == Vector3.ZERO else Vector2(0.125, 0.075)
	for i: int in count:
		var at := Vector3(dice.randf_range(-room.x, room.x), lerpf(low, high, float(i) / count), dice.randf_range(-room.y, room.y))
		var turned := Vector3(dice.randf_range(-0.5, 0.5), dice.randf() * TAU, dice.randf_range(-0.5, 0.5)) if tumbled else Vector3(0, dice.randf_range(-0.25, 0.25), 0)
		many.set_instance_transform(i, Transform3D(Basis.from_euler(turned) * Basis.from_euler(lying), at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	onto.add_child(node)
