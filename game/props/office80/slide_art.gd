class_name Office80Slide
extends Control
## One slide of "Welcome to Vesper Mutual", from data/office80/slides.json,
## painted the way 1986 thought the future would look.

const FILE := "res://data/office80/slides.json"
const PIXELS := Vector2i(1200, 800)
const ORANGE := Color("e07a35")
const MUSTARD := Color("e8b545")
const TEAL := Color("3f918b")
const CREAM := Color("fbf1da")
const DARK := Color("2b1a16")

static var _slides: Array = []
static var _fonts: Dictionary[String, Font] = {}
static var _soft: GradientTexture2D

var _slide: Dictionary
var _dice := RandomNumberGenerator.new()


static func slides() -> Array:
	if _slides.is_empty():
		_slides = Building.read_json(FILE).get("slides", [])
	return _slides


func _init(number: int) -> void:
	_slide = slides()[number]
	size = PIXELS
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	_dice.seed = 26
	var tones: Array = _slide.sky
	_fade(Rect2(0, 0, 1200, 800), Color(String(tones[0])), Color(String(tones[1])))
	call("_draw_" + String(_slide.art))
	if _slide.has("title"):
		_heading(_slide.title, _slide.get("title_at", 118))
	var y: float = _slide.get("lines_at", 250)
	for line: String in _slide.get("lines", []):
		_star(Vector2(92, y - 14), 15, MUSTARD)
		_write(line, Vector2(124, y), 44, CREAM, "sign")
		y += 68


# Paint

static func _font(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


func _fade(place: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)]),
			PackedColorArray([top, top, bottom, bottom]))


func _across(place: Rect2, left: Color, right: Color) -> void:
	draw_polygon(PackedVector2Array([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)]),
			PackedColorArray([left, right, right, left]))


## A soft round patch of light or shadow.
func _glow(at: Vector2, reach: Vector2, tint: Color) -> void:
	if _soft == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = ramp
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	draw_texture_rect(_soft, Rect2(at - reach, reach * 2), false, tint)


func _shape(points: Array, tint: Color) -> void:
	var out := PackedVector2Array()
	for i: int in range(0, points.size(), 2):
		out.append(Vector2(points[i], points[i + 1]))
	draw_colored_polygon(out, tint)


func _oval(at: Vector2, reach: Vector2, tint: Color) -> void:
	var out := PackedVector2Array()
	for i: int in 40:
		out.append(at + Vector2(cos(TAU * i / 40), sin(TAU * i / 40)) * reach)
	draw_colored_polygon(out, tint)


func _star(at: Vector2, reach: float, tint: Color) -> void:
	var out := PackedVector2Array()
	for i: int in 8:
		out.append(at + Vector2(0, -reach * (1.0 if i % 2 == 0 else 0.26)).rotated(TAU * i / 8))
	draw_colored_polygon(out, tint)


func _write(words: String, at: Vector2, points: int, tint: Color, face := "sign", way := 0) -> void:
	var wide := _font(face).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var spot := at - Vector2(wide * [0.0, 0.5, 1.0][way], 0)
	draw_string(_font(face), spot + Vector2(3, 4), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(0, 0, 0, 0.4))
	draw_string(_font(face), spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)


func _heading(words: String, y: float) -> void:
	var points := 74
	var wide := _font("round").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if wide > 1050:
		points = int(points * 1050 / wide)
	_write(words, Vector2(76, y), points, CREAM, "round")
	for i: int in 3:
		draw_rect(Rect2(78, y + 22 + i * 9, 420 - i * 60, 5), [ORANGE, MUSTARD, TEAL][i])


func _stripes(at: Vector2, wide: float, thick: float) -> void:
	for i: int in 3:
		draw_rect(Rect2(at.x, at.y + i * thick * 1.45, wide, thick), [ORANGE, MUSTARD, TEAL][i])


# People are smooth and faceless, as people in corporate slides were.

func _person(at: Vector2, s: float, skin: Color, hair: Color, suit: Color, long := false, tie := ORANGE) -> void:
	_glow(at + Vector2(10, 60) * s, Vector2(150, 190) * s, Color(0, 0, 0, 0.35))
	_shape([at.x - 100 * s, at.y + 250 * s, at.x - 92 * s, at.y + 130 * s, at.x - 40 * s, at.y + 92 * s, at.x + 40 * s, at.y + 92 * s, at.x + 92 * s, at.y + 130 * s, at.x + 100 * s, at.y + 250 * s], suit)
	_shape([at.x + 20 * s, at.y + 92 * s, at.x + 40 * s, at.y + 92 * s, at.x + 92 * s, at.y + 130 * s, at.x + 100 * s, at.y + 250 * s, at.x + 50 * s, at.y + 250 * s], suit.darkened(0.25))
	_shape([at.x - 30 * s, at.y + 90 * s, at.x + 30 * s, at.y + 90 * s, at.x, at.y + 170 * s], CREAM)
	if long:
		_oval(at + Vector2(0, 4) * s, Vector2(66, 82) * s, hair)
	else:
		_shape([at.x - 7 * s, at.y + 100 * s, at.x + 7 * s, at.y + 100 * s, at.x + 11 * s, at.y + 158 * s, at.x, at.y + 172 * s, at.x - 11 * s, at.y + 158 * s], tie)
	draw_rect(Rect2(at + Vector2(-20, 44) * s, Vector2(40, 54) * s), skin.darkened(0.2))
	_oval(at, Vector2(46, 58) * s, skin)
	_oval(at + Vector2(16, 6) * s, Vector2(28, 46) * s, skin.darkened(0.09))
	_oval(at + Vector2(-2, 6) * s, Vector2(38, 48) * s, skin.lightened(0.06))
	_shape([at.x - 48 * s, at.y - 2 * s, at.x - 50 * s, at.y - 40 * s, at.x - 26 * s, at.y - 68 * s, at.x + 24 * s, at.y - 70 * s, at.x + 50 * s, at.y - 40 * s, at.x + 48 * s, at.y - 2 * s, at.x + 34 * s, at.y - 32 * s, at.x - 22 * s, at.y - 36 * s], hair)
	draw_arc(at + Vector2(0, 16) * s, 20 * s, 0.5, PI - 0.5, 14, skin.darkened(0.45), 4 * s, true)
	for side: float in [-16.0, 16.0]:
		_oval(at + Vector2(side, -4) * s, Vector2(4, 5) * s, Color("3a2620"))


## Dark bob, white collar, small star. Never quite in focus.
func _ivy(at: Vector2, s: float, blurred := true) -> void:
	_glow(at + Vector2(0, 70) * s, Vector2(160, 200) * s, Color(0, 0, 0, 0.3))
	_shape([at.x - 84 * s, at.y + 250 * s, at.x - 76 * s, at.y + 130 * s, at.x - 34 * s, at.y + 92 * s, at.x + 34 * s, at.y + 92 * s, at.x + 76 * s, at.y + 130 * s, at.x + 84 * s, at.y + 250 * s], Color("2c3440"))
	_shape([at.x - 34 * s, at.y + 86 * s, at.x + 34 * s, at.y + 86 * s, at.x + 44 * s, at.y + 104 * s, at.x, at.y + 150 * s, at.x - 44 * s, at.y + 104 * s], CREAM)
	_star(at + Vector2(-52, 142) * s, 13 * s, MUSTARD)
	_oval(at + Vector2(0, -4) * s, Vector2(58, 70) * s, Color("1c1512"))
	draw_rect(Rect2(at + Vector2(-57, -2) * s, Vector2(114, 58) * s), Color("1c1512"))
	draw_rect(Rect2(at + Vector2(-16, 44) * s, Vector2(32, 48) * s), Color("d9ac8c"))
	_oval(at + Vector2(0, 6) * s, Vector2(40, 52) * s, Color("efc6a6"))
	draw_rect(Rect2(at + Vector2(-40, -44) * s, Vector2(80, 26) * s), Color("1c1512"))
	if blurred:
		for i: int in 6:
			_glow(at + Vector2(-26 + i * 14, 8) * s, Vector2(46, 60) * s, Color(0.96, 0.8, 0.68, 0.55))


func _skyline(y: float, tint: Color) -> void:
	var x := -10.0
	while x < 1200:
		var wide := _dice.randf_range(40, 110)
		var tall := _dice.randf_range(40, 190)
		draw_rect(Rect2(x, y - tall, wide, tall + 400), tint)
		x += wide


# The slides

func _draw_title() -> void:
	_glow(Vector2(600, 640), Vector2(900, 460), Color(1.0, 0.72, 0.36, 0.7))
	for i: int in 13:
		draw_line(Vector2(600, 560), Vector2(600, 560) + Vector2(1400, 0).rotated(PI + PI * i / 12.0), Color(1, 0.85, 0.55, 0.1), 5, true)
	_shape([0, 560, 1200, 560, 1200, 800, 0, 800], Color("3a1c1c"))
	for i: int in 17:
		draw_line(Vector2(600 + (i - 8) * 30, 560), Vector2(600 + (i - 8) * 210, 800), Color(1, 0.62, 0.3, 0.4), 3, true)
	for i: int in 6:
		draw_line(Vector2(0, 560 + i * i * 9.5), Vector2(1200, 560 + i * i * 9.5), Color(1, 0.62, 0.3, 0.4), 3)
	_star(Vector2(600, 190), 120, CREAM)
	_glow(Vector2(600, 190), Vector2(260, 260), Color(1, 0.95, 0.8, 0.5))
	_write("Welcome to", Vector2(600, 385), 58, CREAM, "script", 1)
	_write("VESPER MUTUAL", Vector2(600, 490), 118, CREAM, "round", 1)
	_stripes(Vector2(330, 516), 540, 9)
	_write("An orientation for the Records Division", Vector2(600, 720), 44, MUSTARD, "sign", 1)


func _draw_history() -> void:
	_glow(Vector2(830, 330), Vector2(420, 330), Color(1, 0.86, 0.6, 0.5))
	_shape([430, 590, 1200, 560, 1200, 800, 430, 800], Color("7a5a30"))
	for spot: Array in [[620, 560, 1.0], [980, 545, 0.7]]:
		var x: float = spot[0]
		var y: float = spot[1]
		var s: float = spot[2]
		_shape([x - 130 * s, y, x - 130 * s, y - 130 * s, x, y - 220 * s, x + 130 * s, y - 130 * s, x + 130 * s, y], Color("8f3324"))
		_shape([x, y - 220 * s, x + 130 * s, y - 130 * s, x + 130 * s, y, x + 40 * s, y], Color("6e261c"))
		_shape([x - 146 * s, y - 122 * s, x, y - 236 * s, x + 146 * s, y - 122 * s, x + 134 * s, y - 112 * s, x, y - 214 * s, x - 134 * s, y - 112 * s], Color("3a2622"))
		draw_rect(Rect2(x - 44 * s, y - 100 * s, 88 * s, 100 * s), CREAM.darkened(0.15))
		draw_line(Vector2(x - 44 * s, y - 100 * s), Vector2(x + 44 * s, y), Color("8f3324"), 7 * s)
		draw_line(Vector2(x + 44 * s, y - 100 * s), Vector2(x - 44 * s, y), Color("8f3324"), 7 * s)
	_shape([300, 690, 1200, 660, 1200, 800, 300, 800], Color("3f7f86"))
	_shape([720, 700, 1080, 690, 1050, 740, 760, 746], CREAM)
	draw_rect(Rect2(790, 640, 220, 56), CREAM.darkened(0.08))
	for i: int in 6:
		draw_rect(Rect2(804 + i * 34, 652, 18, 24), Color("3a5a60"))
	draw_rect(Rect2(880, 580, 26, 62), DARK)
	for i: int in 4:
		_glow(Vector2(905 + i * 46, 560 - i * 26), Vector2(60, 40), Color(1, 1, 1, 0.4))


func _draw_tower() -> void:
	_glow(Vector2(820, 700), Vector2(700, 420), Color(1, 0.6, 0.35, 0.55))
	_skyline(690, Color("4a2c3c"))
	_skyline(760, Color("33202e"))
	for block: Array in [[700, 330, 260], [735, 230, 190], [775, 130, 110], [808, 60, 44]]:
		_across(Rect2(block[0], block[1], block[2], 800), Color("b98a68"), Color("5a3a3c"))
	draw_line(Vector2(830, 62), Vector2(830, 10), Color("c9a080"), 6)
	for row: int in 26:
		for i: int in 12:
			var x := 712 + i * 20.0
			var y := 146 + row * 25.0
			if (y < 236 and (x < 782 or x > 870)) or (y < 336 and (x < 742 or x > 910)):
				continue
			var ours := row in [11, 12]
			draw_rect(Rect2(x, y, 11, 14), Color("ffe9a8") if ours else Color("ffc070") if _dice.randf() < 0.25 else Color("4a3038"))
	_glow(Vector2(830, 440), Vector2(240, 60), Color(1, 0.9, 0.6, 0.5))
	_write("26 & 27", Vector2(660, 452), 52, CREAM, "sign", 2)
	draw_line(Vector2(668, 436), Vector2(704, 436), CREAM, 5)


func _draw_day() -> void:
	var at := Vector2(830, 450)
	_glow(at + Vector2(14, 22), Vector2(330, 330), Color(0, 0, 0, 0.45))
	draw_circle(at, 250, CREAM, true, -1, true)
	var from := deg_to_rad(9 * 30 - 90)
	for part: Array in [[9, 12, ORANGE], [12, 13, MUSTARD], [13, 17, TEAL]]:
		var wedge := PackedVector2Array([at])
		for i: int in 21:
			wedge.append(at + Vector2(222, 0).rotated(deg_to_rad(lerpf(part[0], part[1], i / 20.0) * 30 - 90)))
		draw_colored_polygon(wedge, part[2])
	for i: int in 12:
		var way := Vector2(1, 0).rotated(TAU * i / 12)
		draw_line(at + way * 226, at + way * 244, DARK, 8, true)
	draw_line(at, at + Vector2(130, 0).rotated(deg_to_rad(5.1 * 30 - 90)), DARK, 16, true)
	draw_line(at, at + Vector2(200, 0).rotated(deg_to_rad(6 * 6 - 90)), DARK, 9, true)
	draw_circle(at, 15, DARK, true, -1, true)


func _draw_manager() -> void:
	_shape([0, 610, 1200, 610, 1200, 800, 0, 800], Color("6e4a2c"))
	_across(Rect2(620, 130, 520, 340), Color("8fb4b0"), Color("d8c090"))
	for i: int in 9:
		draw_rect(Rect2(620, 130 + i * 38, 520, 6), Color(0.95, 0.9, 0.78, 0.8))
	_person(Vector2(850, 330), 1.25, Color("e2ab88"), Color("6a5240"), Color("4a4450"))
	_shape([560, 640, 1200, 640, 1200, 700, 560, 700], Color("4c2f1c"))
	_shape([540, 610, 1200, 610, 1200, 646, 540, 646], Color("8a5a34"))
	draw_line(Vector2(1080, 330), Vector2(1050, 630), Color("d8d4cc"), 7, true)
	_shape([1030, 612, 1056, 606, 1062, 630, 1020, 632], Color("b8b4aa"))
	draw_circle(Vector2(660, 598), 13, Color.WHITE, true, -1, true)
	_write("Harold Brandt, Division Manager", Vector2(76, 700), 46, CREAM, "sign")


func _desk(at: Vector2, s: float) -> void:
	_glow(at + Vector2(0, 110) * s, Vector2(180, 50) * s, Color(0, 0, 0, 0.4))
	_shape([at.x - 120 * s, at.y, at.x + 120 * s, at.y, at.x + 134 * s, at.y + 24 * s, at.x - 134 * s, at.y + 24 * s], Color("a8713f"))
	draw_rect(Rect2(at + Vector2(-124, 24) * s, Vector2(60, 90) * s), Color("70482a"))
	draw_rect(Rect2(at + Vector2(70, 24) * s, Vector2(54, 90) * s), Color("5f3c24"))
	_shape([at.x - 50 * s, at.y + 6 * s, at.x - 42 * s, at.y - 34 * s, at.x + 42 * s, at.y - 34 * s, at.x + 50 * s, at.y + 6 * s], Color("cfc4a8"))
	draw_rect(Rect2(at + Vector2(-34, -78) * s, Vector2(68, 50) * s), Color.WHITE)
	draw_rect(Rect2(at + Vector2(-54, -40) * s, Vector2(108, 13) * s), DARK)


func _draw_typing() -> void:
	_shape([0, 380, 1200, 380, 1200, 800, 0, 800], Color("8a4a2a"))
	for i: int in 6:
		_glow(Vector2(100 + i * 200, 250), Vector2(170, 60), Color(1, 0.95, 0.8, 0.6))
		draw_rect(Rect2(40 + i * 200, 236, 120, 10), Color("fff6dc"))
	for row: int in 3:
		var s: float = [0.55, 0.8, 1.15][row]
		for i: int in 4 - row / 2:
			var x := 600 + (i - (3 - row / 2) / 2.0) * 330 * s
			var y: float = [430, 530, 680][row]
			var tint: Color = [Color("c9864a"), Color("4f8a84"), Color("b5562a"), Color("d8a840")][(i + row) % 4]
			# Seen from behind, each at a machine.
			_desk(Vector2(x, y - 30 * s), s)
			_shape([x - 58 * s, y + 70 * s, x - 48 * s, y - 34 * s, x - 20 * s, y - 52 * s, x + 20 * s, y - 52 * s, x + 48 * s, y - 34 * s, x + 58 * s, y + 70 * s], tint)
			_shape([x + 10 * s, y - 52 * s, x + 20 * s, y - 52 * s, x + 48 * s, y - 34 * s, x + 58 * s, y + 70 * s, x + 26 * s, y + 70 * s], tint.darkened(0.2))
			_oval(Vector2(x, y - 84 * s), Vector2(35, 43) * s, [Color("3a2620"), Color("8a5a34"), Color("1c1512"), Color("b08050")][(i * 3 + row) % 4])
			draw_rect(Rect2(x - 44 * s, y + 26 * s, 88 * s, 60 * s), Color("5a3022"))


func _draw_tubes() -> void:
	var spots := {"A": Vector2(180, 640), "B": Vector2(400, 640), "C": Vector2(620, 640), "D": Vector2(840, 640), "E": Vector2(400, 330), "F": Vector2(740, 330)}
	for thick: Array in [[34, Color("6a4a20")], [24, Color("d8a850")], [8, Color("fff0c0")]]:
		var shift := Vector2(-5, -5) if thick[0] == 8 else Vector2.ZERO
		for line: Array in [[Vector2(180, 500), Vector2(1010, 500)], [Vector2(1010, 500), Vector2(1010, 215)], [Vector2(400, 215), Vector2(1200, 215)]]:
			draw_line(line[0] + shift, line[1] + shift, thick[1], thick[0], true)
		for id: String in spots:
			var spot: Vector2 = spots[id]
			draw_line(spot + shift, Vector2(spot.x, 500 if spot.y > 500 else 215) + shift, thick[1], thick[0], true)
	for id: String in spots:
		var spot: Vector2 = spots[id]
		_glow(spot + Vector2(6, 12), Vector2(90, 90), Color(0, 0, 0, 0.5))
		draw_circle(spot, 56, CREAM, true, -1, true)
		draw_circle(spot, 47, TEAL if spot.y > 500 else ORANGE, true, -1, true)
		_write(id, spot + Vector2(0, 24), 68, CREAM, "round", 1)
	_glow(Vector2(1180, 215), Vector2(120, 60), Color(0, 0, 0, 0.75))
	_oval(Vector2(700, 500), Vector2(44, 15), Color("7a2a20"))
	draw_rect(Rect2(664, 487, 12, 26), DARK)
	draw_rect(Rect2(724, 487, 12, 26), DARK)


func _draw_archive() -> void:
	var far := Vector2(720, 380)
	for i: int in range(0, 8):
		var near := pow(0.7, i)
		var next := pow(0.7, i + 1)
		for side: float in [-1.0, 1.0]:
			var shade := Color("6f7a66").lerp(Color("2a1a18"), 0.1 + i * 0.1)
			var x0 := far.x + side * 760 * near
			var x1 := far.x + side * 760 * next
			_shape([x0, far.y - 560 * near, x1, far.y - 560 * next, x1, far.y + 520 * next, x0, far.y + 520 * near], shade)
			for shelf: int in 6:
				var a := -500.0 + shelf * 168
				for box_at: int in 3:
					var t0 := box_at / 3.0 + 0.03
					var t1 := (box_at + 1) / 3.0 - 0.02
					var s0 := lerpf(near, next, t0)
					var s1 := lerpf(near, next, t1)
					var tint := Color("b08a5c").lerp(Color("d8b078"), _dice.randf()).lerp(Color("2a1a18"), 0.08 + i * 0.1)
					_shape([far.x + side * 756 * s0, far.y + a * s0, far.x + side * 756 * s1, far.y + a * s1, far.x + side * 756 * s1, far.y + (a + 128) * s1, far.x + side * 756 * s0, far.y + (a + 128) * s0], tint)
	_shape([far.x - 760, 900, far.x + 760, 900, far.x + 44, far.y + 30, far.x - 44, far.y + 30], Color("4a2f26"))
	_glow(far, Vector2(130, 150), Color(1, 0.88, 0.6, 0.9))
	for i: int in 5:
		_glow(Vector2(far.x, far.y - 470 * pow(0.62, i)), Vector2(200, 46) * pow(0.62, i), Color(1, 0.93, 0.75, 0.9))


func _draw_computer() -> void:
	_shape([420, 640, 1200, 640, 1200, 800, 420, 800], Color("4a2f26"))
	_glow(Vector2(820, 380), Vector2(480, 400), Color(0.35, 0.9, 0.5, 0.3))
	_shape([560, 610, 590, 170, 1060, 170, 1090, 610], Color("cfc4a8"))
	_shape([1000, 170, 1060, 170, 1090, 610, 1010, 610], Color("a89c80"))
	_shape([616, 540, 630, 216, 980, 216, 990, 540], Color("0c1a10"))
	var lines := ["VESPER MUTUAL", "FILES    2,041,906", "OPEN     1", "", "GOOD EVENING_"]
	for i: int in lines.size():
		draw_string(_font("terminal"), Vector2(650, 280 + i * 56), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("62f08a"))
	_glow(Vector2(805, 380), Vector2(260, 220), Color(0.4, 1, 0.55, 0.25))
	_shape([540, 650, 1110, 650, 1160, 740, 500, 740], Color("cfc4a8"))
	for row: int in 4:
		for i: int in 16:
			draw_rect(Rect2(556 - row * 9 + i * (33.5 + row * 1.1), 660 + row * 19, 27, 13), Color("5a4a40") if (i + row) % 7 else ORANGE)


func _draw_growth() -> void:
	draw_line(Vector2(150, 690), Vector2(1100, 690), CREAM, 6)
	draw_line(Vector2(150, 690), Vector2(150, 230), CREAM, 6)
	for i: int in 5:
		draw_line(Vector2(150, 690 - i * 95), Vector2(1100, 690 - i * 95), Color(1, 1, 1, 0.16), 3)
	var tall := [120.0, 160, 215, 262, 330, 410, 410]
	for i: int in 7:
		var x := 190 + i * 128.0
		var tint: Color = [TEAL, MUSTARD, ORANGE][i % 3]
		var h: float = tall[i]
		if i == 6: # Drawn, but only just.
			draw_rect(Rect2(x, 690 - h, 80, h), Color(1, 1, 1, 0.35), false, 3)
			_write("1987", Vector2(x + 40, 740), 40, Color(1, 1, 1, 0.35), "sign", 1)
			continue
		_shape([x + 80, 690, x + 80, 690 - h, x + 104, 666 - h, x + 104, 666], tint.darkened(0.4))
		_shape([x, 690 - h, x + 24, 666 - h, x + 104, 666 - h, x + 80, 690 - h], tint.lightened(0.3))
		_fade(Rect2(x, 690 - h, 80, h), tint.lightened(0.1), tint.darkened(0.15))
		_write(str(1981 + i), Vector2(x + 40, 740), 40, CREAM, "sign", 1)


func _draw_stairs() -> void:
	_glow(Vector2(950, 260), Vector2(380, 300), Color(1, 0.85, 0.55, 0.6))
	for i: int in 13:
		var x := 420 + i * 62.0
		var y := 740 - i * 42.0
		draw_rect(Rect2(x, y, 800, 60), Color("d89a5c").lerp(Color("6a3a2c"), 1.0 - i / 13.0))
		draw_rect(Rect2(x, y, 800, 8), Color("ffd9a0").lerp(Color("a06a4c"), 1.0 - i / 13.0))
	draw_rect(Rect2(1010, 60, 130, 176), Color("5a2f24"))
	draw_rect(Rect2(1022, 72, 106, 164), Color("fff0c8"))
	_glow(Vector2(1075, 150), Vector2(170, 190), Color(1, 0.95, 0.75, 0.6))
	draw_rect(Rect2(1000, 18, 150, 36), Color("7a1c14"))
	_write("EXIT", Vector2(1075, 48), 34, Color("ffb090"), "sign", 1)
	for i: int in 5: # Footprints, going up. There are none coming down.
		var spot := Vector2(500 + i * 124, 716 - i * 84)
		_oval(spot, Vector2(19, 7), Color(0.2, 0.08, 0.05, 0.7))
		_oval(spot + Vector2(62, -42), Vector2(19, 7), Color(0.2, 0.08, 0.05, 0.7))


func _draw_coffee() -> void:
	_shape([0, 600, 1200, 560, 1200, 800, 0, 800], Color("7a4c2a"))
	_glow(Vector2(780, 640), Vector2(420, 90), Color(0, 0, 0, 0.45))
	_oval(Vector2(780, 640), Vector2(300, 56), Color("e8dcc0"))
	_oval(Vector2(780, 632), Vector2(230, 38), Color("cbbd9c"))
	draw_arc(Vector2(960, 480), 74, -1.3, 1.5, 24, Color("d8a23c"), 28, true)
	_shape([590, 370, 970, 370, 930, 620, 880, 646, 680, 646, 630, 620], MUSTARD)
	_shape([830, 370, 970, 370, 930, 620, 880, 646, 800, 646], Color("c08a2c"))
	_oval(Vector2(780, 370), Vector2(190, 38), Color("f4d38a"))
	_oval(Vector2(780, 376), Vector2(172, 30), Color("2c1610"))
	_star(Vector2(740, 510), 56, CREAM)
	for i: int in 9:
		_glow(Vector2(720 + 60 * sin(i * 0.9), 330 - i * 32), Vector2(60 + i * 7, 54), Color(1, 0.96, 0.88, 0.26 - i * 0.02))


func _draw_benefits() -> void:
	var at := Vector2(860, 370)
	_glow(at + Vector2(20, 60), Vector2(400, 300), Color(0, 0, 0, 0.35))
	for i: int in 6:
		var a := PI + PI * i / 6
		var b := PI + PI * (i + 1) / 6
		var rib := PackedVector2Array([at + Vector2(0, -20)])
		for j: int in 9:
			var t := lerpf(a, b, j / 8.0)
			rib.append(at + Vector2(cos(t) * 290, sin(t) * 230 - sin(PI * j / 8.0) * 24))
		draw_colored_polygon(rib, [ORANGE, MUSTARD, TEAL][i % 3].darkened(0.04 * i))
	draw_line(at + Vector2(0, -236), at + Vector2(0, -270), DARK, 9, true)
	draw_line(at + Vector2(0, -24), at + Vector2(0, 290), Color("5a3420"), 13, true)
	draw_arc(at + Vector2(-34, 290), 34, 0, PI, 20, Color("5a3420"), 13, true)
	for i: int in 3:
		_glow(at + Vector2(-90 + i * 90, 236), Vector2(60, 90), Color(0, 0, 0, 0.25))
		_shape([at.x - 118 + i * 90, at.y + 300, at.x - 108 + i * 90, at.y + 200, at.x - 72 + i * 90, at.y + 200, at.x - 62 + i * 90, at.y + 300], [Color("4f8a84"), Color("3a2c22"), Color("c79a34")][i])
		draw_circle(at + Vector2(-90 + i * 90, 170), 27, [Color("e2ab88"), Color("8a5a3c"), Color("f0c8a4")][i], true, -1, true)


const CREW := [["e2ab88", "3a2620", "4a4450"], ["8a5a3c", "1c1512", "7a4a30"], ["f0c8a4", "b08050", "3f6f6a"], ["c98e68", "5a3a2a", "8a3a2a"], ["6a4630", "14100e", "b08a44"], ["f0c0a0", "8a8078", "33303c"], ["d8a080", "6a3a24", "56683f"]]


func _crew_room() -> void:
	_shape([0, 560, 1200, 560, 1200, 800, 0, 800], Color("6a3f28"))
	for i: int in 5:
		_across(Rect2(60 + i * 226, 210, 176, 190), Color("f0c890"), Color("c98a58"))
	_stripes(Vector2(0, 432), 1200, 12)


func _draw_people() -> void:
	_crew_room()
	for i: int in 7:
		var back := i % 2 == 0
		_person(Vector2(120 + i * 148, 330 if back else 420), 0.86, Color(CREW[i][0]), Color(CREW[i][1]), Color(CREW[i][2]), i in [1, 2, 4], [ORANGE, TEAL, MUSTARD][i % 3])
	_ivy(Vector2(1124, 360), 0.82)


func _draw_people_later() -> void:
	_crew_room()
	for i: int in 7:
		var x := 120 + i * 148.0
		var y := 560.0 if i % 2 == 0 else 640.0
		_glow(Vector2(x, y + 110), Vector2(90, 22), Color(0, 0, 0, 0.45))
		_shape([x - 46, y - 90, x + 46, y - 90, x + 40, y, x - 40, y], Color("8a4a2c"))
		_shape([x - 50, y, x + 50, y, x + 60, y + 22, x - 60, y + 22], Color("a8603a"))
		draw_line(Vector2(x, y + 22), Vector2(x, y + 100), DARK, 10)
		draw_line(Vector2(x - 40, y + 106), Vector2(x + 40, y + 106), DARK, 9)
	_ivy(Vector2(1124, 360), 0.82, false)
	for side: float in [-14.0, 14.0]:
		_oval(Vector2(1124 + side, 360), Vector2(3.6, 4.6), DARK)
	draw_arc(Vector2(1124, 372), 15, 0.5, PI - 0.5, 12, Color("a85a48"), 3, true)


func _draw_your_desk() -> void:
	_glow(Vector2(720, 420), Vector2(520, 380), Color(1, 0.78, 0.42, 0.75))
	_shape([0, 640, 1200, 640, 1200, 800, 0, 800], Color("2e1a16"))
	_shape([360, 560, 1080, 560, 1130, 616, 310, 616], Color("a8713f"))
	draw_rect(Rect2(330, 616, 200, 184), Color("5f3c24"))
	draw_rect(Rect2(920, 616, 190, 184), Color("4f311d"))
	draw_line(Vector2(860, 566), Vector2(830, 370), MUSTARD, 11, true)
	draw_line(Vector2(830, 370), Vector2(730, 330), MUSTARD, 11, true)
	_shape([660, 390, 700, 306, 766, 330, 772, 390], Color("b5562a"))
	_shape([664, 392, 768, 392, 900, 566, 520, 566], Color(1, 0.93, 0.7, 0.35))
	_oval(Vector2(866, 572), Vector2(60, 13), Color("8a5a24"))
	_shape([600, 574, 760, 574, 772, 600, 590, 600], CREAM)
	_oval(Vector2(480, 574), Vector2(30, 10), CREAM)
	draw_rect(Rect2(454, 540, 52, 36), CREAM)
	_glow(Vector2(480, 500), Vector2(36, 60), Color(1, 1, 1, 0.3))
	_shape([600, 800, 616, 640, 800, 640, 816, 800], Color("2f6a66"))
	_shape([616, 640, 800, 640, 796, 656, 620, 656], Color("4f918b"))


## The room you are in: a cart, a beam, a screen, and someone watching it.
func _draw_you() -> void:
	draw_rect(Rect2(0, 0, 1200, 800), Color("1a0f0e"))
	_glow(Vector2(640, 280), Vector2(560, 380), Color(0.9, 0.6, 0.35, 0.4))
	var deep := Rect2(400, 90, 480, 320)
	for i: int in 4:
		draw_rect(deep.grow(8), Color("0c0807"))
		_fade(deep, Color("5a3020"), Color("b5703c"))
		var foot := deep.end.y
		var middle := deep.get_center().x
		var s := deep.size.x / 480.0
		if i == 3:
			draw_rect(deep, Color("fff0d0"))
			break
		_shape([middle - 60 * s, foot, middle - 46 * s, foot - 86 * s, middle + 46 * s, foot - 86 * s, middle + 60 * s, foot], DARK)
		draw_circle(Vector2(middle, foot - 116 * s), 32 * s, DARK, true, -1, true)
		deep = Rect2(deep.position + deep.size * Vector2(0.27, 0.1), deep.size * 0.46)
	_shape([640, 800, 400, 410, 880, 410], Color(1, 0.85, 0.6, 0.07))
	_shape([480, 800, 506, 610, 566, 570, 714, 570, 774, 610, 800, 800], Color("0a0606"))
	draw_circle(Vector2(640, 500), 76, Color("0a0606"), true, -1, true)
	draw_arc(Vector2(640, 500), 77, PI * 1.12, PI * 1.88, 30, Color(1, 0.8, 0.5, 0.55), 5, true)
	draw_arc(Vector2(640, 740), 178, PI * 1.22, PI * 1.78, 30, Color(1, 0.8, 0.5, 0.25), 5, true)


func _draw_closing() -> void:
	_glow(Vector2(600, 760), Vector2(1000, 330), Color(1, 0.55, 0.3, 0.6))
	for i: int in 70:
		draw_circle(Vector2(_dice.randf_range(0, 1200), _dice.randf_range(0, 420)), _dice.randf_range(1, 2.6), Color(1, 1, 1, _dice.randf_range(0.2, 0.7)))
	_skyline(770, Color("1c1220"))
	draw_rect(Rect2(560, 470, 80, 330), Color("140c18"))
	draw_rect(Rect2(586, 420, 28, 60), Color("140c18"))
	draw_rect(Rect2(594, 566, 13, 17), Color("ffe9a8"))
	_glow(Vector2(600, 574), Vector2(60, 60), Color(1, 0.9, 0.6, 0.7))
	_glow(Vector2(600, 170), Vector2(320, 320), Color(1, 0.95, 0.85, 0.4))
	_star(Vector2(600, 170), 118, Color("fffaf0"))
	_write("We will be there.", Vector2(600, 372), 86, CREAM, "script", 1)
