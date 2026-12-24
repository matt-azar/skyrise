class_name WaitingFilm
extends Control
## "Waiting, and You", an instructional film. Flat shapes on colored paper, a
## little out of register, as cheap films were.

const CREAM := Color("ead9b4")
const RUST := Color("b5562a")
const TEAL := Color("2f6f6c")
const GOLD := Color("d9a441")
const DARK := Color("33251c")

var scene := 0
var time := 0.0


func _draw() -> void:
	var jitter := Vector2(sin(floorf(time * 9.0) * 12.9), cos(floorf(time * 9.0) * 7.7)) * 1.3
	draw_set_transform(jitter)
	match scene:
		0:
			_title()
		1:
			_everybody()
		2:
			_dennis()
		3:
			_carol()
		4:
			_list()
		5:
			_stand()
		_:
			_again()
	draw_set_transform(Vector2.ZERO)
	for i: int in 5: # Dust and a scratch, never in the same place twice.
		var seed_at := floorf(time * 11.0) * 3.1 + i * 17.0
		draw_circle(Vector2(fposmod(sin(seed_at) * 4371.0, size.x), fposmod(cos(seed_at) * 2713.0, size.y)), 1.6, Color(0.1, 0.07, 0.05, 0.5))
	if int(time * 3.0) % 5 == 0:
		draw_line(Vector2(size.x * 0.71, 0), Vector2(size.x * 0.712, size.y), Color(1, 1, 0.9, 0.25), 1.5)


func _paper(color: Color) -> void:
	draw_rect(Rect2(Vector2(-6, -6), size + Vector2(12, 12)), color)


func _text(words: String, y: float, points: int, color := DARK, font := "round") -> void:
	draw_string(Lettering.font(font), Vector2(0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, points, color)


func _title() -> void:
	_paper(RUST)
	for i: int in 9:
		draw_circle(Vector2(320, 300), 330.0 - i * 34.0 + 6.0 * sin(time * 1.4 + i), [GOLD, CREAM, TEAL][i % 3])
	draw_rect(Rect2(110, 190, 420, 130), CREAM)
	_text("WAITING,", 248, 62)
	_text("and You", 300, 44, RUST)


func _chair(at: Vector2, color: Color) -> void:
	draw_line(at + Vector2(0, -118), at + Vector2(8, -52), color, 12.0, true)
	draw_line(at + Vector2(8, -52), at + Vector2(66, -52), color, 12.0, true)
	draw_line(at + Vector2(36, -48), at + Vector2(36, 0), DARK, 5.0)
	draw_line(at + Vector2(14, 0), at + Vector2(58, 0), DARK, 5.0)


func _person(at: Vector2, shirt: Color, look := 0.0, hair := DARK) -> void:
	draw_line(at + Vector2(22, -62), at + Vector2(26, -130), shirt, 38.0, true)
	draw_line(at + Vector2(24, -62), at + Vector2(82, -62), TEAL if shirt != TEAL else DARK, 22.0, true)
	draw_line(at + Vector2(80, -60), at + Vector2(82, -6), TEAL if shirt != TEAL else DARK, 18.0, true)
	draw_line(at + Vector2(80, -4), at + Vector2(102, -4), DARK, 11.0, true)
	draw_line(at + Vector2(34, -116), at + Vector2(64, -76), shirt.darkened(0.15), 13.0, true)
	var head := at + Vector2(28, -176)
	draw_circle(head, 25, Color("d9a57c"), true, -1.0, true)
	draw_arc(head, 22, PI + 0.2, TAU + 0.4 + look, 20, hair, 12.0, true)
	draw_circle(head + Vector2(13 + look * 6.0, -2 - look * 8.0), 2.6, DARK)


func _everybody() -> void:
	_paper(TEAL)
	draw_circle(Vector2(480, 110), 46, GOLD, true, -1.0, true)
	for i: int in 5: # The sea, twice a day.
		var line := PackedVector2Array()
		for x: int in range(-10, 660, 14):
			line.append(Vector2(x, 330 + i * 32 + 12.0 * sin(x * 0.03 + time * 1.1 + i) - 26.0 * sin(time * 0.35)))
		draw_polyline(line, CREAM.darkened(i * 0.09), 9.0, true)
	var rise := clampf(time / 6.0, 0.0, 1.0) # And bread.
	draw_colored_polygon(PackedVector2Array([Vector2(110, 268), Vector2(100, 225 - 24 * rise), Vector2(130, 190 - 42 * rise), Vector2(200, 180 - 52 * rise), Vector2(270, 190 - 42 * rise), Vector2(300, 225 - 24 * rise), Vector2(290, 268)]), GOLD)
	draw_rect(Rect2(96, 262, 208, 14), RUST)


func _dennis() -> void:
	_paper(CREAM)
	draw_rect(Rect2(0, 392, 640, 100), GOLD.darkened(0.12))
	_chair(Vector2(250, 392), RUST)
	_person(Vector2(250, 392), GOLD)
	_text("DENNIS", 60, 46, TEAL)
	draw_line(Vector2(430, 300), Vector2(348, 385), RUST, 4.0, true)
	_text("            feet", 292, 28, RUST)
	for i: int in 8: # His eyes are on nothing in particular.
		if i < int(time * 2.0) % 12:
			draw_circle(Vector2(320 + i * 24, 214), 3.5, TEAL)


func _carol() -> void:
	_paper(GOLD)
	draw_rect(Rect2(0, 392, 640, 100), RUST)
	_chair(Vector2(150, 392), TEAL)
	_person(Vector2(150, 392), RUST, 0.6, Color("6a3a1c"))
	_text("CAROL", 60, 46, DARK)
	var lean := 0.0 if time < 3.5 else minf((time - 3.5) * 26.0, 70.0) # The clock doesn't care for it.
	var middle := Vector2(470 + lean, 150 + 3.0 * sin(time * 30.0) * float(time > 3.5))
	draw_circle(middle, 62, DARK, true, -1.0, true)
	draw_circle(middle, 53, CREAM, true, -1.0, true)
	draw_line(middle, middle + Vector2.from_angle(-PI / 2 + time * 0.1) * 42, DARK, 5.0, true)
	draw_line(middle, middle + Vector2.from_angle(0.3) * 28, DARK, 7.0, true)


func _list() -> void:
	_paper(RUST)
	draw_rect(Rect2(170, -20, 300, 540), CREAM)
	var scroll := time * 70.0
	for i: int in 26:
		var y := 520.0 - scroll + i * 38.0
		if y < -20 or y > 520:
			continue
		draw_string(Lettering.font("typed"), Vector2(196, y), "%02d" % (12 + i), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, DARK)
		if i == 19: # And you are on it.
			draw_rect(Rect2(236, y - 22, 180, 28), GOLD)
			draw_string(Lettering.font("typed"), Vector2(244, y), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, DARK)
		else:
			draw_rect(Rect2(244, y - 13, 90 + 70 * absf(sin(i * 2.7)), 9), Color(DARK, 0.55))


func _stand() -> void:
	_paper(TEAL)
	draw_rect(Rect2(0, 392, 640, 100), DARK)
	_chair(Vector2(180, 392), GOLD)
	var gone := clampf((time - 2.0) / 5.0, 0.0, 1.0)
	var at := Vector2(270 + gone * 420.0, 392)
	var stride := sin(time * 7.0) * 26.0 * float(gone > 0.0 and gone < 1.0)
	draw_line(at + Vector2(0, -100), at + Vector2(stride, -4), CREAM, 17.0, true)
	draw_line(at + Vector2(0, -100), at + Vector2(-stride, -4), CREAM.darkened(0.12), 17.0, true)
	draw_line(at + Vector2(0, -104), at + Vector2(3, -180), RUST, 40.0, true)
	draw_circle(at + Vector2(5, -226), 25, Color("d9a57c"), true, -1.0, true)
	draw_circle(Vector2(206, 334), 9.0, RUST) # What was left: something small, on the seat.


func _again() -> void:
	_paper(CREAM)
	for i: int in 6:
		_chair(Vector2(60 + i * 92, 330), [RUST, TEAL, GOLD][i % 3])
	_text("THE END", 120, 60, DARK)
	_text("(for now)", 166, 32, RUST)
