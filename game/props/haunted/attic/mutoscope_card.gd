class_name HauntedMutoscopeCard
extends Node2D
## One card of the peep show, drawn in shades of brown. The reel shows someone
## who comes up to an attic and looks into a machine.

const SIZE := Vector2(320, 240)
const COUNT := 72
const DARK := Color("1c120c")
const MID := Color("6e5236")
const PALE := Color("d9c096")

var number := 0:
	set(value):
		number = clampi(value, 0, COUNT)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), PALE)
	if number >= COUNT:
		_line("The End. Please don't turn round.", 118)
		return
	var part := number / 18
	var t := (number % 18) / 17.0
	match part:
		0:
			_lift(t)
		1:
			_stairs(t)
		2:
			_attic(t, false)
		3:
			_attic(t, true)
	for i: int in 9: # Dust and scratches, different on each card.
		var x := fposmod(sin(number * 12.9 + i * 78.2) * 43758.5, 1.0) * SIZE.x
		var y := fposmod(sin(number * 39.3 + i * 11.1) * 24634.6, 1.0) * SIZE.y
		draw_circle(Vector2(x, y), 1.4, Color(DARK, 0.5))
	draw_line(Vector2(fposmod(number * 37.0, 320.0), 0), Vector2(fposmod(number * 37.0, 320.0) + 3, 240), Color(PALE, 0.35), 1.0)
	draw_rect(Rect2(Vector2.ZERO, SIZE), DARK, false, 10.0)


func _line(text: String, y: float) -> void:
	draw_string(Lettering.font("serif"), Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 19, DARK)


## The doors part, and somebody is there.
func _lift(t: float) -> void:
	draw_rect(Rect2(0, 0, 320, 240), MID)
	draw_rect(Rect2(0, 190, 320, 50), MID.darkened(0.35))
	draw_rect(Rect2(100, 40, 120, 152), PALE)
	if t > 0.35:
		_person(Vector2(160, 190), 1.0 + t * 0.35, 0.0)
	var gap := smoothstep(0.1, 0.6, t) * 56.0
	for side: float in [-1.0, 1.0]:
		var left := 160.0 + side * gap - (60.0 - gap if side < 0.0 else 0.0)
		draw_rect(Rect2(left, 40, 60.0 - gap, 152), MID.darkened(0.2))
	draw_rect(Rect2(100, 40, 120, 152), DARK, false, 5.0)
	draw_arc(Vector2(160, 30), 16, PI, TAU, 16, DARK, 3.0)
	draw_line(Vector2(160, 30), Vector2(160, 30) + Vector2.from_angle(PI + PI * (0.85 + 0.1 * t)) * 14.0, DARK, 2.0)


func _stairs(t: float) -> void:
	draw_rect(Rect2(0, 0, 320, 240), MID.darkened(0.15))
	for i: int in 9:
		draw_rect(Rect2(30 + i * 30, 215 - i * 18, 300, 18), MID.lightened(0.05 * (i % 2)))
		draw_line(Vector2(30 + i * 30, 215 - i * 18), Vector2(320, 215 - i * 18), DARK, 1.0)
	var step := t * 8.0
	_person(Vector2(50 + step * 30.0, 215 - floorf(step) * 18.0 - absf(sin(step * PI)) * 5.0), 0.8, sin(step * PI) * 9.0)
	draw_circle(Vector2(290, 30), 12, PALE)


## An attic with a machine in it. Later, somebody behind.
func _attic(t: float, second: bool) -> void:
	draw_rect(Rect2(0, 0, 320, 240), MID)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(320, 0), Vector2(320, 90), Vector2(230, 20), Vector2(90, 20), Vector2(0, 90)]), MID.darkened(0.45))
	draw_rect(Rect2(0, 185, 320, 55), MID.darkened(0.3))
	draw_rect(Rect2(216, 120, 34, 76), DARK)
	draw_circle(Vector2(228, 112), 20, DARK)
	var x := lerpf(40.0, 186.0, t) if not second else 186.0
	_person(Vector2(x, 198), 1.0, sin(t * 26.0) * 8.0 if not second else 0.0, 0.0 if not second and t < 0.95 else 0.32)
	if second:
		var pale := Color(PALE, clampf(t * 1.6, 0.0, 0.9))
		var near := lerpf(30.0, 138.0, floorf(t * 6.0) / 6.0)
		_figure(Vector2(near, 198), 1.12, pale, 0.0, 0.12 * t)


func _person(feet: Vector2, tall: float, stride: float, bend := 0.0) -> void:
	for side: float in [-1.0, 1.0]:
		draw_line(feet + Vector2(0, -44) * tall, feet + Vector2(side * absf(stride), 0), DARK, 9.0 * tall)
	_figure(feet, tall, DARK, 44.0, bend)


func _figure(feet: Vector2, tall: float, color: Color, legs: float, bend: float) -> void:
	draw_set_transform(feet - Vector2(0, legs * tall), bend, Vector2.ONE * tall)
	draw_colored_polygon(PackedVector2Array([Vector2(-15 if legs > 0 else -22, 0), Vector2(15 if legs > 0 else 22, 0), Vector2(14, -48 - (44 - legs)), Vector2(-14, -48 - (44 - legs))]), color)
	draw_circle(Vector2(0, -62 - (44 - legs)), 11, color)
	draw_set_transform(Vector2.ZERO)
