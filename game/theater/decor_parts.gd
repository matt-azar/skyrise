class_name DecorParts
## Frames, printed sheets and brass plates for the pictures on the walls.

const ART := "res://art/theater_decor/"
const PLATE := Vector2(0.24, 0.042)

static var _sheets: Dictionary[String, Texture2D] = {}
static var _papers: Dictionary[String, ShaderMaterial] = {}


static func sheet(id: String) -> Texture2D:
	if not _sheets.has(id):
		_sheets[id] = load(ART + id + ".jpg") as Texture2D
	return _sheets[id]


## A sheet from art/theater_decor as a lit surface. Pictures that share one draw together.
static func paper(id: String, lamp := 0.35) -> ShaderMaterial:
	var key := "%s %.2f" % [id, lamp]
	if not _papers.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/theater/decor_paper.gdshader") as Shader
		made.set_shader_parameter(&"sheet", sheet(id))
		made.set_shader_parameter(&"lamp", lamp)
		_papers[key] = made
	return _papers[key]


## One mesh of many pictures facing +z. Each place has `at`, `size`, `part` (of
## the sheet, from 0 to 1) and perhaps `oval`.
static func pictures(places: Array[Dictionary], material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for place: Dictionary in places:
		var size: Vector2 = place.size
		var part: Rect2 = place.get("part", Rect2(0, 0, 1, 1))
		var turn: Basis = place.get("turn", Basis.IDENTITY)
		var edge := PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
		if place.get("oval", false):
			edge = PackedVector2Array()
			for i: int in 40:
				edge.append(Vector2.from_angle(TAU * i / 40.0) * 0.5)
		for i: int in edge.size():
			for corner: Vector2 in [Vector2.ZERO, edge[i], edge[(i + 1) % edge.size()]]:
				var local := corner + Vector2(0.5, 0.5) # Down and to the right.
				tool.set_normal(turn.z)
				tool.set_uv(part.position + local * part.size)
				tool.set_uv2(local)
				tool.add_vertex(Vector3(place.at) + turn * Vector3(corner.x * size.x, -corner.y * size.y, 0))
	return tool.commit()


## A molded frame around an opening, on a wall behind it. Merge it afterward.
static func frame(prop: Prop, root: Node3D, middle: Vector3, opening: Vector2, wide := 0.05, wood := "walnut", bead := "brass") -> void:
	var half := opening / 2.0
	for side: float in [-1.0, 1.0]:
		prop.rounded(Vector3(wide, opening.y + wide * 2.0, 0.04), 0.012, middle + Vector3(side * (half.x + wide / 2.0), 0, 0.02), wood, root)
		prop.rounded(Vector3(opening.x + wide * 2.0, wide, 0.04), 0.012, middle + Vector3(0, side * (half.y + wide / 2.0), 0.02), wood, root)
		prop.box(Vector3(0.007, opening.y, 0.008), middle + Vector3(side * (half.x + 0.002), 0, 0.037), bead, root)
		prop.box(Vector3(opening.x + 0.01, 0.007, 0.008), middle + Vector3(0, side * (half.y + 0.002), 0.037), bead, root)
		for step: int in 2: # Stepped corners, like the rest of the house.
			var out := wide * (1.0 + 0.16 * (1 - step))
			var block := Vector3(wide * (1.1 - step * 0.35), wide * (1.1 - step * 0.35), 0.046 + step * 0.008)
			for up: float in [-1.0, 1.0]:
				prop.box(block, middle + Vector3(side * (half.x + out - wide * 0.5), up * (half.y + out - wide * 0.5), block.z / 2.0), wood if step == 0 else bead, root)


## A brass picture lamp over a frame. It glows, and the paper is lit to match.
static func lamp(prop: Prop, root: Node3D, top: Vector3, wide: float) -> void:
	for x: float in [-wide * 0.3, wide * 0.3]:
		prop.box(Vector3(0.008, 0.008, 0.13), top + Vector3(x, 0.03, 0.065), "brass", root)
	var shade := prop.cylinder(0.02, wide, top + Vector3(0, 0.035, 0.13), "brass", root)
	shade.rotation.z = PI / 2.0
	prop.box(Vector3(wide * 0.94, 0.006, 0.02), top + Vector3(0, 0.015, 0.128), "#ffe0a8 r0.5 g2.2", root)


## An engraved plate. The words are separate, and only drawn from near by.
static func plate(prop: Prop, root: Node3D, at: Vector3, text: String, size := PLATE, points := 0.0) -> Label3D:
	prop.rounded(Vector3(size.x, size.y, 0.008), 0.003, at + Vector3(0, 0, 0.004), "brass", root)
	var height := points if points > 0.0 else size.y * (0.5 if not text.contains("\n") else 0.36)
	var label := prop.words(text, height, at + Vector3(0, 0, 0.0092), Color(0.09, 0.045, 0.02), "serif_bold")
	var length := label.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 64).x * label.pixel_size
	if length > size.x * 0.92:
		label.pixel_size *= size.x * 0.92 / length
	label.shaded = true
	label.visibility_range_end = 8.0
	return label


static func merge(root: Node3D) -> void:
	ManagerParts.merge(root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
