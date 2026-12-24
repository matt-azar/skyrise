class_name RomeStreetLoaf
## A round Roman loaf, scored in eight, in every color from dough to charcoal.

const WEDGES := 8
const WIDE := 0.115


static func color(baked: float) -> Color:
	var shades: Array[Color] = [Color("e8dcc0"), Color("dcc08a"), Color("b9813f"), Color("7d4a20"), Color("2a1a12")]
	var at := clampf(baked, 0.0, 1.0) * (shades.size() - 1)
	return shades[floori(at)].lerp(shades[mini(floori(at) + 1, shades.size() - 1)], at - floorf(at))


## `cuts` is how many of its four cuts have been made. A wedge is a child named "Wedge0" and so on.
static func build(baked: float, cuts: int, tall := 0.075) -> Node3D:
	var node := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.resource_name = "loaf"
	paint.roughness = 0.75
	paint.albedo_color = color(baked)
	for i: int in WEDGES:
		var wedge := MeshInstance3D.new()
		wedge.name = "Wedge%d" % i
		wedge.mesh = _wedge(i % 4 < cuts, (i + 1) % 4 < cuts, tall)
		wedge.rotation.y = -TAU * i / WEDGES
		wedge.material_override = paint
		node.add_child(wedge)
	return node


static func tint(loaf: Node3D, baked: float) -> void:
	((loaf.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = color(baked)


## One eighth, domed, falling away at whichever sides have been cut.
static func _wedge(cut_from: bool, cut_to: bool, tall: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 6
	var out := 8
	for i: int in around + 1:
		var part := float(i) / around
		var turn := TAU / WEDGES * part
		for j: int in out + 1:
			var r := float(j) / out
			var high := tall * sqrt(maxf(1.0 - pow(r, 3.2), 0.0)) * (0.82 + 0.18 * cos(r * PI))
			var dip := 0.0
			if cut_from:
				dip = maxf(dip, 1.0 - part * 5.0)
			if cut_to:
				dip = maxf(dip, 1.0 - (1.0 - part) * 5.0)
			high *= 1.0 - 0.5 * dip * smoothstep(0.0, 0.3, r)
			tool.add_vertex(Vector3(cos(turn) * r * WIDE, high, sin(turn) * r * WIDE))
	for i: int in around:
		for j: int in out:
			var a := i * (out + 1) + j
			for corner: int in [a, a + 1, a + out + 1, a + 1, a + out + 2, a + out + 1]:
				tool.add_index(corner)
	var base := (around + 1) * (out + 1) # The torn sides, down to the bottom.
	for side: int in 2:
		var turn := 0.0 if side == 0 else TAU / WEDGES
		for j: int in out + 1:
			var r := float(j) / out
			var high := tall * sqrt(maxf(1.0 - pow(r, 3.2), 0.0)) * 0.6
			tool.add_vertex(Vector3(cos(turn) * r * WIDE, high, sin(turn) * r * WIDE))
			tool.add_vertex(Vector3(cos(turn) * r * WIDE, 0, sin(turn) * r * WIDE))
		for j: int in out:
			var a := base + side * (out + 1) * 2 + j * 2
			var corners := [a, a + 1, a + 2, a + 2, a + 1, a + 3] if side == 0 else [a, a + 2, a + 1, a + 2, a + 3, a + 1]
			for corner: int in corners:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## A loaf to carry and eat, a wedge at a time.
static func held(baked: float) -> Held:
	var loaf := build(baked, 4)
	var lines: Array = ["Good bread.", "Good bread. Eight pieces, one for each hill and one spare."]
	var title := "Loaf of bread"
	if baked < 0.35:
		title = "Pale loaf"
		lines = ["Still dough in the middle, and at the edges.", "Dough. Warm dough, sitting down."]
	elif baked > 0.8:
		title = "Burnt loaf"
		lines = ["Charcoal, with a crust.", "Charcoal. The volcano people swear by it."]
	var item := RomeStreet.food(&"rome_loaf", title, "Tear off a piece", WEDGES, Vector3(0.22, 0.08, 0.22), func(left: float) -> void:
		for i: int in WEDGES:
			loaf.get_child(i).set(&"visible", i < roundi(left * WEDGES)), lines, "rome_street_crust")
	item.add_child(loaf)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(0.17, -0.25, -0.46))
	item.data["baked"] = baked
	return item
