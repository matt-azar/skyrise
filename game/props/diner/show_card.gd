class_name DinerShowCard
extends Control
## What the drive-in throws on the screen that is painted and not filmed: the
## intermission clock, the good night card, and Walter's glass slides for the snack bar.

const SIZE := Vector2i(640, 480)
const TURQUOISE := Color("2fa39b")
const DEEP := Color("12363d")
const CREAM := Color("f6ecd2")
const CHERRY := Color("cf2a33")
const BUTTER := Color("f4c94f")
const INK := Color("1d2226")
## Each slide: ground, burst, script line, large line, small line, and what is drawn.
const SLIDES: Array[Array] = [
	["cf2a33", "f4c94f", "Hungry?", "Comet Burger", "comet_burger", "burger"],
	["2fa39b", "f6ecd2", "Ice cold", "Cherry Comet", "cherry_cola", "glass"],
	["f4c94f", "cf2a33", "Hot! Fresh!", "French Fries", "fries", "fries"],
	["12363d", "2fa39b", "Two straws", "Chocolate Shake", "chocolate_shake", "shake"],
	["f6ecd2", "2fa39b", "Mother's best", "Cherry Pie", "cherry_pie", "pie"],
	["23263f", "f4c94f", "Lost a tooth, a shoe, a child?", "Ask Dot", "", "lost"],
	["2fa39b", "f4c94f", "Fathers!", "Lights off, please", "", "car"],
	["0b1022", "f6ecd2", "", "", "", "sky"],
]

var _what := ""
var _left := 0


static func tone(card: String) -> Color:
	if card.begins_with("slide_"):
		return Color(String(SLIDES[int(card.trim_prefix("slide_"))][0])).lerp(Color.WHITE, 0.45)
	return Color("a5e0d6") if card == "intermission" else Color("8fa4dc")


static func slide_name(which: int) -> String:
	return String(SLIDES[which][3]) if not String(SLIDES[which][3]).is_empty() else "no label"


func _init() -> void:
	size = SIZE


func show_card(what: String, left: int) -> void:
	_what = what
	_left = left
	queue_redraw()


func _draw() -> void:
	if _what == "intermission":
		_draw_intermission()
	elif _what == "good_night":
		_draw_good_night()
	elif _what.begins_with("slide_"):
		_draw_slide(SLIDES[int(_what.trim_prefix("slide_"))])


func _draw_intermission() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), TURQUOISE)
	_burst(Vector2(320, 262), 560, 16, TURQUOISE.lightened(0.10), _left * 0.05)
	for i: int in 9:
		_star(Vector2(40 + (i * 137) % 580, 40 + (i * 211) % 410), 13.0 + i % 3 * 5, CREAM)
	_write("Intermission", 92, Vector2(326, 96), DEEP, "script")
	_write("Intermission", 92, Vector2(320, 90), CREAM, "script")
	var middle := Vector2(320, 262)
	draw_circle(middle + Vector2(6, 7), 132, DEEP)
	draw_circle(middle, 132, CREAM)
	draw_circle(middle, 118, CHERRY)
	var part_left := clampf(float(_left) / 100.0, 0.0, 1.0)
	_wedge(middle, 118, part_left, BUTTER)
	draw_circle(middle, 74, CREAM)
	for i: int in 12:
		var out := Vector2.from_angle(TAU * i / 12.0)
		draw_line(middle + out * 122, middle + out * 129, INK, 4.0, true)
	_write(str(_left), 92, middle + Vector2(0, 33), INK, "bold")
	_write("SECONDS TO SHOW TIME", 34, Vector2(320, 434), CREAM, "sign")
	_write("The snack bar is behind you", 24, Vector2(320, 466), DEEP, "round")


func _draw_good_night() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("14204a"))
	for i: int in 60:
		draw_circle(Vector2((i * 173) % 640, (i * 97) % 300), 1.2 + i % 3 * 0.6, Color(CREAM, 0.8))
	_comet(Vector2(470, 90), 1.0)
	var hill := PackedVector2Array([Vector2(0, 480), Vector2(0, 380), Vector2(160, 345), Vector2(340, 372), Vector2(520, 340), Vector2(640, 362), Vector2(640, 480)])
	draw_colored_polygon(hill, Color("0b1230"))
	_write("Good Night", 108, Vector2(320, 212), BUTTER, "script")
	_write("PLEASE PUT THE SPEAKER BACK", 33, Vector2(320, 286), CREAM, "sign")
	_write("before you drive away", 28, Vector2(320, 322), CREAM, "round")
	_write("See you Friday", 26, Vector2(320, 432), Color(CREAM, 0.75), "hand")


func _draw_slide(slide: Array) -> void:
	var ground := Color(String(slide[0]))
	var second := Color(String(slide[1]))
	var ink := INK if ground.get_luminance() > 0.45 else CREAM
	draw_rect(Rect2(Vector2.ZERO, SIZE), ground)
	if slide[5] == "sky": # The one that nobody painted
		for i: int in 90:
			draw_circle(Vector2((i * 173 + i * i * 7) % 640, (i * 97 + i * i * 3) % 480), 0.8 + i % 4 * 0.5, Color(1, 1, 1, 0.75))
		draw_circle(Vector2(402, 171), 3.4, Color.WHITE)
		draw_line(Vector2(402, 171), Vector2(366, 183), Color(1, 1, 1, 0.35), 1.5, true)
		_write("we saw it first", 24, Vector2(320, 440), Color(1, 1, 1, 0.6), "hand")
		return
	_burst(Vector2(430, 255), 520, 14, ground.lerp(second, 0.22), 0.1)
	_blob(Vector2(430, 262), Vector2(178, 150), second)
	match String(slide[5]):
		"burger":
			_burger(Vector2(430, 270))
		"glass":
			_glass(Vector2(430, 262), Color("7c1626"), false)
		"shake":
			_glass(Vector2(430, 262), Color("a8714a"), true)
		"fries":
			_fries(Vector2(430, 270))
		"pie":
			_pie(Vector2(430, 280))
		"lost":
			_write("?", 210, Vector2(430, 336), CHERRY, "bold")
		"car":
			_car(Vector2(430, 280))
	_write_left(String(slide[2]), 56 if String(slide[2]).length() < 16 else 38, Vector2(36, 88), ink, "script")
	var large := String(slide[3])
	var row := 0
	for word: String in _two_lines(large):
		_write_left(word, 62 if word.length() < 9 else 48, Vector2(36, 196 + row * 60), ink, "bold")
		row += 1
	var item := Diner.item(String(slide[4]))
	if not item.is_empty():
		var tag := Vector2(116, 368)
		draw_circle(tag + Vector2(4, 5), 58, Color(0, 0, 0, 0.35))
		draw_circle(tag, 58, CREAM)
		draw_arc(tag, 51, 0, TAU, 48, CHERRY, 4.0, true)
		_write(Diner.money(int(item.price)), 46, tag + Vector2(0, 17), CHERRY, "bold")
	_write_left("AT THE COMET SNACK BAR" if not item.is_empty() else "THE COMET DRIVE-IN", 21, Vector2(36, 458), ink, "sign")
	_comet(Vector2(560, 60), 0.7)


func _two_lines(text: String) -> PackedStringArray:
	return text.split(" ", true, 1) if text.length() < 16 else PackedStringArray([text.get_slice(",", 0) + ",", text.get_slice(", ", 1)])


# Drawing -----------------------------------------------------------------------------------

func _burst(at: Vector2, radius: float, rays: int, color: Color, turn: float) -> void:
	for i: int in rays:
		var a := TAU * i / rays + turn
		draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a) * radius, at + Vector2.from_angle(a + PI / rays) * radius]), color)


func _star(at: Vector2, size_: float, color: Color) -> void:
	for i: int in 4:
		var out := Vector2.from_angle(PI / 4.0 * i) * size_ * (1.0 if i % 2 == 0 else 0.5)
		draw_line(at - out, at + out, color, 2.0, true)


func _comet(at: Vector2, scale_: float) -> void:
	for i: int in 3:
		var start := at + Vector2(-6, (i - 1) * 9.0) * scale_
		draw_line(start, start + Vector2(-90 + absi(i - 1) * 26, 34) * scale_, CREAM, 4.0 * scale_, true)
	draw_circle(at, 17 * scale_, BUTTER)
	_star(at, 30 * scale_, BUTTER)


func _wedge(at: Vector2, radius: float, amount: float, color: Color) -> void:
	if amount < 0.01:
		return
	var points := PackedVector2Array([at])
	for i: int in 41:
		points.append(at + Vector2.from_angle(-PI / 2.0 - TAU * minf(amount, 0.999) * i / 40.0) * radius)
	draw_colored_polygon(points, color)


## A soft boomerang-like patch.
func _blob(at: Vector2, half: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 48:
		var a := TAU * i / 48.0
		points.append(at + Vector2(cos(a), sin(a)) * half * (1.0 + 0.13 * sin(a * 3.0 + 0.7)))
	draw_colored_polygon(points, color)


func _oval(at: Vector2, half: Vector2, color: Color, from := 0.0, to := TAU) -> void:
	var points := PackedVector2Array()
	for i: int in 41:
		var a := lerpf(from, to, i / 40.0)
		points.append(at + Vector2(cos(a), sin(a)) * half)
	draw_colored_polygon(points, color)


func _burger(at: Vector2) -> void:
	_oval(at + Vector2(0, 66), Vector2(140, 20), Color(CREAM, 0.95))
	_oval(at + Vector2(0, 28), Vector2(104, 34), Color("c9843c"), 0, PI)
	for row: int in 2:
		var y := at.y + 14 - row * 34
		draw_rect(Rect2(at.x - 110, y, 220, 20), Color("5b2f1c"))
		draw_colored_polygon(PackedVector2Array([Vector2(at.x - 114, y), Vector2(at.x + 114, y), Vector2(at.x + 60, y + 17), Vector2(at.x + 10, y + 3), Vector2(at.x - 50, y + 16)]), BUTTER)
	draw_rect(Rect2(at.x - 116, at.y - 32, 232, 11), Color("6fa53e"))
	_oval(at + Vector2(0, -30), Vector2(110, 72), Color("d9964a"), PI, TAU)
	for i: int in 11:
		_oval(at + Vector2(-70 + i * 14, -62 - (i * 37) % 24), Vector2(5, 3), CREAM)


func _glass(at: Vector2, drink: Color, shake: bool) -> void:
	var rim := 58.0
	var foot := 40.0
	draw_colored_polygon(PackedVector2Array([at + Vector2(-rim, -88), at + Vector2(rim, -88), at + Vector2(foot, 84), at + Vector2(-foot, 84)]), Color(1, 1, 1, 0.55))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-rim + 6, -62), at + Vector2(rim - 6, -62), at + Vector2(foot - 4, 76), at + Vector2(-foot + 4, 76)]), drink)
	draw_line(at + Vector2(-30, -58), at + Vector2(-22, 66), Color(1, 1, 1, 0.35), 8.0, true)
	draw_line(at + Vector2(12, -60), at + Vector2(38, -142), CHERRY, 9.0, true)
	if shake:
		draw_line(at + Vector2(-8, -60), at + Vector2(-34, -138), CHERRY, 9.0, true)
		for x: float in [-34.0, 0.0, 34.0]:
			draw_circle(at + Vector2(x, -80 - (12.0 if x == 0.0 else 0.0)), 28, CREAM)
	draw_circle(at + Vector2(-14, -98 if shake else -72), 13, CHERRY)
	draw_arc(at + Vector2(-2, -112 if shake else -86), 18, PI, PI * 1.6, 12, Color("3d6b34"), 3.0, true)
	_oval(at + Vector2(0, 88), Vector2(56, 9), Color(1, 1, 1, 0.7))


func _fries(at: Vector2) -> void:
	for i: int in 13:
		var x := -66.0 + i * 11.0
		var up := 92.0 + (i * 53) % 40
		draw_line(at + Vector2(x * 0.75, 10), at + Vector2(x * 1.15, -up), Color("e8b23a") if i % 2 == 0 else Color("f7d272"), 11.0, true)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-80, -34), at + Vector2(-40, -14), at + Vector2(0, -8), at + Vector2(40, -14), at + Vector2(80, -34), at + Vector2(60, 86), at + Vector2(-60, 86)]), CREAM)
	for x: float in [-44.0, -14.0, 16.0, 46.0]:
		draw_line(at + Vector2(x * 1.25, -12), at + Vector2(x, 84), TURQUOISE, 9.0, true)


func _pie(at: Vector2) -> void:
	_oval(at + Vector2(0, 52), Vector2(142, 24), TURQUOISE.darkened(0.25))
	_oval(at + Vector2(0, 46), Vector2(134, 20), CREAM)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-104, 36), at + Vector2(96, 44), at + Vector2(96, -4), at + Vector2(-104, 20)]), CHERRY.darkened(0.2))
	for i: int in 8:
		draw_circle(at + Vector2(-70 + i * 22, 30 - i * 1.2), 11, CHERRY)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-108, 22), at + Vector2(98, -6), at + Vector2(82, -56), at + Vector2(40, -62)]), Color("d79a4e"))
	for i: int in 4:
		draw_line(at + Vector2(-50 + i * 38, 6 - i * 6), at + Vector2(4 + i * 24, -40 - i * 5), Color("a8662a"), 6.0, true)
	draw_circle(at + Vector2(92, -30), 18, Color("d79a4e"))


func _car(at: Vector2) -> void:
	draw_rect(Rect2(at.x - 130, at.y, 260, 44), CHERRY)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-70, 2), at + Vector2(-42, -46), at + Vector2(52, -46), at + Vector2(82, 2)]), CREAM)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-52, 0), at + Vector2(-34, -36), at + Vector2(0, -36), at + Vector2(0, 0)]), DEEP)
	draw_colored_polygon(PackedVector2Array([at + Vector2(10, 0), at + Vector2(10, -36), at + Vector2(44, -36), at + Vector2(62, 0)]), DEEP)
	draw_colored_polygon(PackedVector2Array([at + Vector2(130, 0), at + Vector2(150, -22), at + Vector2(130, 30)]), CHERRY)
	draw_rect(Rect2(at.x - 134, at.y + 28, 270, 9), CREAM)
	for x: float in [-78.0, 82.0]:
		draw_circle(at + Vector2(x, 46), 28, INK)
		draw_circle(at + Vector2(x, 46), 13, CREAM)
	draw_circle(at + Vector2(-126, 16), 10, BUTTER)
	draw_line(at + Vector2(-160, -30), at + Vector2(-100, 60), INK, 9.0, true)


func _write(text: String, font_size: int, at: Vector2, color: Color, font_id: String) -> void:
	var font := Lettering.font(font_id)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _write_left(text: String, font_size: int, at: Vector2, color: Color, font_id: String) -> void:
	draw_string(Lettering.font(font_id), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
