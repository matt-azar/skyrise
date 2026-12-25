extends RefCounted
## Fills shelves with books. Each case draws all of its standing books at once.

## The tops of the shelves, counted from the ground.
const ROWS: Array[float] = [0.14, 0.49, 0.84, 1.19, 1.54, 1.89, 2.4, 2.76, 3.12]
const WIDTH := 1.06
## Where the spines stand, from the middle of the case.
const FRONT := 0.115
const LINE_SPACING := -12.0 # Of titles, in dots.
const CLOTHS: Array[String] = [
	"#5a1f1c", "#6e2c22", "#1f3a30", "#2b4a3c", "#1c2a3c", "#2a3a52", "#4a3420", "#6b4c2c", "#8a6a3e",
	"#a08a5e", "#b9a67c", "#1c1a1a", "#38302a", "#7a3b22", "#3c2438", "#c9bb98",
]

static var _book: ArrayMesh


## `taken` lists gaps to leave for other things, as [row, middle, width].
static func fill(parent: Node3D, number: int, rows: Array, taken: Array, front := FRONT) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 7919 + 13
	var places: Array[Transform3D] = []
	var cloths: Array[Color] = []
	for row: int in rows:
		_fill_row(row, dice, taken.filter(func(gap: Array) -> bool: return int(gap[0]) == row), front, places, cloths)
	var books := MultiMesh.new()
	books.transform_format = MultiMesh.TRANSFORM_3D
	books.use_colors = true
	books.mesh = mesh()
	books.instance_count = places.size()
	for i: int in places.size():
		books.set_instance_transform(i, places[i])
		books.set_instance_color(i, cloths[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Books"
	node.multimesh = books
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func _fill_row(row: int, dice: RandomNumberGenerator, gaps: Array, front: float, places: Array[Transform3D], cloths: Array[Color]) -> void:
	var x := -WIDTH / 2.0 + 0.004
	var room := 0.3 if row < 8 else 0.27
	while x < WIDTH / 2.0:
		var many := dice.randi_range(3, 10) if dice.randf() < 0.55 else 1
		var wide := dice.randf_range(0.02, 0.05)
		var tall := dice.randf_range(0.19, room)
		var cloth := Color(CLOTHS[dice.randi() % CLOTHS.size()]).darkened(dice.randf() * 0.25)
		if many == 1 and dice.randf() < 0.12: # A few lying flat, with a space beside them.
			var long := dice.randf_range(0.2, 0.25)
			if not _is_free(x, long, gaps):
				x = _past(x, long, gaps)
				continue
			var up := 0.0
			for i: int in dice.randi_range(2, 5):
				var thick := dice.randf_range(0.022, 0.045)
				var lying := Basis(Vector3.BACK, PI / 2.0 + dice.randf_range(-0.0, 0.0)) * Basis.from_scale(Vector3(thick, long - i * 0.006, 0.17))
				places.append(Transform3D(lying, Vector3(x + long - i * 0.003, ROWS[row] + up + thick / 2.0, front - 0.01)))
				cloths.append(Color(CLOTHS[dice.randi() % CLOTHS.size()]).darkened(dice.randf() * 0.25))
				up += thick
			x += long + 0.012
			continue
		for i: int in many:
			var width := wide + (dice.randf_range(-0.002, 0.002) if many > 1 else 0.0)
			if not _is_free(x, width, gaps):
				x = _past(x, width, gaps)
				break
			var height := tall
			var lean := 0.0
			if i == many - 1 and dice.randf() < 0.16: # The last one leans on the others.
				lean = dice.randf_range(0.08, 0.2)
				if not _is_free(x, width + tall * sin(lean), gaps):
					lean = 0.0
			var stand := Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(width * 0.96, height, 0.17))
			var step := width + tall * sin(lean)
			places.append(Transform3D(stand, Vector3(x + step - width / 2.0, ROWS[row], front - dice.randf_range(0.0, 0.008 if many > 1 else 0.02))))
			cloths.append(cloth)
			x += step
		if dice.randf() < 0.1:
			x += dice.randf_range(0.02, 0.09)


static func _is_free(x: float, width: float, gaps: Array) -> bool:
	if x + width > WIDTH / 2.0:
		return false
	for gap: Array in gaps:
		if x + width > float(gap[1]) - float(gap[2]) / 2.0 and x < float(gap[1]) + float(gap[2]) / 2.0:
			return false
	return true


static func _past(x: float, width: float, gaps: Array) -> float:
	for gap: Array in gaps:
		if x + width > float(gap[1]) - float(gap[2]) / 2.0 and x < float(gap[1]) + float(gap[2]) / 2.0:
			return float(gap[1]) + float(gap[2]) / 2.0 + 0.002
	return WIDTH


## One book, a meter each way, standing with its spine toward +Z at z = 0. The
## cloth takes its color from the copy, and the bands on the spine are gilt.
static func mesh() -> ArrayMesh:
	if _book != null:
		return _book
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 0.7
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("c9b88f")
	paper.roughness = 0.9
	_book = ArrayMesh.new()
	var spine: Array[Vector2] = [Vector2(-0.5, -0.05), Vector2(-0.28, -0.008), Vector2(0.28, -0.008), Vector2(0.5, -0.05)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(cloth)
	for i: int in 3:
		_strip(tool, spine[i], spine[i + 1], 0.0, 1.0)
	_strip(tool, Vector2(-0.5, -1.0), Vector2(-0.5, -0.05), 0.0, 1.0)
	_strip(tool, Vector2(0.5, -0.05), Vector2(0.5, -1.0), 0.0, 1.0)
	_lid(tool, Vector2(-0.5, -0.12), Vector2(0.5, -0.0), 1.0)
	tool.commit(_book)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#a98646 r0.4 m0.6"))
	for band: Vector2 in [Vector2(0.09, 0.102), Vector2(0.12, 0.128), Vector2(0.7, 0.712), Vector2(0.84, 0.848), Vector2(0.862, 0.874)]:
		for i: int in 3:
			_strip(tool, spine[i] + Vector2(0, 0.006), spine[i + 1] + Vector2(0, 0.006), band.x, band.y)
	tool.commit(_book)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paper)
	_lid(tool, Vector2(-0.44, -1.0), Vector2(0.44, -0.1), 0.985)
	tool.commit(_book)
	return _book


static func _strip(tool: SurfaceTool, a: Vector2, b: Vector2, low: float, high: float) -> void:
	var way := (b - a).normalized()
	tool.set_normal(Vector3(-way.y, 0, way.x))
	tool.set_color(Color.WHITE)
	for corner: Vector3 in [Vector3(a.x, low, a.y), Vector3(a.x, high, a.y), Vector3(b.x, high, b.y),
			Vector3(a.x, low, a.y), Vector3(b.x, high, b.y), Vector3(b.x, low, b.y)]:
		tool.add_vertex(corner)


static func _lid(tool: SurfaceTool, low: Vector2, high: Vector2, y: float) -> void:
	tool.set_normal(Vector3.UP)
	tool.set_color(Color.WHITE)
	for corner: Vector3 in [Vector3(low.x, y, low.y), Vector3(high.x, y, low.y), Vector3(high.x, y, high.y),
			Vector3(low.x, y, low.y), Vector3(high.x, y, high.y), Vector3(low.x, y, high.y)]:
		tool.add_vertex(corner)


## A single book with its own cover and its title down the spine. Its origin is
## the bottom of the spine.
static func single(parent: Node3D, title: String, cloth: String, size: Vector3, at: Vector3, points := 0.0115) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	node.scale = size
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var cover := StandardMaterial3D.new()
	cover.albedo_color = Color(cloth)
	cover.roughness = 0.65
	node.set_surface_override_material(0, cover)
	root.add_child(node)
	var words := Label3D.new()
	words.text = title.to_upper()
	words.font = Lettering.font("serif_bold")
	words.font_size = 48
	words.pixel_size = minf(points, size.x * 0.42) / 48.0
	words.outline_size = 0
	words.modulate = Color("e2c27a")
	words.shaded = true
	words.rotation.z = -PI / 2.0
	words.position = Vector3(0, size.y * 0.42, 0.0015)
	words.pixel_size = _fitting(words.text, words.font, words.pixel_size, Vector2(size.y * 0.52, size.x * 0.86))
	words.width = size.y * 0.52 / words.pixel_size
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.line_spacing = LINE_SPACING
	words.visibility_range_end = 4.0
	root.add_child(words)
	return root


## The size of a dot, at most `points`, that keeps every word whole and the title on the spine.
static func _fitting(title: String, font: Font, points: float, room: Vector2) -> float:
	var longest := 1.0
	for word: String in title.split(" "):
		longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x)
	points = minf(points, room.x / (longest + 2.0))
	for i: int in 24:
		var lines := roundi(font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, room.x / points, 48).y / font.get_height(48))
		# The letters are capitals, which leave some of each line's height empty.
		if (lines * (font.get_height(48) + LINE_SPACING) - 0.25 * font.get_height(48)) * points <= room.y:
			break
		points *= 0.94
	return points
