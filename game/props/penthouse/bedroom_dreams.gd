class_name PenthouseDream
extends Control
## The dreams of the penthouse's beds: brass lines on black, each a few seconds.

const BRASS := Color("c89a52")
const DIM := Color("5c4826")
const CREAM := Color("efe0b8")
const RUST := Color("9a4a30")
const GREEN := Color("23473d")
const NIGHT := Color("0c1012")

const WORDS: Array[String] = [
	"You count them as they go out. You are very good at counting.",
	"The elevator passes your floor. It is polite about it.",
	"Somebody has pulled out your chair.",
	"Down the stairs, and down the stairs, and you are upstairs.",
	"The park has filled with water. All the boats have their lamps on.",
	"Through the telescope: one window, one bed, and you, asleep.",
	"It has been twenty to ten for a long while. You are not late.",
	"Someone comes home. You hear the coat, the hat, the keys. Then the quiet, being kept.",
]

var number := 0
var time := 0.0


func _init(dream: int) -> void:
	number = posmod(dream, WORDS.size())
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	# Drawn on a space 1600 wide and 900 high, whatever the window is.
	var fit := minf(size.x / 1600.0, size.y / 900.0)
	# A little high, to leave room for the words.
	draw_set_transform(Vector2(size.x / 2.0, size.y * 0.42), 0.0, Vector2.ONE * fit * 0.84)
	match number:
		0: _windows()
		1: _elevator()
		2: _chair()
		3: _stairs()
		4: _water()
		5: _telescope()
		6: _clock()
		7: _doorway()


func _windows() -> void:
	const LAST := 59
	for i: int in 17 * 7:
		var at := Vector2((i % 17 - 8) * 66 - 11, (i / 17 - 4) * 74 - 10)
		var ends := 0.6 + fposmod(i * 0.618034, 1.0) * 6.0
		var glow := 1.0 if i == LAST else clampf((ends - time) * 5.0, 0.0, 1.0)
		draw_rect(Rect2(at, Vector2(22, 32)), DIM.lerp(NIGHT, 0.7).lerp(CREAM, glow))


func _elevator() -> void:
	var center := Vector2(0, 170)
	draw_arc(center, 380, PI, TAU, 64, BRASS, 6, true)
	draw_arc(center, 300, PI, TAU, 64, DIM, 3, true)
	for i: int in 11:
		var way := Vector2.from_angle(PI + PI * i / 10.0)
		draw_line(center + way * 300, center + way * (380 if i % 5 == 0 else 345), BRASS, 4, true)
		_say(center + way * 430, str(76 + i), 44, CREAM if i == 4 else DIM)
	var turn := PI * (0.05 + 0.09 * time + 0.004 * sin(time * 9.0))
	var needle := Vector2.from_angle(PI + minf(turn, PI * 0.97))
	draw_line(center, center + needle * 330, RUST, 12, true)
	draw_circle(center, 34, BRASS)
	draw_circle(center, 22, NIGHT)


func _chair() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-120, -420), Vector2(120, -420), Vector2(560, 260), Vector2(-560, 260)]), Color(BRASS, 0.07))
	var slide := smoothstep(2.0, 6.0, time) * 90.0
	for side: float in [-1.0, 1.0]:
		var x := side * 330.0 + (slide if side > 0.0 else 0.0)
		draw_circle(Vector2(x, -60), 92, GREEN)
		draw_rect(Rect2(x - 92, -60, 184, 250), GREEN)
		draw_arc(Vector2(x, -60), 92, PI, TAU, 32, BRASS, 5, true)
		for foot: float in [-80.0, 80.0]:
			draw_line(Vector2(x + foot, 190), Vector2(x + foot, 300), BRASS, 9)
	draw_rect(Rect2(-250, 60, 500, 22), CREAM)
	draw_rect(Rect2(-24, 82, 48, 200), DIM)
	draw_rect(Rect2(-90, 278, 180, 20), DIM)
	for i: int in 3:
		var x := (i - 1) * 44.0
		draw_rect(Rect2(x - 6, 60 - 100 + 24 * absi(i - 1), 12, 100 - 24 * absi(i - 1)), CREAM)
		draw_circle(Vector2(x, 44 - 100 + 24 * absi(i - 1)), 10 + 2 * sin(time * 9 + i * 2), BRASS)


func _stairs() -> void:
	# Steps that run toward you and never stop arriving.
	for i: int in range(14, 0, -1):
		var depth := (i - fposmod(time * 0.9, 1.0)) * 0.34
		var near := 1.0 / maxf(depth, 0.06)
		if near > 9.0:
			continue
		var wide := 190.0 * near
		var y := -210.0 + 74.0 * near
		var shade := clampf(1.25 - depth * 0.26, 0.0, 1.0)
		draw_rect(Rect2(-wide, y, wide * 2.0, 42.0 * near), GREEN.lerp(NIGHT, 1.0 - shade * 0.7))
		draw_line(Vector2(-wide, y), Vector2(wide, y), BRASS.lerp(NIGHT, 1.0 - shade), 1.5 + near, true)
	draw_rect(Rect2(-22, -262, 44, 70), CREAM)


func _water() -> void:
	draw_circle(Vector2(330, -250), 70, CREAM)
	for row: int in 8:
		var y := -60.0 + row * 66.0
		var step := 120.0 + row * 18.0
		var drift := sin(time * 0.5 + row * 1.3) * 30.0
		for i: int in range(-8, 9):
			var x := i * step + drift + (step / 2.0 if row % 2 else 0.0)
			for ring: int in 3:
				draw_arc(Vector2(x, y + step * 0.5), step * (0.5 - ring * 0.13), PI, TAU, 18, BRASS.lerp(NIGHT, 0.35 + ring * 0.2), 3, true)
		if row in [1, 3, 5]:
			var at := Vector2([-420, 180, -120][row / 2] + time * 14.0, y + 10.0 + sin(time * 1.4 + row) * 8.0)
			var large := 0.8 + row * 0.18
			draw_colored_polygon(PackedVector2Array([at + Vector2(-70, 0) * large, at + Vector2(70, 0) * large, at + Vector2(44, 28) * large, at + Vector2(-44, 28) * large]), RUST)
			draw_line(at, at + Vector2(0, -80) * large, BRASS, 5)
			draw_circle(at + Vector2(0, -84) * large, 26 * large, Color(CREAM, 0.16))
			draw_circle(at + Vector2(0, -84) * large, 9 * large, CREAM)


func _telescope() -> void:
	var wander := Vector2(sin(time * 0.7), cos(time * 0.9)) * 10.0
	var near := 1.0 + smoothstep(1.5, 6.5, time) * 2.2
	draw_circle(Vector2.ZERO, 400, Color("16222a"))
	for i: int in 45:
		var at := (Vector2((i % 9 - 4) * 78, (i / 9 - 2) * 120) + wander) * near
		if at.length() < 330:
			draw_rect(Rect2(at - Vector2(17, 30) * near, Vector2(34, 60) * near), CREAM if i == 22 else Color("0d151a"))
	var at := wander * near # In the one window: a bed, and a shape in it.
	draw_rect(Rect2(at + Vector2(-14, 12) * near, Vector2(28, 7) * near), GREEN)
	draw_circle(at + Vector2(-10, 9) * near, 3.4 * near, RUST)
	draw_arc(at + Vector2(-11, 12) * near, 9 * near, PI, TAU, 20, BRASS, 1.5 * near, true)
	draw_arc(Vector2.ZERO, 560, 0, TAU, 90, NIGHT, 330, true)
	draw_arc(Vector2.ZERO, 398, 0, TAU, 90, BRASS, 5, true)


func _clock() -> void:
	draw_circle(Vector2.ZERO, 330, Color("161c1e"))
	draw_arc(Vector2.ZERO, 330, 0, TAU, 90, BRASS, 8, true)
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		draw_line(way * 260, way * 306, CREAM if i % 3 == 0 else BRASS, 9 if i % 3 == 0 else 5, true)
	var settled := 1.0 - smoothstep(0.0, 4.5, time)
	var minutes := 580.0 + settled * settled * 900.0
	draw_line(Vector2.ZERO, Vector2.from_angle(TAU * (minutes / 720.0) - PI / 2.0) * 170, CREAM, 15, true)
	draw_line(Vector2.ZERO, Vector2.from_angle(TAU * fposmod(minutes / 60.0, 1.0) - PI / 2.0) * 250, CREAM, 9, true)
	draw_circle(Vector2.ZERO, 20, RUST)


func _doorway() -> void:
	var opened := 0.1 + 0.5 * smoothstep(1.0, 5.0, time)
	draw_colored_polygon(PackedVector2Array([Vector2(-120, 300), Vector2(-120 + 240 * opened, 300), Vector2(-120 + 620 * opened, 450), Vector2(-240, 450)]), Color(CREAM, 0.22))
	draw_rect(Rect2(-120, -260, 240, 560), CREAM)
	draw_colored_polygon(PackedVector2Array([Vector2(-120 + 240 * opened, -260 + 40 * opened), Vector2(120, -260), Vector2(120, 300), Vector2(-120 + 240 * opened, 300 + 50 * opened)]), GREEN)
	draw_circle(Vector2(-90 + 240 * opened, 40), 9, BRASS)
	draw_rect(Rect2(-140, -280, 280, 580), BRASS, false, 8)
	for i: int in 2:
		var x := -330.0 + i * 84.0
		draw_line(Vector2(x, -180), Vector2(x, -160), BRASS, 7)
		if i == 0 or time > 4.0: # The second hook fills.
			draw_colored_polygon(PackedVector2Array([Vector2(x - 14, -160), Vector2(x + 14, -160), Vector2(x + 36, 60), Vector2(x - 36, 60)]), RUST if i else GREEN)


func _say(at: Vector2, text: String, points: int, tint: Color) -> void:
	var font := Lettering.font("deco")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, at + Vector2(-wide / 2.0, points * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)
