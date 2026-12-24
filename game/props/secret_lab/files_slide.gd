class_name LabFilesSlide
extends Control
## The colonel's eleven slides, in the colors of old slide film.

const COUNT := 11
const SKY := Color("3f6f9a")
const DUSK := Color("1d2a4a")
const WHEAT := Color("c99a48")

var number := 0


func _init() -> void:
	size = LabFilesFilm.SIZE


func show_slide(to: int) -> void:
	number = to
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if number >= COUNT - 1:
		draw_rect(Rect2(Vector2.ZERO, size), Color("fff6e2"))
		return
	call("_slide_%d" % (number + 1))
	draw_set_transform(Vector2.ZERO)
	for i: int in 5: # The rounded corners and soft edge of a card mount
		draw_rect(Rect2(Vector2.ONE * i, size - Vector2.ONE * 2 * i), Color(0, 0, 0, 0.5 - i * 0.1), false, 2)


func _sky(top: Color, low: Color, ground := 330.0) -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(640, 0), Vector2(640, ground), Vector2(0, ground)]), PackedColorArray([top, top, low, low]))


func _field(ground: float, color: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, ground), Vector2(640, ground), Vector2(640, 480), Vector2(0, 480)]), PackedColorArray([color, color, color.darkened(0.45), color.darkened(0.45)]))
	for i: int in 90:
		var x := fmod(i * 97.3, 660.0) - 10
		var y := ground + 8 + fmod(i * 41.7, 150.0)
		draw_line(Vector2(x, y), Vector2(x + 5, y - 6 - (y - ground) * 0.12), color.lightened(0.15 if i % 2 else -0.2), 2)


func _soft(at: Vector2, r: float, color: Color) -> void:
	for i: int in 6:
		draw_circle(at, r * (1.0 - i * 0.15), Color(color, 0.22))
	draw_circle(at, r * 0.25, Color.WHITE)


func _slide_1() -> void:
	_sky(DUSK, Color("a8644a"))
	_field(330, Color("3a3a2c"))
	for i: int in 9:
		_soft(Vector2(90 + i * 52, 150 + absf(i - 4) * 17), 13, Color("ffe9b0"))
	draw_rect(Rect2(470, 268, 44, 64), Color("1c1614"))
	draw_colored_polygon(PackedVector2Array([Vector2(462, 270), Vector2(492, 240), Vector2(522, 270)]), Color("1c1614"))


func _slide_2() -> void:
	_sky(SKY, Color("d9dfd2"))
	_field(330, Color("7a8a4a"))
	draw_circle(Vector2(560, 60), 40, Color("fff8d8"))
	for i: int in 5:
		draw_circle(Vector2(560, 60).lerp(Vector2(130, 330), 0.2 + i * 0.18), [14, 30, 18, 46, 24][i], Color([Color("e98a5a"), Color("8ad0a0"), Color("d0d070"), Color("7aa0e0"), Color("e0a0c0")][i], 0.4))


func _slide_3() -> void:
	_sky(Color("5a88a8"), Color("e8dcc0"))
	_field(350, Color("6a7a40"))
	var at := Vector2(360, 130)
	draw_set_transform(at, -0.22, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 58, Color("6a7076"))
	draw_circle(Vector2(0, -8), 50, Color("c8ced2"))
	draw_circle(Vector2(0, -16), 22, Color("8a9298"))
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(96, 316), 11, Color("d9a880")) # The boy, following through
	draw_line(Vector2(96, 326), Vector2(100, 364), Color("8a3a2a"), 14)
	draw_line(Vector2(100, 334), Vector2(134, 312), Color("8a3a2a"), 7)
	draw_line(Vector2(98, 364), Vector2(88, 394), Color("2a3a5a"), 7)
	draw_line(Vector2(102, 364), Vector2(116, 392), Color("2a3a5a"), 7)


func _slide_4() -> void:
	_sky(Color("0c1430"), Color("54466a"))
	_field(360, Color("14161c"))
	_soft(Vector2(400, 170), 20, Color("fff2d0"))
	draw_line(Vector2(376, 170), Vector2(424, 170), Color(1, 1, 1, 0.6), 1.5)
	draw_line(Vector2(400, 146), Vector2(400, 194), Color(1, 1, 1, 0.6), 1.5)
	draw_string(Lettering.font("hand"), Vector2(430, 140), "her again", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("ffd0c0"))


func _slide_5() -> void:
	draw_set_transform(size, PI)
	_sky(Color("7aa0b8"), Color("e6e0cc"))
	_field(330, Color("8a9a56"))
	draw_line(Vector2(150, 334), Vector2(150, 214), Color("3a2a1c"), 12)
	for p: Vector2 in [Vector2(150, 190), Vector2(116, 214), Vector2(188, 212), Vector2(150, 160)]:
		draw_circle(p, 38, Color("4a6a34"))
	draw_colored_polygon(PackedVector2Array([Vector2(430, 120), Vector2(520, 104), Vector2(560, 116), Vector2(520, 130), Vector2(450, 134)]), Color("4a4a50")) # Standing on nothing
	draw_circle(Vector2(492, 88), 9, Color("2a2a30"))
	draw_line(Vector2(492, 96), Vector2(492, 118), Color("2a2a30"), 9)


func _slide_6() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("8a6a44"))
	for i: int in 6:
		draw_rect(Rect2(0, i * 82, 640, 78), Color("9a7850") if i % 2 else Color("8f6e48"))
	var body := PackedVector2Array()
	for i: int in 30:
		var a := TAU * i / 30.0
		body.append(Vector2(300 + cos(a) * 190, 240 + sin(a) * 58 * (1.0 + 0.2 * cos(a))))
	draw_colored_polygon(body, Color("7c8a5a"))
	draw_colored_polygon(PackedVector2Array([Vector2(125, 240), Vector2(56, 186), Vector2(74, 240), Vector2(56, 296)]), Color("6a7448"))
	for i: int in 26:
		draw_circle(Vector2(150 + fmod(i * 53.0, 280), 212 + fmod(i * 17.0, 44)), 4, Color("3a3a24"))
	draw_circle(Vector2(442, 230), 8, Color("f0e2a0"))
	draw_circle(Vector2(442, 230), 4, Color.BLACK)
	draw_line(Vector2(110, 340), Vector2(490, 340), Color("e8dca8"), 14)
	for i: int in 20:
		draw_line(Vector2(110 + i * 20, 334), Vector2(110 + i * 20, 342), Color("2a2016"), 2)
	draw_string(Lettering.font("typed"), Vector2(500, 350), "19 in.", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("f4ecd0"))


func _slide_7() -> void:
	_sky(Color("c8b48a"), Color("f0d8a0"), 210)
	draw_polygon(PackedVector2Array([Vector2(0, 210), Vector2(640, 210), Vector2(640, 480), Vector2(0, 480)]), PackedColorArray([WHEAT, WHEAT, WHEAT.darkened(0.3), WHEAT.darkened(0.3)]))
	for i: int in 260: # Flat, all one way
		var p := Vector2(fmod(i * 97.3, 660.0) - 10, 218 + fmod(i * 41.7, 262.0))
		draw_line(p, p + Vector2(16 + (p.y - 210) * 0.06, 2), WHEAT.lightened(0.2) if i % 2 else WHEAT.darkened(0.25), 2)
	for i: int in 220: # And a ring still standing
		var a := i * 2.399
		var r := 0.72 + 0.28 * fmod(i * 0.618, 1.0)
		var foot := Vector2(320 + cos(a) * 200 * r, 340 + sin(a) * 74 * r)
		draw_line(foot, foot + Vector2(2, -40), Color("7a5a22") if i % 3 else Color("e0b860"), 3)


func _slide_8() -> void:
	_sky(Color("2a3450"), Color("c07a58"), 300)
	_field(300, Color("8a6a34"))
	var at := Vector2(330, 250)
	draw_set_transform(at, 0.0, Vector2(1, 0.24))
	draw_circle(Vector2(0, 40), 190, Color("4a4e58"))
	draw_circle(Vector2(0, -16), 186, Color("8e949c"))
	draw_circle(Vector2(-14, -50), 120, Color("b4bac0"))
	draw_set_transform(Vector2.ZERO)
	for x: float in [-110.0, 0.0, 110.0]:
		draw_line(at + Vector2(x * 0.8, 36), at + Vector2(x, 92), Color("5a5e66"), 6)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-18, 14), at + Vector2(18, 14), at + Vector2(34, 96), at + Vector2(-34, 96)]), Color("9aa0a8"))
	draw_rect(Rect2(at + Vector2(-17, -26), Vector2(34, 42)), Color("d8ccff"))
	for i: int in 5:
		draw_circle(at + Vector2(0, 0), 30.0 + i * 14.0, Color(0.74, 0.64, 1.0, 0.09))


func _slide_9() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("b3a88c"))
	draw_rect(Rect2(0, 402, 640, 78), Color("6a4a34"))
	draw_rect(Rect2(206, 84, 228, 320), Color("4a463c"))
	for k: int in 2:
		draw_rect(Rect2(220 + k * 101, 98, 99, 306), Color("9a9c98") if k else Color("a4a6a2"))
	draw_rect(Rect2(462, 236, 26, 44), Color("d8d2be"))
	draw_circle(Vector2(475, 258), 8, Color("ffb347"))
	draw_string(Lettering.font("sign"), Vector2(206, 68), "51", HORIZONTAL_ALIGNMENT_CENTER, 228, 40, Color("3a362c"))


## This room, from the back wall, with somebody in one of the chairs. Or a coat.
func _slide_10() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("6e6552"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 480), Vector2(110, 320), Vector2(530, 320), Vector2(640, 480)]), Color("948a72"))
	draw_rect(Rect2(110, 60, 420, 260), Color("a8a08a"))
	draw_rect(Rect2(216, 88, 208, 156), Color("f2ecd8"))
	draw_rect(Rect2(216, 88, 208, 156), Color.BLACK, false, 5)
	for row: int in 3:
		for i: int in 4:
			var u := 1.3 + row * 0.6
			var feet := Vector2(320 + [-1.95, -1.05, 1.05, 1.95][i] * (62 + row * 24), 340 + row * 52)
			if row == 1 and i == 2:
				draw_circle(feet + Vector2(0, -50) * u, 9.5 * u, Color("2c2622"))
				draw_colored_polygon(PackedVector2Array([feet + Vector2(-17, -16) * u, feet + Vector2(-15, -36) * u, feet + Vector2(0, -42) * u, feet + Vector2(15, -36) * u, feet + Vector2(17, -16) * u]), Color("3a332c"))
			for x: float in [-9.0, 9.0]:
				draw_line(feet + Vector2(x * 1.1, 0) * u, feet + Vector2(x * 0.92, -40) * u, Color("55503e"), 1.8 * u)
			draw_rect(Rect2(feet + Vector2(-9, -39) * u, Vector2(18, 9) * u), Color("a08e68"))
			draw_rect(Rect2(feet + Vector2(-10, -23) * u, Vector2(20, 4) * u), Color("a08e68"))
