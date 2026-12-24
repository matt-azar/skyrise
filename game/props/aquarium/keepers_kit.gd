class_name KeepersKit
## What the keepers' rooms share: the four foods, buckets, and mesh helpers.

## The color on a bucket's band is the color on the chart and on the hatches.
const FOODS: Dictionary[StringName, Dictionary] = {
	&"shrimp": {"color": "#e07a5a", "kilos": 0.31},
	&"squid": {"color": "#9a6fc0", "kilos": 0.38},
	&"sardines": {"color": "#4a90c8", "kilos": 0.42},
	&"greens": {"color": "#6aaa3c", "kilos": 0.12},
}
const HELD := "aq_food"
const PORTIONS := 6
const CHOPPED_PORTIONS := 10
const PAIL_WEIGHT := 0.6
const PAIL_HEIGHT := 0.2

static var _pieces: Dictionary[StringName, ArrayMesh] = {}


## Joins meshes into one with a surface for each material, as the floor
## generator does. `parts` holds [mesh, place] pairs.
static func join(parts: Array[Array]) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for one: Array in parts:
		var mesh: Mesh = one[0]
		var at: Transform3D = one[1] if one[1] is Transform3D else Transform3D(Basis.IDENTITY, one[1])
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := mesh.surface_get_arrays(surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null: # Or parts without one vanish beside parts with one.
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(plain, 0, at)
	var result := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(result)
	return result


## Spins an outline given in either direction, so that it faces outward.
static func lathe(outline: Array[Vector2], material: String, sides := 24, stretch := Vector2.ONE) -> ArrayMesh:
	var area := 0.0
	for i: int in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	if area < 0.0 or (outline.size() == 2 and outline[0].y == outline[1].y and outline[1].x > outline[0].x):
		outline = outline.duplicate()
		outline.reverse()
	return Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), sides, stretch)


static func tube(path: Array[Vector3], radius: float, material: String, sides := 8) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), sides)


static func turned(degrees: Vector3, at := Vector3.ZERO, scale := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * PI / 180.0).scaled(Vector3.ONE * scale), at)


## Cloth or skin that hangs in folds: a lathe whose radius waves, more toward
## the bottom. The outline runs up from the hem.
static func drape(outline: Array[Vector2], material: String, stretch: Vector2, folds: int, depth: float, sides := 40) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	var top := outline[-1].y
	for ring: Vector2 in outline:
		for side: int in sides + 1:
			var angle := TAU * side / sides
			var loose := 1.0 - ring.y / top
			var wave := sin(angle * folds + ring.y * 2.0) * 0.6 + sin(angle * (folds * 2 + 1) + 1.3) * 0.4
			var out := ring.x * (1.0 + depth * loose * wave)
			tool.add_vertex(Vector3(sin(angle) * out * stretch.x, ring.y, cos(angle) * out * stretch.y))
	for ring: int in outline.size() - 1:
		for side: int in sides:
			var a := ring * (sides + 1) + side
			var b := a + sides + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


## Puts words on a drawn panel, for `_draw`. `at` is on the baseline. Labels,
## because words drawn straight into a small viewport can come out as blocks.
static func ink(paper: Control, font: Font, at: Vector2, text: String, align: HorizontalAlignment, wide: float, points: int, color: Color) -> void:
	if paper.has_meta(&"inked"): # New labels make their parent draw again.
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.position = at - Vector2(0, font.get_ascent(points))
	if wide > 0.0:
		label.custom_minimum_size.x = wide
	paper.add_child.call_deferred(label)


## The last line of such a `_draw`: the words stay as they are until wiped.
static func dry(paper: Control) -> void:
	paper.set_meta(&"inked", true)


static func wipe(paper: Control) -> void:
	paper.remove_meta(&"inked")
	for old: Node in paper.get_children():
		old.queue_free()


# --- Food ---

## One shrimp, squid, sardine or handful of leaves, lying down, about 9 cm long.
static func piece(food: StringName) -> ArrayMesh:
	if _pieces.has(food):
		return _pieces[food]
	var parts: Array[Array] = []
	match food:
		&"shrimp":
			var path: Array[Vector3] = []
			for i: int in 7:
				var angle := lerpf(-0.3, 3.7, i / 6.0)
				path.append(Vector3(cos(angle) * 0.026, 0.009 + 0.002 * sin(i), sin(angle) * 0.026))
			for i: int in 6: # Thicker toward the head.
				parts.append([tube([path[i], path[i + 1]], lerpf(0.005, 0.0115, i / 5.0), "#e58c74 r0.3" if i % 2 else "#f0a890 r0.3", 5), Vector3.ZERO])
			parts.append([Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.011), Vector2(0.018, 0), Vector2(0.022, -0.011)]), 0.003, Blocks.material("#d8603c r0.4")), turned(Vector3(90, -60, 0), path[0])])
		&"squid":
			parts.append([lathe([Vector2(0.001, 0), Vector2(0.011, 0.02), Vector2(0.015, 0.05), Vector2(0.013, 0.075), Vector2(0.001, 0.082)], "#e6d3da r0.22", 10), turned(Vector3(90, 0, 0), Vector3(0, 0.014, -0.05))])
			parts.append([Shapes.prism(PackedVector2Array([Vector2(-0.024, 0.018), Vector2(0, -0.006), Vector2(0.024, 0.018), Vector2(0, 0.034)]), 0.003, Blocks.material("#b98bb0 r0.25")), turned(Vector3(90, 0, 0), Vector3(0, 0.016, -0.05))])
			for i: int in 5:
				var x := (i - 2) * 0.006
				parts.append([tube([Vector3(x, 0.012, 0.03), Vector3(x * 1.8, 0.006, 0.052), Vector3(x * 2.4 + 0.004, 0.004, 0.072)], 0.0026, "#cfa6c4 r0.25", 5), Vector3.ZERO])
		&"sardines":
			parts.append([Shapes.sphere(Vector3(0.018, 0.026, 0.1), Blocks.material("#a9bcc8 r0.2 m0.7"), 8), turned(Vector3(0, 0, 80), Vector3(0, 0.01, 0))])
			parts.append([Shapes.sphere(Vector3(0.0165, 0.024, 0.088), Blocks.material("#2c4c66 r0.25 m0.5"), 8), turned(Vector3(0, 0, 80), Vector3(-0.0045, 0.0125, 0))])
			parts.append([Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.024, 0.016), Vector2(0.015, 0), Vector2(0.024, -0.016)]), 0.002, Blocks.material("#5d7688 r0.3 m0.5")), turned(Vector3(90, -90, 0), Vector3(0, 0.01, 0.046))])
		_:
			for i: int in 5:
				var leaf := drape([Vector2(0.004, 0), Vector2(0.024, 0.02), Vector2(0.036, 0.046), Vector2(0.03, 0.062)], "#4f8f34 r0.55" if i % 2 else "#7db04c r0.55", Vector2(1, 0.35), 4, 0.5, 10)
				parts.append([leaf, turned(Vector3(62 + i * 5, i * 72, 0), Vector3(0, 0.012, 0))])
	_pieces[food] = join(parts)
	return _pieces[food]


## A heap that fills a round space, as one mesh. The same seed gives the same heap.
static func heap(food: StringName, count: int, radius: float, height: float, scale := 1.0) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(food) + count
	var parts: Array[Array] = []
	for i: int in count:
		var out := sqrt((i + 0.5) / count) * radius
		var angle := i * 2.4
		var at := Vector3(cos(angle) * out, height * (1.0 - 0.7 * out / radius) * (0.6 + 0.4 * dice.randf()), sin(angle) * out)
		parts.append([piece(food), turned(Vector3(dice.randf_range(-28, 28), dice.randf_range(0, 360), dice.randf_range(-28, 28)), at, scale * dice.randf_range(0.85, 1.1))])
	return join(parts)


## A steel pail with a color band, its handle down.
static func pail(food: StringName) -> ArrayMesh:
	var color: String = FOODS[food].color if FOODS.has(food) else "#8a8c8e"
	return join([
		[lathe([Vector2(0, 0.012), Vector2(0.085, 0.012), Vector2(0.088, 0), Vector2(0.094, 0.004), Vector2(0.118, 0.19), Vector2(0.125, 0.194), Vector2(0.125, 0.2), Vector2(0.114, 0.2), Vector2(0.09, 0.02), Vector2(0, 0.02)], "#b4b8ba r0.3 m0.9", 20), Vector3.ZERO],
		[lathe([Vector2(0.1065, 0.095), Vector2(0.1085, 0.095), Vector2(0.1142, 0.145), Vector2(0.112, 0.145)], color + " r0.45", 20), Vector3.ZERO],
		[tube([Vector3(-0.122, 0.182, 0), Vector3(-0.112, 0.18, 0.06), Vector3(-0.07, 0.172, 0.112), Vector3(0, 0.168, 0.132), Vector3(0.07, 0.172, 0.112), Vector3(0.112, 0.18, 0.06), Vector3(0.122, 0.182, 0)], 0.0035, "#8e9294 r0.3 m0.9", 6), Vector3.ZERO],
		[tube([Vector3(-0.035, 0.169, 0.127), Vector3(0, 0.168, 0.133), Vector3(0.035, 0.169, 0.127)], 0.009, color + " r0.45", 8), Vector3.ZERO],
	] as Array[Array])


## The meshes of a bucket with what is in it, under one node.
static func bucket_model(food: StringName, portions: int, chopped := false) -> Node3D:
	var model := Node3D.new()
	var shell := MeshInstance3D.new()
	shell.mesh = pail(food)
	model.add_child(shell)
	if portions > 0 and FOODS.has(food):
		var inside := MeshInstance3D.new()
		inside.name = "Food"
		inside.mesh = heap(food, 20 if chopped else 13, 0.082, 0.05, 0.62 if chopped else 0.95)
		inside.position.y = lerpf(0.05, 0.135, clampf(portions / float(PORTIONS), 0.0, 1.0))
		model.add_child(inside)
	Blocks.light_from_probes(model)
	return model


## A bucket to carry. `data.portions` says how much is left.
static func bucket(food: StringName, portions := PORTIONS, chopped := false) -> Held:
	var held := Held.new(StringName("%s:%s" % [HELD, food]), "", Vector3(0.25, PAIL_HEIGHT, 0.25))
	held.data = {"food": String(food), "portions": portions, "chopped": chopped}
	held.pose = Transform3D(Basis.from_euler(Vector3(0.22, -0.5, 0)), Vector3(0.27, -0.46, -0.58))
	held.mass = 1.2
	refresh(held)
	return held


## Shows what is left in a carried bucket. An empty one is only a bucket.
static func refresh(held: Held) -> void:
	var portions := int(held.data.portions)
	var food := StringName(String(held.data.food))
	for old: Node in held.get_children():
		held.remove_child(old)
		old.queue_free()
	held.add_child(bucket_model(food, portions, bool(held.data.chopped)))
	if portions <= 0:
		held.id = &"aq_bucket"
		held.title = "Empty bucket"
	else:
		held.title = "Bucket of %s%s (%d)" % ["chopped " if held.data.chopped else "", food, portions]


## The food in the player's hands, or "" for none.
static func carried_food(from: Node) -> StringName:
	var held := Hands.carried(from)
	if held == null or not String(held.id).begins_with(HELD + ":"):
		return &""
	return StringName(String(held.id).get_slice(":", 1))


# --- Tanks ---

## What a tank's animals eat, from the lists of tanks and species.
static func diet_of(tank_id: String) -> Array[StringName]:
	var found: Array[StringName] = []
	var lists: Array = [(SeaLife.tanks().get(tank_id, {}) as Dictionary).get("food", [])]
	for id: String in SeaLife.species():
		var animal: Dictionary = SeaLife.species()[id]
		if animal.get("tank", "") == tank_id:
			lists.append(animal.get("diet", []))
	for food: StringName in FOODS: # Always in the same order.
		if lists.any(func(list: Array) -> bool: return String(food) in list):
			found.append(food)
	return found


static func tank_name(tank_id: String) -> String:
	return String((SeaLife.tanks().get(tank_id, {}) as Dictionary).get("name", tank_id.capitalize()))


## True if the player is this near, for props that move only when seen.
static func near(from: Node3D, meters: float) -> bool:
	var camera := from.get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(from.global_position) < meters * meters
