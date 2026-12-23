class_name MagazineArt
extends Control
## Flat illustrations for magazines, drawn in the magazine's own colors.

var kind: String

var _paper: Color
var _ink: Color
var _accent: Color
var _random := RandomNumberGenerator.new()


func _init(new_kind: String, paper: Color, ink: Color, accent: Color) -> void:
	kind = new_kind
	_paper = paper
	_ink = ink
	_accent = accent
	clip_contents = true


func _draw() -> void:
	_random.seed = 11
	draw_rect(Rect2(Vector2.ZERO, size), backdrop())
	call("_draw_" + kind)


func backdrop() -> Color:
	return _ink.lerp(_accent, 0.35)


## A point given as a share of the picture's width and height.
func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size


func _box(x: float, y: float, wide: float, high: float, tint: Color) -> void:
	draw_rect(Rect2(_at(x, y), Vector2(wide, high) * size), tint)


func _shape(points: Array[Vector2], tint: Color) -> void:
	var scaled := PackedVector2Array()
	for point: Vector2 in points:
		scaled.append(point * size)
	draw_colored_polygon(scaled, tint)


func _unit() -> float:
	return minf(size.x, size.y)


func _draw_skyline() -> void:
	draw_circle(_at(0.72, 0.42), _unit() * 0.17, _accent)
	for layer: int in 3:
		var tint := _ink.lerp(_accent, 0.24 - 0.12 * layer)
		var x := -0.02
		while x < 1.0:
			var wide := _random.randf_range(0.07, 0.15)
			var top := _random.randf_range(0.4, 0.62) + 0.09 * layer
			_box(x, top, wide, 1.0 - top, tint)
			if layer == 2:
				for i: int in 7:
					if _random.randf() < 0.35:
						_box(x + wide * _random.randf_range(0.15, 0.75), top + 0.03 + i * 0.035, 0.012, 0.014, _paper)
			x += wide + 0.008


func _draw_water_tower() -> void:
	draw_circle(_at(0.5, 0.5), _unit() * 0.42, _accent)
	_shape([Vector2(0.36, 0.3), Vector2(0.5, 0.12), Vector2(0.64, 0.3)], _paper)
	_box(0.38, 0.3, 0.24, 0.32, _paper)
	for i: int in 4:
		_box(0.38, 0.35 + i * 0.07, 0.24, 0.008, _ink)
	for x: float in [0.39, 0.46, 0.53, 0.6]:
		_box(x, 0.62, 0.012, 0.24, _paper)
	draw_line(_at(0.39, 0.84), _at(0.61, 0.64), _paper, 5.0, true)
	draw_line(_at(0.61, 0.84), _at(0.39, 0.64), _paper, 5.0, true)
	_box(0, 0.86, 1, 0.14, _ink)


func _draw_elevator() -> void:
	_box(0.3, 0.08, 0.4, 0.92, _ink)
	_box(0.33, 0.14, 0.34, 0.86, _paper)
	_box(0.33, 0.14, 0.12, 0.86, _accent)
	_box(0.55, 0.14, 0.12, 0.86, _accent)
	draw_circle(_at(0.5, 0.05), _unit() * 0.025, _paper)
	draw_circle(_at(0.78, 0.5), _unit() * 0.035, _paper)
	draw_circle(_at(0.78, 0.62), _unit() * 0.035, _accent)


func _draw_windows() -> void:
	for row: int in 5:
		for column: int in 9:
			var lit := row == 1 and column == 6
			_box(0.045 + column * 0.104, 0.07 + row * 0.18, 0.075, 0.13, _accent.lightened(0.5) if lit else _ink)


func _draw_soup() -> void:
	var middle := _at(0.5, 0.56)
	var reach := _unit() * 0.36
	draw_circle(middle, reach * 1.18, _paper.darkened(0.12))
	draw_circle(middle, reach, _paper)
	draw_circle(middle, reach * 0.84, _accent)
	for i: int in 9:
		var spot := Vector2.from_angle(i * 2.4) * reach * _random.randf_range(0.2, 0.62)
		draw_arc(middle + spot, reach * 0.12, i, i + 4.2, 18, _paper, reach * 0.03, true)
	draw_line(middle + Vector2(reach * 0.5, -reach * 0.5), middle + Vector2(reach * 1.35, -reach * 1.3), _ink, reach * 0.09, true)


func _draw_lamp() -> void:
	_shape([Vector2(0.4, 0.42), Vector2(0.6, 0.42), Vector2(0.86, 0.9), Vector2(0.14, 0.9)], _accent)
	_shape([Vector2(0.42, 0.2), Vector2(0.58, 0.2), Vector2(0.66, 0.42), Vector2(0.34, 0.42)], _paper)
	_box(0.49, 0.42, 0.02, 0.44, _ink)
	_box(0.42, 0.85, 0.16, 0.03, _ink)
	_box(0, 0.88, 1, 0.12, _ink)


func _draw_clock() -> void:
	var middle := _at(0.5, 0.52)
	var reach := _unit() * 0.36
	draw_circle(middle, reach * 1.1, _ink)
	draw_circle(middle, reach, _paper)
	for hour: int in 12:
		var way := Vector2.from_angle(TAU * hour / 12.0)
		draw_line(middle + way * reach * 0.8, middle + way * reach * 0.92, _ink, reach * 0.03, true)
	draw_line(middle, middle + Vector2.from_angle(-2.45) * reach * 0.48, _ink, reach * 0.06, true)
	draw_line(middle, middle + Vector2.from_angle(-0.6) * reach * 0.72, _ink, reach * 0.04, true)
	draw_circle(middle, reach * 0.06, _accent)


func _draw_plant() -> void:
	_box(0.12, 0.06, 0.76, 0.72, _accent)
	_box(0.49, 0.06, 0.02, 0.72, _ink)
	_box(0, 0.78, 1, 0.22, _ink)
	_shape([Vector2(0.41, 0.6), Vector2(0.59, 0.6), Vector2(0.56, 0.86), Vector2(0.44, 0.86)], _paper)
	var root := _at(0.5, 0.6)
	for i: int in 9:
		var tip := root + Vector2.from_angle(-PI / 2.0 + (i - 4) * 0.33) * _unit() * _random.randf_range(0.26, 0.42)
		draw_line(root, tip, _ink, 5.0, true)
		draw_circle(tip, _unit() * 0.055, _ink.lerp(_paper, 0.25))


func _draw_glasshouse() -> void:
	draw_circle(_at(0.76, 0.24), _unit() * 0.11, _accent)
	var glass := _paper.lerp(_accent, 0.12)
	var left := size.x * 0.5 - _unit() * 0.52
	var wide := _unit() * 1.04
	# A dome over a wide lower house, with a tree inside.
	var dome := PackedVector2Array()
	for i: int in 25:
		dome.append(Vector2(size.x * 0.5, size.y * 0.5) + Vector2.from_angle(PI + PI * i / 24.0) * Vector2(wide * 0.27, size.y * 0.36))
	draw_colored_polygon(dome, glass)
	draw_rect(Rect2(left + wide * 0.23, size.y * 0.5, wide * 0.54, size.y * 0.14), glass)
	draw_rect(Rect2(left, size.y * 0.62, wide, size.y * 0.26), glass)
	var foot := Vector2(size.x * 0.5, size.y * 0.88)
	draw_line(foot, foot - Vector2(0, size.y * 0.42), _ink, _unit() * 0.035, true)
	for i: int in 26:
		var way := Vector2.from_angle(_random.randf_range(0, TAU)) * _random.randf_range(0.0, 1.0)
		draw_circle(foot - Vector2(0, size.y * 0.5) + way * Vector2(wide * 0.17, size.y * 0.17), _unit() * _random.randf_range(0.02, 0.05), _ink.lerp(_paper, _random.randf_range(0.1, 0.35)))
	for i: int in 9:
		var x := left + wide * i / 8.0
		draw_line(Vector2(x, size.y * 0.62), Vector2(x, size.y * 0.88), _ink, 3.0, true)
	for i: int in [1, 2, 3, 4, 5]:
		var top := dome[i * 4]
		draw_line(Vector2(lerpf(top.x, size.x * 0.5, 0.0), size.y * 0.5), top, _ink, 3.0, true)
		draw_line(Vector2(top.x, size.y * 0.5), Vector2(top.x, size.y * 0.62), _ink, 3.0, true)
	draw_polyline(dome, _ink, 6.0, true)
	for y: float in [0.5, 0.62, 0.75]:
		var share := 0.27 if y == 0.5 else 0.52
		draw_line(Vector2(size.x * 0.5 - wide * share, size.y * y), Vector2(size.x * 0.5 + wide * share, size.y * y), _ink, 5.0, true)
	draw_line(Vector2(size.x * 0.5, size.y * 0.14), Vector2(size.x * 0.5, size.y * 0.06), _ink, 5.0, true)
	_box(0, 0.88, 1, 0.12, _ink)


func _draw_fern() -> void:
	draw_circle(_at(0.5, 0.5), _unit() * 0.4, _accent)
	for frond: int in 5:
		var at := _at(0.5, 0.97)
		var turn := -PI / 2.0 + (frond - 2) * 0.42
		var curl := (frond - 2) * 0.05
		var stride := _unit() * (0.058 if frond == 2 else 0.05)
		for i: int in 16:
			var next := at + Vector2.from_angle(turn) * stride
			draw_line(at, next, _paper, _unit() * 0.012, true)
			var long := _unit() * 0.13 * sin(PI * minf((i + 2.0) / 17.0, 1.0))
			for side: float in [-1.0, 1.0]:
				var way := Vector2.from_angle(turn + side * 1.1)
				var across := way.orthogonal() * long * 0.15
				draw_colored_polygon(PackedVector2Array([next, next + way * long * 0.4 + across, next + way * long, next + way * long * 0.4 - across]), _paper)
			at = next
			turn += curl + (0.02 if frond == 2 else 0.0)
