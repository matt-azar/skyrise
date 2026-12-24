class_name HotelPicture
extends Control
## The hotel's pictures: flat shapes and few colors, in the manner of old travel
## posters.

const SIZE := Vector2i(640, 480)
const COUNT := 11

const NIGHT := Color("#14232e")
const DUSK := Color("#2f5560")
const SEA := Color("#1f3d46")
const CREAM := Color("#ecdcb4")
const GOLD := Color("#c9a050")
const RUST := Color("#a34a2c")
const WINE := Color("#5a1c24")
const GREEN := Color("#24493c")
const INK := Color("#10161a")

var number := 0
var lit := 0 # The storey with the lit window, in the picture of the hotel.


func _draw() -> void:
	match number:
		0: _skyline()
		1: _moon()
		2: _heron()
		3: _sunburst()
		4: _portrait()
		5: _liner()
		6: _hotel()
		7: _fans()
		8: _corridor()
		9: _airship()
		_: _telephone()
	# A thin line inside the edge ties them together.
	draw_rect(Rect2(16, 16, 608, 448), Color(GOLD, 0.9), false, 2.0)


func _sky(high: Color, low: Color, bands := 8, to := 480.0) -> void:
	for i: int in bands:
		draw_rect(Rect2(0, to * i / bands, 640, to / bands + 1.0), high.lerp(low, float(i) / (bands - 1)))


func _shape(points: Array[Vector2], color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _disc(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius, color, true, -1.0, true)


func _oval(at: Vector2, radii: Vector2, color: Color, turn := 0.0) -> void:
	draw_set_transform(at, turn, radii / 100.0)
	draw_circle(Vector2.ZERO, 100.0, color)
	draw_set_transform(Vector2.ZERO)


func _rays(from: Vector2, count: int, start: float, end: float, reach: float, color: Color) -> void:
	for i: int in count:
		var angle := lerpf(start, end, (i + 0.25) / count)
		var next := lerpf(start, end, (i + 0.75) / count)
		_shape([from, from + Vector2.from_angle(angle) * reach, from + Vector2.from_angle(next) * reach], color)


func _tower(x: float, base: float, wide: float, tall: float, color: Color, windows := Color.TRANSPARENT) -> void:
	draw_rect(Rect2(x - wide / 2.0, base - tall * 0.7, wide, tall * 0.7), color)
	draw_rect(Rect2(x - wide * 0.36, base - tall * 0.86, wide * 0.72, tall * 0.2), color)
	draw_rect(Rect2(x - wide * 0.2, base - tall * 0.95, wide * 0.4, tall * 0.12), color)
	_shape([Vector2(x - wide * 0.05, base - tall * 0.94), Vector2(x + wide * 0.05, base - tall * 0.94), Vector2(x, base - tall * 1.12)], color)
	if windows.a > 0.0:
		for row: int in int(tall * 0.62 / 16.0):
			for column: int in int(wide / 14.0):
				if (row * 7 + column * 5 + int(x)) % 6 < 2:
					draw_rect(Rect2(x - wide / 2.0 + 6 + column * 14, base - tall * 0.68 + row * 16, 5, 8), windows)


func _skyline() -> void:
	_sky(Color("#23303f"), Color("#c06a3c"), 10)
	_rays(Vector2(320, 400), 14, PI, TAU, 700.0, Color(1, 0.8, 0.5, 0.09))
	_disc(Vector2(320, 380), 92, Color("#e8b868"))
	for i: int in 9:
		_tower(20 + i * 76, 480, 66, 210 + 60 * sin(i * 2.3), Color("#4a3a44"))
	for i: int in 7:
		_tower(-10 + i * 112, 490, 84, 250 + 110 * sin(i * 1.7 + 0.8), INK, Color("#e8c070"))


func _moon() -> void:
	_sky(NIGHT, DUSK, 7, 330)
	_disc(Vector2(420, 150), 96, Color(CREAM, 0.12))
	_disc(Vector2(420, 150), 74, CREAM)
	draw_rect(Rect2(0, 320, 640, 160), SEA)
	for i: int in 13:
		var wide := 90.0 + 50.0 * sin(i * 2.1) + i * 5.0
		draw_rect(Rect2(420 - wide / 2.0 + 12.0 * sin(i * 1.3), 330 + i * 11, wide, 4), Color(CREAM, 0.85 - i * 0.045))
	_shape([Vector2(0, 320), Vector2(0, 250), Vector2(90, 214), Vector2(170, 268), Vector2(250, 320)], INK)
	# A small boat with nobody in it.
	_shape([Vector2(196, 396), Vector2(284, 396), Vector2(268, 414), Vector2(212, 414)], INK)
	draw_line(Vector2(240, 396), Vector2(240, 340), INK, 3.0, true)


func _heron() -> void:
	_sky(Color("#d8c48c"), Color("#7f9a80"), 6)
	_disc(Vector2(190, 170), 84, Color("#c8603a"))
	for i: int in 16:
		var x := 420.0 + i * 15.0
		draw_arc(Vector2(x + 60, 480), 60 + 200 + 50 * sin(i * 1.9), PI, PI + 0.6, 16, GREEN, 5.0, true)
	draw_rect(Rect2(0, 410, 640, 70), Color("#2d5a58"))
	for i: int in 5:
		draw_line(Vector2(240 - i * 16, 424 + i * 11), Vector2(420 + i * 20, 424 + i * 11), Color(CREAM, 0.4), 2.0)
	draw_line(Vector2(330, 290), Vector2(326, 432), INK, 5.0, true)
	draw_line(Vector2(344, 290), Vector2(368, 350), INK, 5.0, true)
	draw_line(Vector2(368, 350), Vector2(340, 372), INK, 5.0, true)
	_shape([Vector2(300, 240), Vector2(360, 222), Vector2(420, 262), Vector2(470, 318), Vector2(400, 306), Vector2(340, 304), Vector2(306, 280)], Color("#e9e4d2"))
	_shape([Vector2(350, 244), Vector2(420, 262), Vector2(482, 330), Vector2(404, 300)], Color("#5b7480"))
	var neck := PackedVector2Array()
	for i: int in 25:
		var t := i / 24.0
		neck.append(Vector2(316 - 34 * sin(t * PI * 1.5), 262 - t * 140))
	draw_polyline(neck, Color("#e9e4d2"), 19.0, true)
	_oval(Vector2(344, 118), Vector2(28, 15), Color("#e9e4d2"))
	_shape([Vector2(326, 106), Vector2(362, 108), Vector2(290, 96)], INK)
	_shape([Vector2(364, 112), Vector2(366, 124), Vector2(446, 126)], GOLD)
	_disc(Vector2(352, 114), 3.0, INK)


func _sunburst() -> void:
	draw_rect(Rect2(0, 0, 640, 480), GREEN)
	_rays(Vector2(320, 430), 17, PI, TAU, 800.0, GOLD)
	for i: int in 5:
		_disc(Vector2(320, 430), 210 - i * 36, [WINE, CREAM, RUST, GOLD, CREAM][i])
	draw_rect(Rect2(0, 430, 640, 50), INK)
	for i: int in 3:
		draw_rect(Rect2(0, 438 + i * 12, 640, 3), GOLD)


## Somebody looking out of a tall window, seen from behind.
func _portrait() -> void:
	draw_rect(Rect2(0, 0, 640, 480), Color("#3a2620"))
	draw_rect(Rect2(170, 30, 300, 420), Color("#6d8a94"))
	_rays(Vector2(320, 460), 11, PI, TAU, 420.0, Color(1, 1, 0.9, 0.06))
	for i: int in 5:
		_tower(190 + i * 66, 450, 48, 130 + 50 * sin(i * 2.6), Color("#40606c"))
	draw_rect(Rect2(170, 30, 300, 420), GOLD, false, 6.0)
	draw_line(Vector2(320, 30), Vector2(320, 450), GOLD, 4.0)
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			draw_rect(Rect2(320 + side * (176 + i * 24) - 12, 20, 22, 460), WINE.darkened(0.12 * (i % 2)))
	var gown: Array[Vector2] = [Vector2(296, 196), Vector2(344, 196), Vector2(392, 226), Vector2(386, 330), Vector2(402, 480), Vector2(238, 480), Vector2(254, 330), Vector2(248, 226)]
	_shape(gown, INK)
	_shape([Vector2(300, 200), Vector2(340, 200), Vector2(320, 318)], Color("#d8b08c")) # The open back of the gown.
	draw_rect(Rect2(309, 168, 22, 36), Color("#d8b08c"))
	_oval(Vector2(320, 142), Vector2(35, 42), Color("#2a1710"))
	for i: int in 4:
		draw_arc(Vector2(320, 132 + i * 12), 30, 0.4, PI - 0.4, 14, Color("#5a3522"), 3.0, true)
	for i: int in 9:
		_disc(Vector2(304 + i * 4, 186 + sin(i / 8.0 * PI) * 9.0), 2.6, CREAM)


func _liner() -> void:
	_sky(Color("#e2c892"), Color("#c87a4c"), 7, 400)
	_rays(Vector2(320, 390), 12, PI, TAU, 640.0, Color(1, 0.95, 0.75, 0.14))
	_shape([Vector2(320, 90), Vector2(356, 110), Vector2(420, 430), Vector2(220, 430), Vector2(284, 110)], INK) # The bow, head on.
	_shape([Vector2(320, 90), Vector2(356, 110), Vector2(420, 430), Vector2(320, 430)], Color("#24323a"))
	_shape([Vector2(230, 398), Vector2(410, 398), Vector2(420, 432), Vector2(220, 432)], RUST)
	for i: int in 3:
		draw_rect(Rect2(270 + i * 8, 92 - i * 16, 100 - i * 16, 18), CREAM)
		for j: int in 7 - i:
			draw_rect(Rect2(278 + i * 8 + j * 12, 97 - i * 16, 6, 6), INK)
	for x: float in [300.0, 324.0]:
		draw_rect(Rect2(x, 22, 17, 40), RUST)
		draw_rect(Rect2(x, 22, 17, 9), INK)
	draw_line(Vector2(320, 100), Vector2(320, 420), GOLD, 2.0, true)
	draw_rect(Rect2(0, 424, 640, 56), SEA)
	for side: float in [-1.0, 1.0]:
		_shape([Vector2(320, 418), Vector2(320 + side * 150, 440), Vector2(320 + side * 60, 446), Vector2(320, 440)], CREAM)
		for i: int in 3:
			draw_line(Vector2(320 + side * 130, 452 + i * 8), Vector2(320 + side * (260 - i * 30), 452 + i * 8), Color(CREAM, 0.5), 2.0)
	for i: int in 3:
		draw_arc(Vector2(120 + i * 40, 130 + i * 16), 14, PI + 0.3, TAU - 0.3, 8, INK, 2.5, true)
		draw_arc(Vector2(146 + i * 40, 130 + i * 16), 14, PI + 0.3, TAU - 0.3, 8, INK, 2.5, true)


func _hotel() -> void:
	_sky(Color("#0f1a26"), Color("#33525e"), 9)
	_disc(Vector2(120, 110), 30, Color(CREAM, 0.8))
	_disc(Vector2(132, 102), 27, Color("#13202c"))
	for i: int in 6:
		_tower(20 + i * 122, 480, 80, 180 + 60 * sin(i * 2.9), Color("#1c2f3a"))
	var stone := Color("#0a0f13")
	draw_rect(Rect2(220, 60, 200, 420), stone)
	draw_rect(Rect2(246, 36, 148, 30), stone)
	draw_rect(Rect2(280, 18, 80, 24), stone)
	for x: float in [222.0, 416.0]:
		draw_rect(Rect2(x, 60, 3, 420), Color(GOLD, 0.6))
	for row: int in 14:
		for column: int in 7:
			draw_rect(Rect2(236 + column * 25, 78 + row * 27, 15, 18), Color("#182630"))
	# Four storeys near the top belong to the hotel. One window in them is lit.
	for i: int in 2:
		draw_rect(Rect2(226, 153.5 + i * 108, 188, 2), Color(GOLD, 0.7))
	var at := Vector2(236 + [4, 1, 5, 2][lit] * 25, 78 + (6 - lit) * 27)
	draw_rect(Rect2(at - Vector2(5, 5), Vector2(25, 28)), Color(1, 0.8, 0.4, 0.25))
	draw_rect(Rect2(at, Vector2(15, 18)), Color("#ffdc8c"))
	draw_rect(Rect2(at + Vector2(6, 7), Vector2(4, 11)), Color("#4a3018")) # Somebody at it.


func _fans() -> void:
	draw_rect(Rect2(0, 0, 640, 480), WINE)
	for row: int in 7:
		for column: int in 7:
			var at := Vector2(column * 128 - (64 if row % 2 == 0 else 0), 64 + row * 74)
			for i: int in 5:
				_disc(at, 66 - i * 13, [GOLD, GREEN, CREAM, GREEN, GOLD][i])


## A long hall with one door open.
func _corridor() -> void:
	draw_rect(Rect2(0, 0, 640, 480), Color("#1c3a30"))
	_shape([Vector2(0, 480), Vector2(640, 480), Vector2(356, 262), Vector2(284, 262)], WINE)
	_shape([Vector2(0, 0), Vector2(640, 0), Vector2(356, 208), Vector2(284, 208)], Color("#d8c496"))
	draw_rect(Rect2(284, 208, 72, 54), Color("#0e1c18"))
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			var near := 320.0 / pow(1.55, i)
			var far := near * 0.8
			var high := 0.42
			var warm := side > 0.0 and i == 2
			var door: Array[Vector2] = [Vector2(320 + side * near, 235 + near * 0.755), Vector2(320 + side * far, 235 + far * 0.755), Vector2(320 + side * far, 235 - far * high), Vector2(320 + side * near, 235 - near * high)]
			_shape(door, Color("#ffd890") if warm else Color("#4a2416"))
			if warm:
				_shape([door[0], door[1], Vector2(290, door[1].y), Vector2(240, door[0].y)], Color(1, 0.8, 0.45, 0.5))
	draw_rect(Rect2(308, 222, 24, 40), Color("#c9a050"))
	draw_line(Vector2(320, 222), Vector2(320, 262), INK, 1.5)


func _airship() -> void:
	_sky(Color("#3a6670"), Color("#dcb878"), 8)
	for i: int in 4:
		_oval(Vector2(120 + i * 150, 330 + 30 * sin(i * 2.0)), Vector2(120, 26), Color(CREAM, 0.45))
	_shape([Vector2(470, 150), Vector2(566, 96), Vector2(552, 176), Vector2(566, 262), Vector2(470, 206)], RUST)
	_oval(Vector2(320, 178), Vector2(226, 64), Color("#c9bfa4"))
	_oval(Vector2(312, 164), Vector2(200, 40), CREAM)
	for i: int in 5:
		draw_arc(Vector2(320, 178 - 520 + i * 6), 500 + i * 28, PI / 2.0 - 0.4, PI / 2.0 + 0.4, 20, Color(INK, 0.25), 2.0, true)
	draw_rect(Rect2(250, 236, 100, 20), INK)
	for i: int in 6:
		draw_rect(Rect2(258 + i * 15, 241, 8, 8), Color("#ffdc8c"))
	for i: int in 9:
		_tower(10 + i * 78, 500, 52, 90 + 40 * sin(i * 2.2), INK)


func _telephone() -> void:
	draw_rect(Rect2(0, 0, 640, 480), RUST)
	_rays(Vector2(320, 250), 24, 0.0, TAU, 600.0, Color("#8c3c22"))
	draw_rect(Rect2(0, 380, 640, 100), INK)
	draw_rect(Rect2(0, 380, 640, 5), GOLD)
	_shape([Vector2(230, 380), Vector2(410, 380), Vector2(380, 280), Vector2(350, 250), Vector2(290, 250), Vector2(260, 280)], INK)
	_disc(Vector2(320, 322), 42, GOLD)
	_disc(Vector2(320, 322), 34, INK)
	for i: int in 10:
		_disc(Vector2(320, 322) + Vector2.from_angle(i * 0.55 - 0.6) * 25.0, 5.0, CREAM)
	# The handset lies beside it, off the hook.
	var cord := PackedVector2Array()
	for i: int in 40:
		cord.append(Vector2(400 + i * 2.4, 362 + 14 * sin(i * 0.9)))
	draw_polyline(cord, GOLD, 3.0, true)
	draw_line(Vector2(470, 360), Vector2(560, 360), INK, 15.0, true)
	for x: float in [468.0, 562.0]:
		_disc(Vector2(x, 366), 19, INK)
		draw_arc(Vector2(x, 366), 19, 0, TAU, 20, GOLD, 2.0, true)
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(320 + side * 30 - 6, 224, 12, 30), INK)
