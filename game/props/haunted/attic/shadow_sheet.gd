class_name HauntedShadowSheet
extends Control
## What the lamp throws on the sheet: hands, folded into animals. The second
## pair of hands is nobody's.

const SIZE := Vector2(640, 440)
const NAMES: Array[String] = ["a rabbit", "a bird", "a dog", "a snail", "a swan", "a moth"]

var kind := 0
var at := Vector2(320, 240)
var move := 0.0 ## Ears, wings and jaws, from 0 to 1.
var other_kind := -1
var other_at := Vector2(-200, 240)
var other_move := 0.0

var _color := Color("1a100a")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("e9b768"))
	for i: int in 9: # The lamp is brightest in the middle.
		draw_circle(SIZE / 2.0, 330.0 - i * 34.0, Color(1.0, 0.88, 0.6, 0.075))
	for i: int in 12:
		draw_line(Vector2(i * 58, 0), Vector2(i * 58 + 14, SIZE.y), Color(0.4, 0.24, 0.1, 0.05), 9.0)
	if other_kind >= 0:
		_animal(other_kind, other_at, -1.0, other_move, 1.25, 0.55)
	_animal(kind, at, 1.0, move, 1.0, 0.9)
	for i: int in 8:
		draw_rect(Rect2(Vector2.ONE * i * 5.0, SIZE - Vector2.ONE * i * 10.0), Color(0.15, 0.07, 0.02, 0.11), false, 10.0)


func _animal(which: int, where: Vector2, side: float, t: float, big: float, dark: float) -> void:
	for soft: Array in [[1.05, 0.3], [1.0, 1.0]]: # A soft edge.
		draw_set_transform(where, 0.0, Vector2(side, 1.0) * big * float(soft[0]))
		_color = Color(0.1, 0.06, 0.035, dark * float(soft[1]))
		match which:
			0: # A rabbit's ears are two fingers.
				_oval(Vector2(0, 0), Vector2(62, 46), 0.1)
				_oval(Vector2(58, 14), Vector2(26, 20), 0.2)
				_oval(Vector2(-22, -84), Vector2(15, 58), -0.35 - t * 0.35)
				_oval(Vector2(16, -88), Vector2(15, 60), 0.12 + t * 0.4)
				_arm(Vector2(-20, 40))
				_eye(Vector2(30, -8))
			1, 5: # Two hands, thumbs crossed.
				for wing: float in [-1.0, 1.0]:
					for finger: int in 5:
						var angle := wing * (0.35 + finger * 0.24 + t * 0.55)
						var length := (120.0 - absf(finger - 1.5) * 13.0) * (0.8 if which == 5 else 1.0)
						_oval(Vector2(sin(angle), -cos(angle)) * length * 0.62 + Vector2(wing * 22, 0), Vector2(16 if which == 1 else 25, length * 0.62), angle)
				_oval(Vector2(0, -8), Vector2(34, 42), 0.0)
				_oval(Vector2(0, -56), Vector2(12, 22), 0.0)
				_arm(Vector2(-28, 30))
				_arm(Vector2(28, 30))
			2: # A dog, and its jaw.
				_oval(Vector2(-10, -4), Vector2(74, 48), 0.0)
				_oval(Vector2(76, -10), Vector2(66, 22), 0.05)
				_oval(Vector2(66, 30 + t * 18), Vector2(52, 13), 0.18 + t * 0.3)
				_oval(Vector2(-34, -58), Vector2(17, 36), -0.5)
				_arm(Vector2(-52, 40))
				_eye(Vector2(22, -14))
			3: # A snail: a fist, and two fingers.
				_oval(Vector2(-34, -24), Vector2(66, 60), 0.0)
				_oval(Vector2(46, 34), Vector2(88, 20), -0.05)
				_oval(Vector2(122, 4 - t * 10), Vector2(9, 34), 0.35 + t * 0.3)
				_oval(Vector2(102, 2 - t * 6), Vector2(9, 32), -0.05 - t * 0.2)
				_arm(Vector2(-60, 34))
			4: # A swan on a long arm.
				_oval(Vector2(-10, -40), Vector2(26, 120), 0.14)
				_oval(Vector2(26, -146), Vector2(42, 25), 0.18)
				_oval(Vector2(76, -140 + t * 4), Vector2(34, 9), 0.2 + t * 0.12)
				_oval(Vector2(72, -126 + t * 14), Vector2(28, 7), 0.35 + t * 0.4)
				_oval(Vector2(-92, 34), Vector2(78, 36), -0.35 - t * 0.2)
				_arm(Vector2(-20, 60))
				_eye(Vector2(36, -150))
	draw_set_transform(Vector2.ZERO)


func _oval(middle: Vector2, half: Vector2, turn: float) -> void:
	var points := PackedVector2Array()
	for i: int in 28:
		points.append(middle + Vector2(cos(TAU * i / 28.0) * half.x, sin(TAU * i / 28.0) * half.y).rotated(turn))
	draw_colored_polygon(points, _color)


func _arm(from: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([from + Vector2(-26, -14), from + Vector2(26, -14), from + Vector2(24, 420), from + Vector2(-62, 420)]), _color)


func _eye(where: Vector2) -> void:
	draw_circle(where, 5.0, Color("f2c67c"))
