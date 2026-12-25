class_name LibDeskPaper
## Ink on paper: what the desk's cards, slips, ledger and tickets are drawn with.

const PAPER := Color("e6dcc0")
const TYPE := Color("26221e")
const RED := Color("a03426")
const INK := Color("2c3f68") # Mr. Pym's
const INKS: Array[Color] = [Color("5a2a7a"), Color("a02a3a"), Color("22488a"), Color("2a6a52"), Color("30302c")] # On stamp pads


## A sheet of paper with a drawing on it, facing +Z.
static func quad(sheet: SubViewport, size: Vector2, glow := 0.22) -> QuadMesh:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = sheet.get_texture()
	paint.roughness = 0.9
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.emission_enabled = true # A little glow keeps small print readable.
	paint.emission_texture = sheet.get_texture()
	paint.emission_energy_multiplier = glow
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = paint
	return mesh


## Old paper: a tint, foxing and a darker edge. Always the same for the same seed.
static func ground(on: Control, tint: Color, seed_number: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number
	on.draw_rect(Rect2(Vector2.ZERO, on.size), tint.darkened(dice.randf() * 0.05))
	for i: int in 14:
		on.draw_circle(Vector2(dice.randf(), dice.randf()) * on.size, dice.randf_range(1.0, 5.0), Color(0.45, 0.3, 0.15, dice.randf_range(0.04, 0.13)))
	for i: int in 5:
		on.draw_rect(Rect2(Vector2.ONE * i * 2.0, on.size - Vector2.ONE * i * 4.0), Color(0.4, 0.28, 0.12, 0.08), false, 3.0)


## A line from a typewriter: every letter in its own cell, a little uneven. Returns where it ends.
static func typed(on: Control, text: String, at: Vector2, points: int, color := TYPE) -> float:
	var font := Lettering.font("typed")
	var cell := points * 0.6
	for i: int in text.length():
		var letter := text[i]
		if letter == " ":
			continue
		var luck := hash(i * 7919 + letter.unicode_at(0) + int(at.y))
		var ink := color
		ink.a = 0.78 + (absi(luck) / 49 % 22) / 100.0
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		on.draw_string(font, at + Vector2(i * cell + (cell - wide) / 2.0 + absi(luck) % 5 * 0.2, (absi(luck) / 7 % 5 - 2) * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)
	return at.x + text.length() * cell


## Words broken into lines of at most `most` letters.
static func wrapped(text: String, most: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	var line := ""
	for word: String in text.split(" ", false):
		if not line.is_empty() and line.length() + 1 + word.length() > most:
			lines.append(line)
			line = word
		else:
			line = word if line.is_empty() else line + " " + word
	lines.append(line)
	return lines


static func ink(on: Control, text: String, at: Vector2, points: int, color := INK, tilt := 0.0, font := "hand") -> void:
	on.draw_set_transform(at, tilt)
	on.draw_string(Lettering.font(font), Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
	on.draw_set_transform(Vector2.ZERO)


## Handwriting in as many lines as it needs. Returns the height below the last one.
static func written(on: Control, text: String, at: Vector2, wide: float, points: int, color := INK, tilt := 0.0) -> float:
	var font := Lettering.font("hand")
	var line := ""
	var down := 0.0
	for word: String in (text + " \n").split(" ", false):
		var longer := word if line.is_empty() else line + " " + word
		if word == "\n" or font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
			ink(on, line, at + Vector2(0, down), points, color, tilt)
			down += points * 1.02
			line = word
		else:
			line = longer
	return at.y + down


## A rubber stamp: words in a frame, turned a little, with worn places. `shape` 0 is a box,
## 1 an oval, 2 a circle, 3 a box with cut corners. `at` is its middle.
static func stamped(on: Control, lines: PackedStringArray, at: Vector2, size: Vector2, color: Color, shape := 0, tilt := 0.0, seed_number := 1, font := "bold") -> void:
	var tint := Color(color, 0.82)
	on.draw_set_transform(at, tilt)
	var half := size / 2.0
	for ring: Array in [[0.0, 5.0], [9.0, 1.8]]:
		var inset: float = ring[0]
		var edge: PackedVector2Array = []
		match shape:
			1, 2:
				for i: int in 49:
					edge.append(Vector2(cos(i * TAU / 48.0), sin(i * TAU / 48.0)) * (half - Vector2.ONE * inset))
			3:
				var k := minf(half.x, half.y) * 0.4
				var h := half - Vector2.ONE * inset
				edge = [Vector2(-h.x + k, -h.y), Vector2(h.x - k, -h.y), Vector2(h.x, -h.y + k), Vector2(h.x, h.y - k), Vector2(h.x - k, h.y), Vector2(-h.x + k, h.y), Vector2(-h.x, h.y - k), Vector2(-h.x, -h.y + k), Vector2(-h.x + k, -h.y)]
			_:
				var h := half - Vector2.ONE * inset
				edge = [-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y), -h]
		on.draw_polyline(edge, tint, ring[1], true)
	var type := Lettering.font(font)
	var room := size.x * (0.72 if shape in [1, 2] else 0.86)
	var points := int(size.y * (0.62 if shape in [1, 2] else 0.7) / maxf(lines.size(), 1.4))
	for line: String in lines:
		while points > 8 and type.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
			points -= 1
	var y := -points * 1.05 * lines.size() / 2.0 + points * 0.86
	for line: String in lines:
		on.draw_string(type, Vector2(-room / 2.0, y), line, HORIZONTAL_ALIGNMENT_CENTER, room, points, tint)
		y += points * 1.05
	# Where the rubber was dry.
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number
	for i: int in int(size.x * size.y / 420.0):
		on.draw_circle(Vector2(dice.randf_range(-half.x, half.x), dice.randf_range(-half.y, half.y)), dice.randf_range(0.6, 2.4), Color(PAPER, dice.randf_range(0.25, 0.8)))
	on.draw_set_transform(Vector2.ZERO)
