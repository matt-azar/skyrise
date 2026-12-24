class_name HauntedFrontKit
## Shapes and small jobs that several props of the hall and yard share.

const DATA := "res://data/haunted_front.json"
## A picture frame's outline from the picture outward: (distance, depth) in meters.
const FRAME: Array[Vector2] = [Vector2(0, 0.012), Vector2(0.008, 0.02), Vector2(0.018, 0.02), Vector2(0.026, 0.036), Vector2(0.046, 0.05),
	Vector2(0.064, 0.046), Vector2(0.074, 0.03), Vector2(0.09, 0.026), Vector2(0.094, 0)]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


## Four mitred lengths of moulding around a picture of `size`.
static func frame(size: Vector2, material: String, scale := 1.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	var half := size / 2.0
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in FRAME.size() - 1:
			var near := FRAME[i] * scale
			var far := FRAME[i + 1] * scale
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.set_uv(Vector2(corners[at].x, near.x + near.y))
				tool.add_vertex(turned * corners[at])
	return tool.commit()


## Cloth hanging in folds, `width` across its middle at x = 0 and down from y = 0.
static func drape(width: float, height: float, folds: int, deep: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var steps := folds * 8
	var at := func(i: int, y: float) -> Vector3:
		var t := float(i) / steps
		var flare := 0.75 + 0.35 * y / height
		return Vector3((t - 0.5) * width, -y, (sin(t * folds * TAU) * 0.5 + sin(t * folds * 2.3 * PI + 1.0) * 0.22) * deep * flare)
	for i: int in steps:
		for row: int in 3:
			var y0 := height * row / 3.0
			var y1 := height * (row + 1) / 3.0
			var corners: Array[Vector3] = [at.call(i, y0), at.call(i + 1, y0), at.call(i + 1, y1), at.call(i, y1)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var column := i + (1 if k in [1, 2] else 0)
				var along: Vector3 = (at.call(column + 1, corners[k].y * -1.0) as Vector3) - (at.call(column - 1, corners[k].y * -1.0) as Vector3)
				tool.set_normal(Vector3(-along.z, 0, along.x).normalized())
				tool.set_uv(Vector2(corners[k].x + corners[k].z, corners[k].y))
				tool.add_vertex(corners[k])
	tool.generate_tangents()
	return tool.commit()


## A SubViewport that is drawn once, whenever `show_on` is called.
static func sheet(parent: Node, pixels: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = pixels
	view.disable_3d = true
	parent.add_child(view)
	return view


static func show_on(view: SubViewport, page: Control) -> void:
	for old: Node in view.get_children():
		old.queue_free()
	view.add_child(page)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Paper that shows a sheet, a little bright so small print can be read.
static func paper(view: SubViewport, glow := 0.09) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.roughness = 0.85
	made.albedo_texture = view.get_texture()
	made.emission_enabled = true
	made.emission_texture = view.get_texture()
	made.emission_energy_multiplier = glow
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


static func write(page: Control, text: String, font: String, points: int, ink: Color, at: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var face := Lettering.font(font)
	while points > 14 and face.get_multiline_string_size(text, align, at.size.x, points).y > at.size.y:
		points -= 2
	var label := Label.new()
	label.text = text
	label.position = at.position
	label.size = at.size
	label.custom_minimum_size = at.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Lettering.apply(label, font, points, ink)
	page.add_child(label)
	return label


static func rule(page: Control, at: Rect2, ink: Color) -> void:
	var line := ColorRect.new()
	line.color = ink
	line.position = at.position
	line.size = at.size
	page.add_child(line)
