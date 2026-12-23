class_name Office80NewsArt
extends Control
## The pictures in the newspapers and on the plans, drawn from greys that a
## shader breaks into halftone dots or engraved lines.
##
## "art" names the drawing. "print" is "photo", "engraving" or "line".

const SHADER := "res://game/props/office80/news_picture.gdshader"
## The order in which the windows of the tower have been lit: column, row.
const LIT: Array[Vector2i] = [Vector2i(5, 14), Vector2i(2, 14), Vector2i(8, 13), Vector2i(4, 13), Vector2i(7, 14), Vector2i(3, 13), Vector2i(6, 13), Vector2i(1, 14)]

static var _fonts: Dictionary[String, Font] = {}
static var _materials: Dictionary[String, ShaderMaterial] = {}

var _data: Dictionary
var _scale := 1.0
var _dice := RandomNumberGenerator.new()


func _init(data: Dictionary) -> void:
	_data = data
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	var plan := String(data.art).begins_with("plan")
	_scale = 0.9 if plan else 1.0
	var how: String = data.get("print", "line" if plan else "photo")
	if not _materials.has(how):
		var made := ShaderMaterial.new()
		made.shader = load(SHADER)
		made.set_shader_parameter(&"mode", ["photo", "engraving", "line"].find(how))
		made.set_shader_parameter(&"pitch", 7.5 if how == "photo" else 6.5)
		_materials[how] = made
	material = _materials[how]


static func _font(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


func _draw() -> void:
	_dice.seed = int(_data.get("seed", 1))
	var kind := String(_data.art)
	if has_method("_draw_" + kind):
		call("_draw_" + kind)
	else:
		push_error("No newspaper picture called " + kind)
	if _data.get("print", "photo") == "photo" and _scale == 1.0:
		draw_rect(Rect2(Vector2.ZERO, size), _grey(0.0), false, 5.0)


# Tools. Shades run from 0, black, to 1, white. `_u` maps a picture drawn in a
# space 100 high, with x = 0 in the middle, onto the control.

func _grey(shade: float) -> Color:
	return Color(shade, shade, shade)


func _u(x: float, y: float) -> Vector2:
	var s := _unit()
	return Vector2(size.x / 2 + x * s, size.y / 2 + (y - 50) * s)


func _unit() -> float:
	return size.y / 100.0 * _scale


func _w() -> float:
	return size.x / size.y * 50.0


func _r(x: float, y: float, w: float, h: float, shade: float) -> void:
	draw_rect(Rect2(_u(x, y), Vector2(w, h) * _unit()), _grey(shade))


func _fade(x: float, y: float, w: float, h: float, top: float, bottom: float) -> void:
	draw_polygon(PackedVector2Array([_u(x, y), _u(x + w, y), _u(x + w, y + h), _u(x, y + h)]),
			PackedColorArray([_grey(top), _grey(top), _grey(bottom), _grey(bottom)]))


func _across(x: float, y: float, w: float, h: float, left: float, right: float) -> void:
	draw_polygon(PackedVector2Array([_u(x, y), _u(x + w, y), _u(x + w, y + h), _u(x, y + h)]),
			PackedColorArray([_grey(left), _grey(right), _grey(right), _grey(left)]))


func _p(points: Array, shade: float) -> void:
	var out := PackedVector2Array()
	for i: int in range(0, points.size(), 2):
		out.append(_u(points[i], points[i + 1]))
	draw_colored_polygon(out, _grey(shade))


func _c(x: float, y: float, r: float, shade: float) -> void:
	draw_circle(_u(x, y), r * _unit(), _grey(shade), true, -1.0, false)


func _e(x: float, y: float, rx: float, ry: float, shade: float, turn := 0.0) -> void:
	var out := PackedVector2Array()
	for i: int in 28:
		var a := TAU * i / 28.0
		var spot := Vector2(cos(a) * rx, sin(a) * ry).rotated(turn)
		out.append(_u(x + spot.x, y + spot.y))
	draw_colored_polygon(out, _grey(shade))


func _l(x0: float, y0: float, x1: float, y1: float, thick: float, shade: float) -> void:
	draw_line(_u(x0, y0), _u(x1, y1), _grey(shade), thick * _unit())


func _bow(x: float, y: float, r: float, from: float, to: float, thick: float, shade: float) -> void:
	draw_arc(_u(x, y), r * _unit(), deg_to_rad(from), deg_to_rad(to), 24, _grey(shade), thick * _unit())


func _t(words: String, x: float, y: float, high: float, shade: float, font := "sign", way := 0) -> void:
	var face := _font(font)
	var points := maxi(int(high * _unit()), 6)
	var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(face, _u(x, y) - Vector2(wide * (0.5 if way == 0 else 0.0 if way < 0 else 1.0), 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, _grey(shade))


# News photographs

## Always the same photograph, down to the car. Only the windows change.
func _draw_tower() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 60, 0.22, 0.5)
	_fade(-w, 60, 2 * w, 40, 0.5, 0.68)
	_c(20, 13, 3.4, 0.95)
	_dice.seed = 57
	var x := -w
	while x < w:
		var wide := _dice.randf_range(8, 17)
		var top := _dice.randf_range(48, 70)
		_r(x, top, wide, 100 - top, _dice.randf_range(0.24, 0.36))
		x += wide
	for part: Array in [[-9, 22, 18, 78], [-14, 40, 28, 60], [-21, 60, 42, 40], [-5.5, 12, 11, 12], [-2.2, 5, 4.4, 9]]:
		_across(part[0], part[1], part[2], part[3], 0.52, 0.16)
	_l(0, 5, 0, -6, 0.6, 0.3)
	for row: int in 27:
		var reach := 8.0 if row < 9 else 12.6 if row < 18 else 19.6
		var column := -reach
		while column < reach:
			_r(column, 24 + row * 2.6, 1.0, 1.5, 0.07 if column > -4 else 0.2)
			column += 2.55
	for i: int in mini(int(_data.get("lit", 0)), LIT.size()):
		var spot := Vector2(-12.6 + LIT[i].x * 2.55, 24 + LIT[i].y * 2.6)
		_r(spot.x - 0.35, spot.y - 0.35, 1.7, 2.2, 1.0)
	# The street, a lamp and a car that has been parked there since 1931.
	_fade(-w, 91, 2 * w, 9, 0.3, 0.12)
	_l(-25, 93, -25, 70, 0.7, 0.05)
	_c(-25, 69, 1.5, 0.95)
	_p([5, 95, 6, 90.5, 10, 90, 12, 87, 19, 87, 20.5, 90.5, 25, 91, 25, 95], 0.03)
	_r(12.6, 88, 2.6, 2.2, 0.5)
	_r(16, 88, 2.6, 2.2, 0.5)
	for wheel: float in [9.0, 21.0]:
		_c(wheel, 95, 1.9, 0.0)
		_c(wheel, 95, 0.8, 0.7)


## The lot in 1926: a hole, a derrick, and old houses waiting on both sides.
func _draw_excavation() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 70, 0.95, 0.72)
	for i: int in 5:
		var x := -w + i * 13.0 - 3
		_across(x, 26 + i % 3 * 4, 12.6, 50, 0.55, 0.38)
		for row: int in 5:
			for column: int in 3:
				_r(x + 2 + column * 3.6, 31 + i % 3 * 4 + row * 8, 1.7, 4.2, 0.12)
	for i: int in 4:
		var x := w - (i + 1) * 13.0
		_across(x, 32 + i * 5, 12.6, 50, 0.62, 0.42)
		for row: int in 4:
			for column: int in 3:
				_r(x + 2 + column * 3.6, 37 + i * 5 + row * 8, 1.7, 4.2, 0.15)
	_p([-w, 70, -30, 66, -18, 74, 16, 73, 28, 65, w, 69, w, 100, -w, 100], 0.45)
	_p([-26, 78, -14, 75, 14, 75, 26, 79, 34, 100, -34, 100], 0.12)
	_p([-14, 88, 14, 88, 20, 100, -20, 100], 0.03)
	_l(-3, 80, -3, 12, 1.4, 0.05)
	_l(-3, 72, 26, 26, 1.2, 0.05)
	_l(-3, 12, 26, 26, 0.4, 0.1)
	_l(-3, 12, -28, 72, 0.4, 0.1)
	_l(26, 26, 26, 68, 0.35, 0.1)
	_r(22.5, 68, 7, 3.4, 0.05)
	for i: int in 11:
		_man(-40 + i * 8.1 + _dice.randf_range(-2, 2), 76 + _dice.randf_range(0, 13), 0.16, i != 7)


func _man(x: float, y: float, shade: float, hat := true) -> void:
	_p([x - 1.5, y, x - 1.2, y - 6, x + 1.2, y - 6, x + 1.5, y, x + 0.8, y + 5, x - 0.8, y + 5], shade)
	_c(x, y - 7.4, 1.1, 0.75)
	if hat:
		_r(x - 1.6, y - 8.6, 3.2, 0.6, 0.0)
		_r(x - 1, y - 9.7, 2, 1.3, 0.0)


## The island with its lights out, and one building that did not hear.
func _draw_dark_city() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 100, 0.06, 0.3)
	_c(w * 0.5, 17, 5.5, 1.0)
	_c(w * 0.5 + 1.2, 16, 1.2, 0.82)
	_c(w * 0.5 - 1.5, 18.6, 0.9, 0.85)
	var x := -w
	while x < w:
		var wide := _dice.randf_range(5, 11)
		var top := _dice.randf_range(38, 66)
		if absf(x + wide / 2) < 11:
			top = 66
		_r(x, top, wide, 100 - top, _dice.randf_range(0.0, 0.09))
		if _dice.randf() < 0.3:
			_l(x + wide / 2, top, x + wide / 2, top - 7, 0.5, 0.02)
		x += wide
	_r(-6, 24, 12, 60, 0.02)
	_r(-9, 42, 18, 50, 0.02)
	_r(-1.4, 14, 2.8, 11, 0.02)
	for i: int in mini(int(_data.get("lit", 4)), LIT.size()):
		_r(-8 + LIT[i].x * 1.75, 46 + (LIT[i].y - 13) * 2.6, 1.1, 1.6, 1.0)
	_fade(-w, 86, 2 * w, 14, 0.02, 0.16)
	for i: int in 9:
		_r(w * 0.5 - 5 + _dice.randf_range(-3, 5), 87 + i * 1.4, _dice.randf_range(3, 8), 0.5, 0.7)


## A head and shoulders. "who" is "man", "woman" or "ivy".
func _draw_portrait() -> void:
	var who: String = _data.get("who", "man")
	var w := _w()
	_across(-w, 0, 2 * w, 100, 0.68, 0.4)
	if who == "ivy":
		_ivy(0, 0, 1.0)
		return
	var man := who == "man"
	var skin := _dice.randf_range(0.7, 0.92)
	var hair := _dice.randf_range(0.02, 0.6)
	var wide := _dice.randf_range(14, 17)
	var tall := _dice.randf_range(19, 22)
	_p([-38, 100, -33, 80, -12, 71, 12, 71, 33, 80, 38, 100], 0.14 if man else 0.3)
	if man:
		_p([-10, 71, 0, 92, 10, 71], 0.97)
		_p([-2.5, 75, 2.5, 75, 3.2, 96, 0, 100, -3.2, 96], 0.1)
		_p([-12, 70, -20, 76, -3, 100, 0, 93], 0.22)
		_p([12, 70, 20, 76, 3, 100, 0, 93], 0.06)
	else:
		_p([-12, 71, 0, 84, 12, 71, 16, 76, 0, 92, -16, 76], 0.95)
	_r(-6, 60, 12, 14, skin * 0.75)
	if not man:
		_e(0, 40, wide * 1.42, tall * 1.18, hair)
		_e(-wide * 0.9, 54, 7, 10, hair)
		_e(wide * 0.9, 54, 7, 10, hair)
	_e(0, 44, wide, tall, skin)
	_e(wide * 0.45, 46, wide * 0.52, tall * 0.8, skin * 0.8)
	_e(0, 45, wide * 0.8, tall * 0.88, skin)
	if man:
		_e(-wide, 45, 2.4, 4, skin * 0.85)
		_e(wide, 45, 2.4, 4, skin * 0.7)
		var line := 30 - _dice.randf_range(0, 5)
		_p([-wide - 0.5, 42, -wide, 28, -wide * 0.6, 21, 0, 19, wide * 0.6, 21, wide, 28, wide + 0.5, 42, wide * 0.8, line + 3, 0, line, -wide * 0.7, line + 2], hair)
	else:
		_p([-wide, 40, -wide * 0.9, 25, 0, 19, wide * 0.9, 25, wide, 40, wide * 0.3, 27, -wide * 0.4, 30], hair)
	for side: float in [-1.0, 1.0]:
		var x := side * wide * 0.43
		_l(x - 3.4, 38.5 + side * 0.3, x + 3.4, 38.2, 1.1, hair * 0.7)
		_e(x, 42.5, 2.9, 1.5, 1.0)
		_c(x, 42.5, 1.4, 0.05)
		_l(x - 3, 41.4, x + 3, 41.4, 0.7, 0.15)
	_p([0.5, 42, 2.8, 51, -1.6, 51.4], skin * 0.72)
	_e(0, 57, 4.4, 0.8 if man else 1.5, 0.25 if man else 0.12)
	_l(-4, 56.8, 4, 56.8, 0.4, 0.05)
	_l(-2, 60, 2, 60, 0.6, skin * 0.7)
	if _data.get("glasses", false):
		for side: float in [-1.0, 1.0]:
			_bow(side * wide * 0.43, 42.7, 5.0, 0, 360, 0.9, 0.05)
		_l(-2, 42, 2, 42, 0.9, 0.05)
	if _data.get("mustache", false):
		_p([-6, 55.5, 0, 52.5, 6, 55.5, 0, 55.2], hair * 0.6)
	if _data.get("hat", false):
		_e(0, 27, wide * 1.75, 4.2, 0.1)
		_p([-wide * 0.95, 26, -wide * 0.85, 9, 0, 6, wide * 0.85, 9, wide * 0.95, 26], 0.16)
		_p([-wide * 0.95, 26, -wide * 0.92, 21, wide * 0.92, 21, wide * 0.95, 26], 0.02)


## The same woman, who has always just moved.
func _ivy(x: float, y: float, s: float) -> void:
	var at := func(points: Array) -> Array:
		var out := []
		for i: int in range(0, points.size(), 2):
			out.append_array([x + points[i] * s, y + points[i + 1] * s])
		return out
	_p(at.call([-30, 100, -26, 82, -9, 73, 10, 73, 28, 82, 32, 100]), 0.1)
	_p(at.call([-9, 72, 1, 86, 11, 72, 15, 78, 1, 95, -14, 78]), 0.97)
	_r(x - 5 * s, y + 58 * s, 10 * s, 16 * s, 0.62)
	_e(x - 1 * s, y + 41 * s, 19 * s, 22 * s, 0.03)
	_p(at.call([-20, 40, -19, 62, -8, 63, 8, 63, 18, 61, 18, 40]), 0.03)
	for i: int in 5: # Her head, five times, a little further on.
		_e(x + (-1.0 + i * 1.3) * s, y + 46 * s, (12.5 - i * 0.8) * s, (16.5 - i * 0.8) * s, 0.6 + i * 0.08)
	_p(at.call([-15, 40, -13, 27, 2, 23, 15, 29, 16, 42, 9, 33, -8, 33]), 0.03)
	_e(x - 2.2 * s, y + 45 * s, 3.6 * s, 1.3 * s, 0.72)
	_e(x + 6.6 * s, y + 45 * s, 3.2 * s, 1.3 * s, 0.74)
	_e(x + 2.6 * s, y + 56 * s, 3.4 * s, 0.9 * s, 0.66)
	_star(x - 17 * s, y + 87 * s, 3.0 * s, 1.0)


func _star(x: float, y: float, r: float, shade: float) -> void:
	var points := []
	for i: int in 8:
		var reach := r if i % 2 == 0 else r * 0.3
		points.append_array([x + sin(TAU * i / 8.0) * reach, y - cos(TAU * i / 8.0) * reach])
	_p(points, shade)


## A staff picture in rows. The last on the right would not keep still.
func _draw_staff() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 100, 0.5, 0.3)
	_r(-w, 8, 2 * w, 3, 0.7)
	for i: int in int(w / 9):
		_r(-w + i * 18 + 3, 14, 12, 34, 0.62)
	_star(0, 22, 8, 0.95)
	var count := int(_data.get("count", 7))
	for row: int in 3:
		for i: int in count - (row + 1) % 2:
			var x := (i - (count - 1 - (row + 1) % 2) / 2.0) * 1.75 * w / count
			var y := 42.0 + row * 17
			var skin := _dice.randf_range(0.68, 0.95)
			var suit := _dice.randf_range(0.05, 0.4)
			var last := row == 1 and i == count - 1
			_p([x - 7, y + 40, x - 6.4, y + 11, x - 2, y + 7.4, x + 2, y + 7.4, x + 6.4, y + 11, x + 7, y + 40], 0.08 if last else suit)
			_p([x - 2, y + 7.4, x, y + 13, x + 2, y + 7.4], 0.98)
			if last:
				_e(x, y - 0.4, 5.6, 6.6, 0.03)
				for j: int in 4:
					_e(x + 0.4 + j * 0.9, y + 1.2, 3.6, 4.8, 0.62 + j * 0.08)
				continue
			var woman := _dice.randf() < 0.45
			var hair := _dice.randf_range(0.02, 0.5)
			_e(x, y - 0.6, 5.4 if woman else 4.4, 6.6 if woman else 5.8, hair)
			_e(x, y + 1, 3.8, 5, skin)
			for side: float in [-1.4, 1.4]:
				_c(x + side, y + 0.4, 0.55, 0.05)
			_l(x - 1.2, y + 3.7, x + 1.2, y + 3.7, 0.5, 0.2)


## Bronze doors, and the arrow above them.
func _draw_elevator() -> void:
	var w := _w()
	_across(-w, 0, 2 * w, 100, 0.6, 0.35)
	_r(-w, 92, 2 * w, 8, 0.2)
	for x: float in [-52.0, 0.0, 52.0]:
		_r(x - 19, 26, 38, 67, 0.12)
		_across(x - 16, 30, 15.6, 63, 0.75, 0.45)
		_across(x + 0.4, 30, 15.6, 63, 0.55, 0.3)
		for side: float in [-8.2, 8.2]:
			_p([x + side, 36, x + side + 5, 50, x + side, 88, x + side - 5, 50], 0.25)
			_p([x + side, 41, x + side + 2.6, 51, x + side, 78, x + side - 2.6, 51], 0.7)
		_c(x, 24, 14, 0.1)
		_c(x, 24, 12.4, 0.92)
		_r(x - 15, 24, 30, 5.5, 0.12)
		for i: int in 9:
			var a := PI + PI * (i + 0.5) / 9
			_l(x + cos(a) * 9.8, 24 + sin(a) * 9.8, x + cos(a) * 11.6, 24 + sin(a) * 11.6, 0.6, 0.1)
		var point := PI * 1.36
		_l(x, 24, x + cos(point) * 10, 24 + sin(point) * 10, 1.2, 0.0)
		_c(x, 23.6, 1.6, 0.0)
	if _data.get("open", false):
		_r(-16, 30, 32, 63, 1.0)
		_fade(-13, 33, 26, 56, 0.95, 0.75)


func _draw_candles() -> void:
	var w := _w()
	_r(-w, 0, 2 * w, 100, 0.03)
	_across(-w, 10, 2 * w, 44, 0.12, 0.05)
	for i: int in int(w / 11) + 1:
		_r(-w + i * 22 + 3, 15, 16, 25, 0.0)
		_l(-w + i * 22, 8, -w + i * 22, 90, 1.0, 0.18)
	var count := int(w / 9)
	for i: int in count:
		var x := -w + (i + 0.5) * 2 * w / count
		var y := 52 + _dice.randf_range(-5, 5)
		var lit := i % 3 == 1
		_p([x - 11, 100, x - 9, y + 17, x, y + 11, x + 9, y + 17, x + 11, 100], 0.2 if lit else 0.1)
		_e(x, y, 6, 8.4, 0.05)
		_e(x + 0.8, y + 1.5, 4.7, 6.6, 0.8 if lit else 0.35)
		_r(x - 7, y - 6, 14, 1.8, 0.34)
		_r(x - 5, y - 11, 10, 5.4, 0.28)
		_c(x - 1, y + 1, 0.8, 0.0)
		_c(x + 2.8, y + 1, 0.8, 0.0)
		if lit:
			_c(x + 8, 70, 4.6, 0.45)
			_c(x + 8, 70, 2.8, 1.0)
			_r(x + 7, 73, 2, 12, 0.92)


## A line of people going down a dark stair behind one flashlight.
func _draw_stairs() -> void:
	var w := _w()
	_r(-w, 0, 2 * w, 100, 0.05)
	for i: int in 9:
		var y := 26 + i * 8.0
		_p([w - i * 2 * w / 9, y, w - (i + 1) * 2 * w / 9, y, w - (i + 1) * 2 * w / 9, y + 8, w - i * 2 * w / 9, y + 8], 0.16 + i * 0.03)
		_r(w - (i + 1) * 2 * w / 9, y, 2 * w / 9, 1.1, 0.4 + i * 0.05)
	_p([-w * 0.72, 62, -w, 78, -w, 100, -w * 0.5, 100], 0.85)
	for i: int in 6:
		var x := w * 0.72 - i * w * 0.27
		var y := 29.0 + i * 9.4 - 9
		if i == 5:
			x -= w * 0.02
			_e(x, y - 4, 4.6, 5.2, 0.02)
			for j: int in 3:
				_e(x - 0.6 - j * 0.8, y - 3, 2.8, 3.8, 0.6 + j * 0.1)
			_p([x - 5, y + 20, x - 4, y + 4, x, y + 1, x + 4, y + 4, x + 5, y + 20], 0.1)
			_c(x - 6.4, y + 9, 2.0, 1.0)
			_star(x + 1.6, y + 7, 1.6, 0.9)
		else:
			_p([x - 5, y + 20, x - 4, y + 4, x, y + 1, x + 4, y + 4, x + 5, y + 20], 0.24 - i * 0.02)
			_c(x, y - 3, 3.3, 0.5)
			_r(x - 4.6, y - 5.6, 9.2, 1.0, 0.0)
			_r(x - 3, y - 9, 6, 3.6, 0.02)


func _draw_lightning() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 100, 0.02, 0.3)
	for i: int in 8:
		_e(_dice.randf_range(-w, w), _dice.randf_range(2, 22), _dice.randf_range(16, 34), _dice.randf_range(4, 9), _dice.randf_range(0.12, 0.3))
	var x := -12.0
	var y := 10.0
	while y < 74:
		var nx := x + _dice.randf_range(-7, 9)
		var ny := y + _dice.randf_range(5, 10)
		_l(x, y, nx, ny, 1.4, 1.0)
		if _dice.randf() < 0.5:
			_l(nx, ny, nx + _dice.randf_range(-14, 14), ny + 10, 0.6, 0.9)
		x = nx
		y = ny
	for i: int in 4:
		var foot := -w * 0.8 + i * w * 0.55
		var top := 34.0 + i % 2 * 6
		_l(foot - 5, 92, foot, top, 0.7, 0.0)
		_l(foot + 5, 92, foot, top, 0.7, 0.0)
		for arm: float in [0.0, 9.0, 18.0]:
			_l(foot - 8, top + 6 + arm, foot + 8, top + 6 + arm, 0.8, 0.0)
			_l(foot + 8, top + 6 + arm, foot + w * 0.55 - 8, top + 6 + arm, 0.3, 0.05)
	_r(-w, 90, 2 * w, 10, 0.0)


## An office with nobody in it. The coffee is drawn steaming.
func _draw_empty_office() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 38, 0.75, 0.55)
	_fade(-w, 38, 2 * w, 62, 0.4, 0.22)
	for i: int in 5:
		_p([-w + i * w * 0.5 - 6, 0, -w + i * w * 0.5 + 12, 0, -w * 0.3 + i * w * 0.18 + 2, 26, -w * 0.3 + i * w * 0.18 - 2, 26], 1.0)
	_c(0, 17, 5.6, 0.05)
	_c(0, 17, 4.8, 1.0)
	_l(0, 17, 0.9, 13.4, 0.5, 0.0) # 5:06, near enough.
	_l(0, 17, 1.8, 19.2, 0.7, 0.0)
	for row: int in 3:
		for side: int in 4:
			var y := 40.0 + row * 17
			var s := 0.55 + row * 0.32
			var x := (side - 1.5) * 34 * s
			_across(x - 13 * s, y, 26 * s, 3 * s, 0.75, 0.55)
			_r(x - 12 * s, y + 3 * s, 9 * s, 13 * s, 0.25)
			_r(x + 10 * s, y + 3 * s, 1.6 * s, 13 * s, 0.2)
			_p([x - 5 * s, y, x - 4 * s, y - 6 * s, x + 4 * s, y - 6 * s, x + 5 * s, y], 0.14)
			_r(x - 3 * s, y - 10 * s, 6 * s, 5 * s, 0.97)
			_e(x + 1 * s, y + 9 * s, 5 * s, 4 * s, 0.1)
			_r(x + 7.6 * s, y - 2.6 * s, 2.2 * s, 2.6 * s, 1.0)
			_bow(x + 8.6 * s, y - 4.6 * s, 1.0 * s, -90, 90, 0.4, 0.95)
			_bow(x + 8.6 * s, y - 6.6 * s, 1.0 * s, 90, 270, 0.4, 0.95)


## Someone at a microfilm reader, seen from behind. The page on its screen is this one.
func _draw_reader() -> void:
	var w := _w()
	_across(-w, 0, 2 * w, 100, 0.12, 0.05)
	for i: int in int(w / 6) + 1:
		_r(-w + i * 12, 4, 10.6, 62, 0.16 if i % 2 else 0.12)
		for shelf: int in 5:
			_r(-w + i * 12 + 0.8, 8 + shelf * 11.4, 9, 8.4, 0.22 + 0.05 * ((i * 3 + shelf) % 4))
	_r(-w, 74, 2 * w, 26, 0.18)
	_p([-26, 78, -23, 8, 23, 8, 26, 78], 0.3)
	_r(-18, 14, 36, 44, 1.0)
	_r(-15, 17, 30, 3, 0.35)
	for i: int in 4:
		for line: int in 11:
			_r(-15 + i * 7.8, 23 + line * 3, 6.4, 1.2, 0.6)
	_r(-7, 26, 14, 15, 0.1)
	_r(-4.5, 28, 9, 9, 0.95)
	_p([-2.6, 41, -2, 34, 2, 34, 2.6, 41], 0.0)
	_p([-30, 100, -25, 72, -9, 62, 9, 62, 25, 72, 30, 100], 0.02)
	_e(0, 53, 9.6, 12, 0.02)
	_bow(0, 53, 10.4, 200, 340, 1.0, 0.7)


## Nobody on the avenue. The signals are still working.
func _draw_empty_street() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 60, 0.4, 0.75)
	for i: int in 6:
		var near := 1.0 - i * 0.15
		var x := w * near
		var top := 58 - 58 * near
		var next := w * (near - 0.15)
		for side: float in [-1.0, 1.0]:
			_p([side * x, top, side * next, top + 8.7, side * next, 60 + 40 * (near - 0.15), side * x, 60 + 40 * near], 0.1 + i * 0.07)
	_p([-w * 0.12, 60, w * 0.12, 60, w, 100, -w, 100], 0.4)
	for i: int in 5:
		var y := 63.0 + i * i * 1.9
		_p([-0.3 - i * 0.2, y, 0.3 + i * 0.2, y, 0.5 + i * 0.3, y + 2 + i, -0.5 - i * 0.3, y + 2 + i], 0.95)
	for i: int in 3:
		var x := 14.0 + i * 15
		var high := 22.0 + i * 13
		var foot := 64.0 + i * 11
		_l(x, foot, x, foot - high, 0.5 + i * 0.3, 0.0)
		_r(x - 1.2 - i, foot - high - 6 - i * 2, 2.4 + i * 2, 7 + i * 2, 0.0)
		_c(x, foot - high - 1.4, 0.9 + i * 0.6, 1.0)


func _draw_ballpark() -> void:
	var w := _w()
	_fade(-w, 0, 2 * w, 46, 0.5, 0.3)
	for side: float in [-0.8, -0.3, 0.3, 0.8]:
		_l(side * w, 4, side * w, 44, 0.8, 0.1)
		_r(side * w - 7, 3, 14, 6, 1.0)
	_across(-w, 34, 2 * w, 18, 0.35, 0.5)
	for i: int in 420:
		_c(_dice.randf_range(-w, w), _dice.randf_range(35, 51), 0.45, _dice.randf_range(0.0, 1.0))
	_fade(-w, 52, 2 * w, 48, 0.5, 0.62)
	_p([0, 60, 40, 76, 0, 98, -40, 76], 0.85)
	_p([0, 65, 28, 76, 0, 91, -28, 76], 0.55)
	for spot: Array in [[0, 60.5], [38, 76], [0, 96], [-38, 76]]:
		_r(spot[0] - 1.4, spot[1] - 0.7, 2.8, 1.4, 1.0)
	for spot: Array in [[0, 74], [-26, 68], [22, 65], [38, 72], [3, 92], [-52, 62]]:
		_p([spot[0] - 1.4, spot[1] + 4, spot[0] - 1.2, spot[1] - 2, spot[0] + 1.2, spot[1] - 2, spot[0] + 1.4, spot[1] + 4], 0.97)
		_c(spot[0], spot[1] - 3, 1, 0.2)


# Advertisements, mostly engraved

func _draw_hat() -> void:
	_e(0, 72, 46, 11, 0.12)
	_e(0, 69, 46, 10, 0.35)
	_p([-27, 68, -24, 28, -14, 17, 0, 24, 14, 17, 24, 28, 27, 68], 0.5)
	_p([2, 24, 14, 17, 24, 28, 27, 68, 8, 71], 0.28)
	_p([-27, 69, -26, 56, 0, 60, 26, 56, 27, 69, 0, 74], 0.02)
	_l(-6, 25, 2, 40, 1.4, 0.1)


func _draw_radio() -> void:
	_p([-34, 95, -34, 35, -28, 18, -14, 8, 14, 8, 28, 18, 34, 35, 34, 95], 0.2)
	_p([-30, 91, -30, 36, -25, 21, -12, 12, 12, 12, 25, 21, 30, 36, 30, 91], 0.55)
	_c(0, 37, 17, 0.1)
	for i: int in 5:
		_l(-16 + i * 8, 24, -16 + i * 8, 50, 1.4, 0.6)
	_r(-14, 62, 28, 9, 0.95)
	_l(3, 62, 3, 71, 0.8, 0.0)
	for x: float in [-18.0, 0.0, 18.0]:
		_c(x, 81, 4, 0.06)
	for i: int in 3:
		_bow(-42, 22, 6 + i * 6, 140, 220, 1.0, 0.1)
		_bow(42, 22, 6 + i * 6, -40, 40, 1.0, 0.1)


func _draw_bottle() -> void:
	_p([-6, 4, 6, 4, 6, 24, 15, 36, 15, 95, -15, 95, -15, 36, -6, 24], 0.2)
	_r(-7, 2, 14, 7, 0.0)
	_p([-11, 38, -8, 38, -8, 90, -11, 90], 0.9)
	_r(-14, 48, 28, 32, 1.0)
	_star(0, 57, 6, 0.0)
	_t(String(_data.get("word", "TONIC")), 0, 74, 8, 0.0, "serif_bold")
	for i: int in 12:
		var a := TAU * i / 12
		_l(cos(a) * 34, 50 + sin(a) * 40, cos(a) * 44, 50 + sin(a) * 48, 0.9, 0.15)


func _draw_car() -> void:
	_p([-62, 76, -62, 60, -34, 55, -28, 34, 22, 34, 30, 55, 58, 58, 64, 76], 0.12)
	_p([-26, 54, -22, 39, -3, 39, -3, 54], 0.95)
	_p([1, 54, 1, 39, 19, 39, 25, 54], 0.95)
	_l(-1, 40, -1, 74, 0.8, 0.6)
	_l(-60, 63, 60, 63, 0.9, 0.7)
	for x: float in [-40.0, 40.0]:
		_c(x, 77, 13, 0.0)
		_c(x, 77, 8.4, 0.9)
		for i: int in 8:
			_l(x, 77, x + cos(TAU * i / 8) * 8.4, 77 + sin(TAU * i / 8) * 8.4, 0.7, 0.1)
		_c(x, 77, 2.4, 0.1)
	_c(62, 62, 4, 1.0)
	_l(-80, 90.5, 80, 90.5, 1.0, 0.1)


func _draw_soap() -> void:
	_p([-40, 45, 26, 34, 42, 46, 42, 70, -24, 84, -40, 72], 0.35)
	_p([-40, 45, 26, 34, 42, 46, -24, 58], 0.92)
	_t(String(_data.get("word", "PLAIN")), 1, 51, 11, 0.1, "serif_bold")
	for i: int in 16:
		var spot := Vector2(_dice.randf_range(-58, 58), _dice.randf_range(6, 36))
		_bow(spot.x, spot.y, _dice.randf_range(2, 6), 0, 360, 0.7, 0.1)


func _draw_toaster() -> void:
	_p([-40, 86, -40, 46, -32, 36, 32, 36, 40, 46, 40, 86], 0.6)
	_p([-40, 86, -40, 46, -32, 36, -20, 36, -28, 86], 0.95)
	_p([-22, 37, -22, 14, -16, 9, 14, 9, 20, 14, 20, 37], 0.82)
	_p([-18, 37, -18, 17, -13, 13, 11, 13, 16, 17, 16, 37], 0.55)
	_r(38, 52, 8, 5, 0.05)
	_r(-44, 86, 88, 5, 0.05)
	_l(-30, 74, 32, 74, 1.0, 0.1)


func _draw_fridge() -> void:
	_p([-26, 97, -26, 14, -18, 4, 18, 4, 26, 14, 26, 97], 0.9)
	_p([14, 97, 20, 4, 26, 14, 26, 97], 0.45)
	_l(-26, 31, 26, 31, 1.2, 0.1)
	_r(-20, 38, 3, 14, 0.05)
	_r(-20, 19, 3, 8, 0.05)
	draw_polyline(PackedVector2Array([_u(-26, 97), _u(-26, 14), _u(-18, 4), _u(18, 4), _u(26, 14), _u(26, 97), _u(-26, 97)]), _grey(0.0), _unit() * 1.3)


func _draw_typewriter() -> void:
	_r(-20, 4, 40, 34, 1.0)
	draw_rect(Rect2(_u(-20, 4), Vector2(40, 34) * _unit()), _grey(0.1), false, 3)
	for i: int in 5:
		_l(-15, 10 + i * 5, 15 - i % 2 * 6, 10 + i * 5, 0.8, 0.2)
	_r(-44, 36, 88, 9, 0.08)
	_c(-46, 40.5, 5.5, 0.05)
	_c(46, 40.5, 5.5, 0.05)
	_p([-34, 45, 34, 45, 44, 88, -44, 88], 0.4)
	_p([-26, 49, 26, 49, 29, 60, -29, 60], 0.08)
	for row: int in 4:
		for i: int in 10:
			_e(-28.5 + i * 6 + row * 0.8, 66 + row * 6, 2.2, 2.0, 0.97)
	_p([-46, 88, 46, 88, 46, 94, -46, 94], 0.05)


func _draw_terminal() -> void:
	_p([-36, 66, -36, 10, -31, 5, 31, 5, 36, 10, 36, 66], 0.75)
	_p([-29, 58, -29, 14, 29, 14, 29, 58], 0.03)
	for i: int in 6:
		_r(-24, 19 + i * 6, [30, 22, 38, 12, 26, 4][i], 2.4, 0.85)
	_r(-14, 66, 28, 7, 0.4)
	_p([-42, 76, 42, 76, 50, 95, -50, 95], 0.6)
	for row: int in 3:
		for i: int in 14:
			_r(-37 + i * 5.2 - row * 1.0, 79 + row * 4.6, 4, 3, 0.15)


func _draw_shoe() -> void:
	_p([-44, 78, -42, 34, -20, 30, -12, 48, 18, 58, 46, 64, 52, 78], 0.15)
	_p([-20, 32, -12, 48, 14, 57, 10, 64, -20, 58], 0.4)
	for i: int in 5:
		_l(-17 + i * 5.5, 42 + i * 3.2, -10 + i * 5.5, 38 + i * 3.4, 1.4, 0.95)
	_p([-45, 78, 54, 78, 53, 84, -20, 84, -24, 89, -45, 89], 0.0)


func _draw_umbrella() -> void:
	_p([-46, 48, -40, 28, -22, 14, 0, 9, 22, 14, 40, 28, 46, 48, 31, 42, 16, 48, 0, 42, -16, 48, -31, 42], 0.12)
	_p([0, 9, 7, 25, 16, 48, 0, 42, -16, 48, -7, 25], 0.45)
	_l(0, 42, 0, 86, 1.8, 0.1)
	_bow(-5, 86, 5, 0, 180, 1.8, 0.1)
	for i: int in 26:
		var x := _dice.randf_range(-70, 70)
		var y := _dice.randf_range(0, 90)
		if absf(x) > 48 or y < 6:
			_l(x, y, x - 2, y + 7, 0.7, 0.3)


func _draw_mattress() -> void:
	_p([-60, 62, -30, 38, 62, 38, 40, 62], 0.95)
	_p([-60, 62, 40, 62, 40, 78, -60, 78], 0.7)
	_p([40, 62, 62, 38, 62, 54, 40, 78], 0.4)
	for i: int in 9:
		for row: int in 3:
			_c(-46 + i * 11 + row * 7, 57 - row * 7, 0.9, 0.1)
	draw_polyline(PackedVector2Array([_u(-60, 62), _u(-30, 38), _u(62, 38), _u(40, 62), _u(-60, 62), _u(-60, 78), _u(40, 78), _u(62, 54), _u(62, 38)]), _grey(0.05), _unit() * 1.2)
	_e(-26, 47, 13, 6, 1.0, -0.2)
	_bow(-26, 47, 11, 200, 330, 1.0, 0.2)
	_t("Z z z", 4, 28, 16, 0.1, "serif_bold")


func _draw_television() -> void:
	_p([-46, 78, -46, 20, 46, 20, 46, 78], 0.25)
	_p([-40, 72, -41, 48, -39, 26, -10, 25, 20, 26, 22, 48, 20, 72, -10, 73], 0.9)
	_star(-10, 48, 14, 0.2)
	_c(34, 34, 5, 0.9)
	_c(34, 49, 5, 0.9)
	for i: int in 4:
		_l(28, 60 + i * 3.6, 40, 60 + i * 3.6, 1, 0.8)
	_l(-8, 20, -28, 2, 0.9, 0.1)
	_l(-8, 20, 14, 2, 0.9, 0.1)
	_l(-32, 78, -38, 96, 1.8, 0.15)
	_l(32, 78, 38, 96, 1.8, 0.15)


func _draw_lamp() -> void:
	_p([-22, 46, -12, 14, 12, 14, 22, 46], 0.85)
	_p([4, 46, 6, 14, 12, 14, 22, 46], 0.5)
	_l(0, 46, 0, 84, 2.4, 0.1)
	_e(0, 86, 16, 5, 0.1)
	for i: int in 9:
		var a := PI * (i + 0.5) / 9
		_l(cos(a) * 28, 50 + sin(a) * 22, cos(a) * 40, 50 + sin(a) * 34, 0.9, 0.3)


func _draw_coffee() -> void:
	_p([-26, 42, 26, 42, 20, 80, -20, 80], 0.95)
	_p([8, 42, 26, 42, 20, 80, 4, 80], 0.6)
	_e(0, 42, 26, 6, 0.05)
	_bow(27, 56, 10, -80, 100, 3, 0.2)
	_e(0, 85, 42, 6, 0.4)
	for i: int in 3:
		var x := -12.0 + i * 12
		_bow(x, 28, 4, -90, 90, 1.2, 0.35)
		_bow(x, 20, 4, 90, 270, 1.2, 0.35)
		_bow(x, 12, 4, -90, 90, 1.2, 0.35)


func _draw_star_logo() -> void:
	_star(0, 34, 32, 0.0)
	for i: int in 3:
		_r(-34 + i * 5, 70 + i * 9, 68 - i * 10, 5.5, i * 0.28)


## Where the weather is. The mark over 57th Street does not move.
func _draw_weather() -> void:
	var w := _w()
	_r(-w, 0, 2 * w, 100, 0.93)
	_p([-w, 0, -w * 0.2, 0, -w * 0.12, 20, -w * 0.44, 44, -w * 0.28, 66, -w * 0.6, 100, -w, 100], 0.72)
	_p([2, 26, 9, 22, 6, 52, -4, 78, -9, 74], 0.62)
	_p([4, 70, w * 0.6, 52, w, 34, w, 44, w * 0.6, 64, 8, 78], 0.68)
	for i: int in 3:
		_bow(-w - 6, 40, 30 + i * 22, -50, 50, 0.9, 0.15)
	_t("H", -w * 0.6, 30, 20, 0.0, "serif_bold")
	_t("L", w * 0.68, 84, 20, 0.0, "serif_bold")
	_c(0, 44, 2.6, 0.0)
	_bow(0, 44, 5.4, 0, 360, 0.8, 0.0)


func _draw_crossword() -> void:
	var across := 13
	var cell := minf(size.x, size.y) / across
	var start := (size - Vector2.ONE * cell * across) / 2
	var number := 1
	var dark := {}
	for y: int in across:
		for x: int in across:
			var a := posmod(x * 7 + y * 3 + mini(y, 12 - y) * 2, 11)
			if a == 4 and not dark.has(Vector2i(x - 1, y)):
				dark[Vector2i(x, y)] = true
				dark[Vector2i(12 - x, 12 - y)] = true
	for y: int in across:
		for x: int in across:
			var spot := Rect2(start + Vector2(x, y) * cell, Vector2.ONE * cell)
			if dark.has(Vector2i(x, y)):
				draw_rect(spot, _grey(0.0))
				continue
			draw_rect(spot, _grey(0.0), false, 2)
			if x == 0 or y == 0 or dark.has(Vector2i(x - 1, y)) or dark.has(Vector2i(x, y - 1)):
				draw_string(_font("sign"), spot.position + Vector2(3, cell * 0.4), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell * 0.38), _grey(0.0))
				number += 1


## Three panels about Mr. Pym. "lines" has a sentence for each.
func _draw_comic() -> void:
	var lines: Array = _data.lines
	var wide := size.x / lines.size()
	for i: int in lines.size():
		var frame := Rect2(i * wide + 5, 5, wide - 10, size.y - 10)
		draw_rect(frame, _grey(1.0))
		draw_rect(frame, _grey(0.0), false, 4)
		var words := TextParagraph.new()
		words.width = frame.size.x - 24
		words.alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_string(lines[i], _font("hand"), int(size.y * 0.09))
		words.draw(get_canvas_item(), frame.position + Vector2(12, 8), _grey(0.0))
		var s := size.y / 100.0
		var foot := frame.position + Vector2(frame.size.x * (0.34 + 0.06 * i), frame.size.y - 8 * s)
		draw_line(Vector2(frame.position.x, foot.y), Vector2(frame.end.x, foot.y), _grey(0.0), 3)
		var pen := func(ax: float, ay: float, bx: float, by: float, thick := 1.1) -> void:
			draw_line(foot + Vector2(ax, -ay) * s, foot + Vector2(bx, -by) * s, _grey(0.0), thick * s)
		pen.call(-3, 0, -1, 14)
		pen.call(3, 0, 1, 14)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-5, -12) * s, foot + Vector2(-3, -30) * s, foot + Vector2(3, -30) * s, foot + Vector2(5, -12) * s]), _grey(0.0))
		draw_circle(foot + Vector2(0, -36) * s, 6 * s, _grey(1.0))
		draw_arc(foot + Vector2(0, -36) * s, 6 * s, 0, TAU, 24, _grey(0.0), 1.1 * s)
		draw_circle(foot + Vector2(3, -37) * s, 0.8 * s, _grey(0.0))
		pen.call(6, 35.5, 9, 34.5)
		draw_rect(Rect2(foot + Vector2(-5, -49) * s, Vector2(10, 7) * s), _grey(0.0))
		pen.call(-8, 42, 8, 42, 1.4)
		pen.call(3, 26, 11, 20 + i * 5)
		var door := foot + Vector2(28 * s, 0)
		draw_rect(Rect2(door - Vector2(0, 46 * s), Vector2(26, 46) * s), _grey(0.0), false, 1.4 * s)
		if i == lines.size() - 1 and _data.get("open", true):
			draw_rect(Rect2(door - Vector2(-3 * s, 42 * s), Vector2(20, 42) * s), _grey(0.0))
		else:
			draw_line(door + Vector2(13 * s, 0), door + Vector2(13, -46) * s, _grey(0.0), 1.2 * s)
		draw_string(_font("bold"), door + Vector2(6, -48) * s, "26", HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * s), _grey(0.0))


# Plans, in ink lines. x and y in hundredths of the drawing's height again.

func _wall(points: Array, thick := 0.9) -> void:
	for i: int in range(0, points.size() - 2, 2):
		_l(points[i], points[i + 1], points[i + 2], points[i + 3], thick, 0.0)


func _room(x: float, y: float, w: float, h: float, words := "", high := 2.4) -> void:
	_wall([x, y, x + w, y, x + w, y + h, x, y + h, x, y], 0.8)
	if not words.is_empty():
		_t(words, x + w / 2, y + h / 2 + high * 0.35, high, 0.0)


func _doorway(x: float, y: float, r: float, from: float) -> void:
	_bow(x, y, r, from, from + 90, 0.25, 0.0)
	_l(x, y, x + cos(deg_to_rad(from)) * r, y + sin(deg_to_rad(from)) * r, 0.35, 0.0)


func _dimension(x0: float, y0: float, x1: float, y1: float, words: String) -> void:
	_l(x0, y0, x1, y1, 0.2, 0.0)
	for spot: Array in [[x0, y0], [x1, y1]]:
		_l(spot[0] - 0.8, spot[1] + 0.8, spot[0] + 0.8, spot[1] - 0.8, 0.35, 0.0)
	_t(words, (x0 + x1) / 2, (y0 + y1) / 2 - 0.8, 2.2, 0.0, "sign_light")


func _core(x: float, y: float) -> void:
	_room(x, y, 34, 17)
	for i: int in 4:
		_room(x + 1 + i * 6, y + 9, 5.4, 7)
		_l(x + 1 + i * 6, y + 9, x + 6.4 + i * 6, y + 16, 0.2, 0.0)
		_l(x + 6.4 + i * 6, y + 9, x + 1 + i * 6, y + 16, 0.2, 0.0)
	_room(x + 26, y + 1, 7, 15)
	for i: int in 9:
		_l(x + 26, y + 2.6 + i * 1.5, x + 33, y + 2.6 + i * 1.5, 0.2, 0.0)
	_t("ELEV.", x + 12, y + 6, 2.4, 0.0)


func _draw_plan_26() -> void:
	_wall([-48, 10, 48, 10, 48, 88, -48, 88, -48, 10], 1.6)
	_wall([-46.4, 11.6, 46.4, 11.6, 46.4, 86.4, -46.4, 86.4, -46.4, 11.6], 0.3)
	_core(-17, 38)
	_room(-46, 12, 26, 20, "TYPING POOL")
	_room(-20, 12, 26, 20, "CLAIMS")
	_room(6, 12, 20, 20, "CONFERENCE")
	_room(26, 12, 20, 24, "DIVISION MGR.")
	_room(26, 36, 20, 16, "COMPUTER ROOM")
	_room(26, 52, 20, 14, "SUPPLIES")
	_room(-46, 32, 18, 16, "MAIL")
	_room(-46, 48, 18, 14, "LUNCH ROOM")
	_room(-46, 62, 36, 24, "RECORDS CLERKS")
	_room(-10, 62, 28, 24, "RECEPTION")
	_room(18, 66, 28, 20)
	_t("STAIR TO 27", 32, 83.4, 2.4, 0.0)
	for i: int in 10:
		_l(21 + i * 2.2, 69, 21 + i * 2.2, 78, 0.25, 0.0)
	for spot: Array in [[-20, 28, 180], [6, 28, 90], [26, 30, 90], [26, 44, 180], [-28, 40, 0], [-28, 56, 0], [4, 62, 180]]:
		_doorway(spot[0], spot[1], 3.6, spot[2])
	for i: int in 3:
		for row: int in 2:
			_room(-43 + i * 7.4, 14.6 + row * 10.6, 5, 3)
			_room(-17 + i * 7.4, 14.6 + row * 10.6, 5, 3)
	_dimension(-48, 5, 48, 5, "132'-0\"")
	_dimension(-53, 10, -53, 88, "")
	_t("108'-0\"", -56, 50, 2.2, 0.0, "sign_light")
	_t("N", 56, 14, 5, 0.0)
	_l(56, 28, 56, 16, 0.5, 0.0)
	_wall([54, 19, 56, 15.6, 58, 19], 0.5)
	for i: int in 7:
		_c(-46 + i * 15.3, 93, 1.9, 0.0)
		_c(-46 + i * 15.3, 93, 1.6, 1.0)
		_t(String.chr(65 + i), -46 + i * 15.3, 93.8, 2.2, 0.0)
	# In another hand, with an arrow: a ninth desk where the plan has eight.
	_bow(-38, 80, 4.6, 0, 360, 0.4, 0.0)
	_room(-40.5, 78.5, 5, 3)
	_t("whose?", -32, 80, 3.6, 0.0, "hand", -1)


func _draw_plan_27() -> void:
	_wall([-48, 10, 48, 10, 48, 88, -48, 88, -48, 10], 1.6)
	_core(-17, 38)
	_room(-46, 64, 34, 22, "READING ROOM")
	_room(-12, 70, 26, 16, "ARCHIVIST")
	_room(18, 66, 28, 20, "STAIR TO 26")
	for i: int in 8:
		var x := -44.0 + i * 11.4
		for row: int in 6:
			if row >= 3 and x > -22 and x < 20:
				continue
			_room(x, 14.6 + row * 7.5, 3.2, 7)
			_room(x + 3.4, 14.6 + row * 7.5, 3.2, 7)
		_t("AISLE %d" % (i + 1), x + 3.3, 13.4, 1.9, 0.0)
	# Aisle 9 is drawn in the air east of the building.
	for row: int in 6:
		for i: int in 3:
			_l(51, 14 + row * 7.6 + i * 2.4, 51, 15.4 + row * 7.6 + i * 2.4, 0.4, 0.0)
			_l(55, 14 + row * 7.6 + i * 2.4, 55, 15.4 + row * 7.6 + i * 2.4, 0.4, 0.0)
	_t("AISLE 9", 53, 62, 2.4, 0.0)
	_t("(existing)", 53, 65, 2.2, 0.0, "sign_light")
	_dimension(-48, 5, 48, 5, "132'-0\"")
	_dimension(-34, 62, -30.4, 62, "3'-0\"")


func _draw_plan_tubes() -> void:
	_t("26", -52, 72, 8, 0.0, "bold")
	_t("27", -52, 30, 8, 0.0, "bold")
	for x: float in [-46.0]:
		_l(x, 52, 50, 52, 0.7, 0.0)
	var stops := [["A", "RECEPTION", -36, 76], ["B", "TYPING POOL", -16, 76], ["C", "MR. BRANDT", 4, 76], ["D", "COMPUTER ROOM", 24, 76], ["E", "ARCHIVE", -26, 26], ["F", "READING ROOM", 6, 26]]
	for side: float in [-0.9, 0.9]:
		_l(-36 - side, 58 + side, 24, 58 + side, 0.4, 0.0)
		_l(-26, 42 + side, 40 + side, 42 + side, 0.4, 0.0)
		_l(40 + side, 42 + side, 40 + side, 88, 0.4, 0.0)
		_l(24, 58 + side, 40 - side, 58 + side, 0.4, 0.0)
	for stop: Array in stops:
		var x: float = stop[2]
		var y: float = stop[3]
		var main := 58.0 if y > 50 else 42.0
		_l(x - 0.9, main, x - 0.9, y, 0.4, 0.0)
		_l(x + 0.9, main, x + 0.9, y, 0.4, 0.0)
		_c(x, y, 4.2, 0.0)
		_c(x, y, 3.6, 1.0)
		_t(stop[0], x, y + 1.7, 5, 0.0)
		_t(stop[1], x, y + (8.6 if y > 50 else -6.4), 2.3, 0.0)
	_room(32, 86, 17, 9, "BLOWER, 3 H.P.")
	# A branch that goes up off the sheet.
	for side: float in [-0.9, 0.9]:
		for i: int in 11:
			_l(36 + side, 41 - i * 3.4, 36 + side, 39 - i * 3.4, 0.4, 0.0)
	_t("TO G", 42, 9, 3, 0.0)
	_t("not in contract", 45, 12.4, 2.2, 0.0, "sign_light")
	_wall([35, 6, 36, 3, 37, 6], 0.4)


func _draw_plan_section() -> void:
	for i: int in 6:
		var y := 90.0 - i * 15
		_l(-50, y, 50, y, 1.4, 0.0)
		_l(-50, y + 2, 50, y + 2, 0.4, 0.0)
		_t(str([25, 26, 27, 28, 29, 30][i]) if i < 5 else "30", 55, y - 5.6, 5, 0.0, "bold")
	for x: float in [-48.0, -24.0, 24.0, 48.0]:
		_l(x, 6, x, 94, 1.2, 0.0)
	_r(-9, 6, 0.6, 88, 0.0)
	_r(9, 6, 0.6, 88, 0.0)
	_room(-7, 58.4, 14, 11, "CAR 2")
	_l(0, 58, 0, 6, 0.4, 0.0)
	_dimension(-40, 75, -40, 60, "")
	_t("13'-0\"", -36, 68, 2.4, 0.0, "sign_light")
	for i: int in 13:
		_wall([26 + i * 1.6, 75 - i * 1.15, 27.6 + i * 1.6, 75 - i * 1.15, 27.6 + i * 1.6, 73.85 - i * 1.15], 0.4)
	# A landing between floors, dimensioned but not explained.
	_l(-9, 60, -22, 60, 0.5, 0.0)
	_l(-9, 61.4, 9, 61.4, 0.9, 0.0)
	_t("LANDING 26\u00bd", -15.4, 57.6, 2.4, 0.0)
	_bow(-15.6, 57, 8, 0, 360, 0.35, 0.0)
	_t("see R-7", -31, 54, 3.2, 0.0, "hand")


func _draw_plan_window() -> void:
	_room(-46, 10, 40, 78)
	_room(-42, 14, 32, 36)
	_room(-42, 50, 32, 34)
	_l(-26, 14, -26, 84, 0.5, 0.0)
	_dimension(-46, 93, -6, 93, "4'-6\"")
	_t("ELEVATION", -26, 98.5, 2.8, 0.0)
	_wall([10, 14, 24, 14, 24, 20, 18, 20, 18, 78, 24, 78, 24, 86, 6, 86, 6, 80, 10, 80, 10, 14], 0.8)
	for i: int in 13:
		_l(10, 18 + i * 4.8, 18, 22 + i * 4.8, 0.25, 0.0)
	_l(21, 20, 21, 78, 0.5, 0.0)
	_t("SECTION A-A", 16, 98.5, 2.8, 0.0)
	_t("glass", 28, 40, 3.4, 0.0, "hand", -1)
	_t("lamp, always on", 28, 60, 3.4, 0.0, "hand", -1)
	_l(27, 59, 22, 56, 0.3, 0.0)
	_star(21, 55, 3, 0.0)


func _draw_plan_revisions() -> void:
	var rows := [["R-1", "10-17-31", "As opened", "H.V."], ["R-2", "03-02-38", "Partition moved 1 ft. north", "H.V."], ["R-3", "10-17-47", "Partition found 1 ft. further north", "H.V."],
			["R-4", "11-12-65", "Emergency circuit traced. No source found", "H.V."], ["R-5", "06-20-72", "Dropped ceiling, 26", "R.T."], ["R-6", "07-15-77", "Emergency circuit traced again. Same result", "R.T."],
			["R-7", "", "Landing. Do not show on tenant copies", ""], ["R-8", "10-17-86", "As left", ""]]
	_t("REVISIONS", 0, 14, 7, 0.0)
	for i: int in rows.size():
		var y := 24.0 + i * 8.6
		_l(-56, y + 3, 56, y + 3, 0.3, 0.0)
		_t(rows[i][0], -54, y, 4, 0.0, "sign", -1)
		_t(rows[i][1], -40, y, 4, 0.0, "typed", -1)
		_t(rows[i][2], -16, y, 3.6, 0.0, "hand" if i > 1 else "typed", -1)
		_t(rows[i][3], 54, y, 4, 0.0, "hand", 1)
