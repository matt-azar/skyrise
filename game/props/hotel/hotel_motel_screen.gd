class_name HotelMotelScreen
extends Control
## The picture on the television in room 2508, drawn by hand for each channel.

const NONE := 0
const CARD := 1
const WEATHER := 2
const ROAD := 3
const HALL := 4

var channel := NONE
var time := 0.0
var hall: Texture2D


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	match channel:
		CARD:
			_draw_card()
		WEATHER:
			_draw_weather()
		ROAD:
			_draw_road()
		HALL:
			if hall != null:
				draw_texture_rect(hall, Rect2(Vector2.ZERO, size), false)
			_say("HALL", Vector2(14, 26), 18, Color.WHITE)
			_say("LIVE", Vector2(206, 26), 18, Color(1, 1, 1, 0.4 + 0.6 * float(fmod(time, 1.6) < 1.1)))


func _say(text: String, at: Vector2, tall: int, color: Color, font := "sign") -> void:
	draw_string(Lettering.font(font), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)


func _draw_card() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.38, 0.4, 0.42))
	for i: int in 9:
		draw_line(Vector2(i * 32, 0), Vector2(i * 32, 192), Color(0.75, 0.75, 0.75), 1.0)
		draw_line(Vector2(0, i * 24), Vector2(256, i * 24), Color(0.75, 0.75, 0.75), 1.0)
	draw_circle(Vector2(128, 96), 84, Color(0.85, 0.85, 0.8))
	var bars: Array[Color] = [Color(0.8, 0.78, 0.2), Color(0.2, 0.74, 0.74), Color(0.2, 0.7, 0.24), Color(0.74, 0.22, 0.68), Color(0.76, 0.2, 0.16), Color(0.16, 0.2, 0.7)]
	for i: int in 6:
		draw_rect(Rect2(56 + i * 24, 58, 24, 42), bars[i])
	for i: int in 6:
		draw_rect(Rect2(56 + i * 24, 100, 24, 16), Color.from_hsv(0, 0, i / 5.0))
	# A rising sun, and its name.
	for i: int in 9:
		var way := Vector2.from_angle(PI + PI * i / 8.0)
		draw_line(Vector2(128, 54) + way * 16, Vector2(128, 54) + way * 30, Color(0.1, 0.1, 0.1), 3.0)
	draw_circle(Vector2(128, 54), 12, Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(110, 54, 36, 14), Color(0.85, 0.85, 0.8))
	draw_rect(Rect2(56, 58, 144, 10), bars[0])
	for i: int in 6:
		draw_rect(Rect2(56 + i * 24, 58, 24, 42), bars[i])
	_say("CHANNEL 6", Vector2(88, 138), 18, Color(0.08, 0.08, 0.08))
	_say("GOOD MORNING", Vector2(88, 156), 13, Color(0.08, 0.08, 0.08))


func _draw_weather() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.28, 0.42))
	var land := PackedVector2Array([Vector2(28, 40), Vector2(120, 34), Vector2(190, 48), Vector2(232, 40), Vector2(222, 84), Vector2(236, 120), Vector2(180, 150), Vector2(96, 146), Vector2(40, 152), Vector2(20, 96)])
	draw_colored_polygon(land, Color(0.72, 0.62, 0.36))
	draw_polyline(land, Color(0.95, 0.9, 0.7), 2.0)
	for line: Array in [[Vector2(100, 35), Vector2(92, 147)], [Vector2(20, 96), Vector2(228, 92)], [Vector2(168, 44), Vector2(176, 150)]]:
		draw_line(line[0], line[1], Color(0.55, 0.45, 0.25), 1.0)
	for at: Vector2 in [Vector2(60, 66), Vector2(132, 62), Vector2(58, 122), Vector2(134, 120)]:
		draw_circle(at, 9, Color(1.0, 0.75, 0.2))
		for i: int in 8:
			var way := Vector2.from_angle(TAU * i / 8.0 + time * 0.4)
			draw_line(at + way * 11, at + way * 15, Color(1.0, 0.75, 0.2), 2.0)
		_say("68", at + Vector2(14, 7), 15, Color.WHITE)
	# The city, where it is something else.
	draw_circle(Vector2(202, 72), 22, Color(0.16, 0.18, 0.32))
	draw_rect(Rect2(190, 70, 7, 16), Color(0.05, 0.06, 0.12))
	draw_rect(Rect2(199, 62, 6, 24), Color(0.05, 0.06, 0.12))
	draw_rect(Rect2(207, 74, 8, 12), Color(0.05, 0.06, 0.12))
	_say("DUSK", Vector2(186, 106), 14, Color(0.85, 0.88, 1.0))
	draw_rect(Rect2(0, 160, 256, 32), Color(0.75, 0.28, 0.1))
	_say("6:10 AM    TODAY: THE SAME", Vector2(16, 181), 15, Color.WHITE)


## A road at first light that never gets anywhere.
func _draw_road() -> void:
	var horizon := 84.0
	for i: int in 14:
		draw_rect(Rect2(0, i * 6, 256, 7), Color(0.16, 0.2, 0.36).lerp(Color(0.95, 0.6, 0.34), pow(i / 13.0, 1.6)))
	draw_circle(Vector2(128 + sin(time * 0.07) * 26, horizon - 4), 11, Color(1.0, 0.86, 0.56))
	draw_rect(Rect2(0, horizon, 256, 108), Color(0.24, 0.17, 0.12))
	var bend := sin(time * 0.13) * 40.0
	var foot := PackedVector2Array([Vector2(126 + bend * 0.3, horizon), Vector2(130 + bend * 0.3, horizon), Vector2(270, 192), Vector2(-14, 192)])
	draw_colored_polygon(foot, Color(0.13, 0.12, 0.13))
	var run := time * 9.0
	for i: int in 14:
		var far := i * 5.0 - fmod(run, 5.0) + 1.6
		var near := far + 2.2
		var a := horizon + 150.0 / near
		var b := horizon + 150.0 / far
		if b > horizon + 2:
			var x := 128.0 + bend * 0.3 * (1.0 - (a - horizon) / 108.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 9.0 / near, a), Vector2(x + 9.0 / near, a), Vector2(x + 9.0 / far, minf(b, 192)), Vector2(x - 9.0 / far, minf(b, 192))]), Color(0.85, 0.65, 0.25))
	for i: int in range(9, -1, -1):
		var far := i * 11.0 - fmod(run, 11.0) + 2.0
		var x := 128.0 + bend * 0.3 + 330.0 / far
		var foot_y := horizon + 160.0 / far
		var tall := 420.0 / far
		draw_line(Vector2(x, foot_y), Vector2(x, foot_y - tall), Color(0.05, 0.04, 0.05), maxf(12.0 / far, 1.0))
		draw_line(Vector2(x - tall * 0.12, foot_y - tall * 0.93), Vector2(x + tall * 0.12, foot_y - tall * 0.93), Color(0.05, 0.04, 0.05), maxf(8.0 / far, 1.0))
	# The same sign comes round again.
	var sign_far := 130.0 - fmod(run, 165.0)
	if sign_far > 2.4:
		var scale_now := 60.0 / sign_far
		var at := Vector2(128.0 + bend * 0.3 - 430.0 / sign_far, horizon - 130.0 / sign_far)
		draw_line(at, Vector2(at.x, horizon + 160.0 / sign_far), Color(0.05, 0.04, 0.05), maxf(scale_now, 1.0))
		draw_rect(Rect2(at - Vector2(2.6, 1.6) * scale_now, Vector2(5.2, 2.6) * scale_now), Color(0.9, 0.42, 0.15))
		if scale_now > 3.0:
			_say("SUNUP", at + Vector2(-2.1, 0.2) * scale_now, int(1.6 * scale_now), Color(1, 0.94, 0.8))
	draw_rect(Rect2(0, 178, 256, 14), Color(0.03, 0.03, 0.03))
