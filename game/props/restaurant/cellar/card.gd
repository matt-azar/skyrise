class_name RestCellarCard
extends Control
## A menu card as the office press prints it: a title, a motto, a border and an ornament.

const SIZE := Vector2i(420, 620)
const INK := Color("1d1a18")
const PEACOCK := Color("14565c")
const DULL := Color("8d8372")
const BORDERS: Array[String] = ["Whiplash", "Double rule", "Pearls", "Peacock eyes"]
const ORNAMENTS: Array[String] = ["Lily", "Oyster", "Key", "Empty chair", "Two stars and a gap", "Cloche"]

var title := "Personne"
var motto := "Everything is ready."
var border := 0
var ornament := 0
var lit := -1 ## The part being set, from 0 to 3, which is drawn in color.
var inked := true
var caret := false


func _init() -> void:
	size = SIZE


func show_card(card: Dictionary, part := -1, is_inked := true, with_caret := false) -> void:
	title = String(card.get("title", title))
	motto = String(card.get("motto", motto))
	border = clampi(int(card.get("border", 0)), 0, BORDERS.size() - 1)
	ornament = clampi(int(card.get("ornament", 0)), 0, ORNAMENTS.size() - 1)
	lit = part
	inked = is_inked
	caret = with_caret
	queue_redraw()


func _color(part: int) -> Color:
	if lit == part:
		return Color("a8431f")
	return (PEACOCK if part in [0, 2] else INK) if inked else DULL


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("f3ecd9") if inked else Color("cfc6b2"))
	_draw_border(_color(2))
	var points := 64
	var script := Lettering.font("script")
	var shown := title + ("_" if caret and lit == 0 else "")
	while script.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > SIZE.x - 100 and points > 18:
		points -= 2
	_line(script, shown, 128, points, _color(0))
	_line(Lettering.font("serif_italic"), motto + ("_" if caret and lit == 1 else ""), 172, 22, _color(1))
	_draw_ornament(Vector2(SIZE.x / 2.0, 240), _color(3))
	var y := 330.0
	for course: String in Personne.COURSES:
		_line(Lettering.font("serif"), Personne.COURSES[course][0], y, 22, _color(4))
		y += 31.0
	_line(Lettering.font("serif_italic"), "At eight o'clock", y + 14.0, 18, _color(4))


func _line(font: Font, text: String, y: float, points: int, color: Color) -> void:
	while font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > SIZE.x - 90 and points > 10:
		points -= 1
	draw_string(font, Vector2(40, y), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 80, points, color)


func _draw_border(ink: Color) -> void:
	var edge := Rect2(22, 22, SIZE.x - 44, SIZE.y - 44)
	match border:
		0:
			for flip: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var middle := Vector2(SIZE) / 2.0
				for stem: float in [0.0, 12.0]:
					var line := PackedVector2Array()
					for i: int in 33:
						var t := i / 32.0
						var at := Vector2(-middle.x + 26.0 + stem + 14.0 * sin(t * PI), -t * (middle.y - 60.0)) if t < 0.72 else Vector2.ZERO
						if t >= 0.72:
							var turn := (t - 0.72) / 0.28 * PI * (1.5 - stem * 0.03)
							var from := Vector2(-middle.x + 26.0 + stem + 14.0 * sin(0.72 * PI), -0.72 * (middle.y - 60.0))
							at = from + Vector2(1.0 - cos(turn), -sin(turn)) * (46.0 - stem)
						line.append(middle + at * flip)
					draw_polyline(line, ink, 3.0 - stem * 0.1, true)
			draw_line(Vector2(130, 34), Vector2(SIZE.x - 130, 34), ink, 2.0)
			draw_line(Vector2(130, SIZE.y - 34), Vector2(SIZE.x - 130, SIZE.y - 34), ink, 2.0)
		1:
			draw_rect(edge, ink, false, 5.0)
			draw_rect(edge.grow(-10), ink, false, 1.5)
		2:
			for i: int in 27:
				for y: float in [edge.position.y, edge.end.y]:
					draw_circle(Vector2(edge.position.x + i * edge.size.x / 26.0, y), 4.5, ink)
			for i: int in 40:
				for x: float in [edge.position.x, edge.end.x]:
					draw_circle(Vector2(x, edge.position.y + i * edge.size.y / 39.0), 4.5, ink)
		3:
			draw_rect(edge.grow(-12), ink, false, 1.5)
			for i: int in 9:
				for y: float in [edge.position.y + 2, edge.end.y - 2]:
					_eye(Vector2(edge.position.x + 8 + i * (edge.size.x - 16) / 8.0, y), ink)
			for i: int in 12:
				for x: float in [edge.position.x + 2, edge.end.x - 2]:
					_eye(Vector2(x, edge.position.y + 45 + i * (edge.size.y - 90) / 11.0), ink)


func _eye(at: Vector2, ink: Color) -> void:
	draw_circle(at, 9.0, ink)
	draw_circle(at, 6.0, Color("f3ecd9"))
	draw_circle(at, 3.4, ink)


func _petal(at: Vector2, way: float, long: float, wide: float, ink: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 17:
		var t := i / 8.0
		var up := t if t <= 1.0 else 2.0 - t
		points.append(at + Vector2((1.0 if t <= 1.0 else -1.0) * sin(up * PI) * wide, -up * long).rotated(way))
	points.remove_at(16)
	draw_colored_polygon(points, ink)


func _star(at: Vector2, size_: float, ink: Color, full := true) -> void:
	var points := PackedVector2Array()
	for i: int in 11:
		points.append(at + Vector2.UP.rotated(i * PI / 5.0) * size_ * (1.0 if i % 2 == 0 else 0.42))
	if full:
		points.remove_at(10)
		draw_colored_polygon(points, ink)
	else:
		draw_polyline(points, ink, 2.0, true)


func _draw_ornament(at: Vector2, ink: Color) -> void:
	match ornament:
		0:
			for i: int in 5:
				_petal(at + Vector2(0, 24), (i - 2) * 0.55, 62.0 - absf(i - 2.0) * 9.0, 9.0, ink)
			draw_line(at + Vector2(0, 24), at + Vector2(0, 44), ink, 4.0)
		1:
			for i: int in 4:
				draw_arc(at + Vector2(0, 4 + i * 3), 34.0 - i * 8.0, 0, TAU, 28, ink, 3.0 - i * 0.4, true)
			draw_circle(at + Vector2(4, 14), 6.0, ink)
		2:
			draw_arc(at + Vector2(-34, 0), 14.0, 0, TAU, 24, ink, 5.0, true)
			draw_line(at + Vector2(-20, 0), at + Vector2(46, 0), ink, 5.0)
			for x: float in [30.0, 42.0]:
				draw_line(at + Vector2(x, 0), at + Vector2(x, 16), ink, 6.0)
		3:
			draw_polyline(PackedVector2Array([at + Vector2(-16, 44), at + Vector2(-17, 6), at + Vector2(-22, -20), at + Vector2(-12, -42), at + Vector2(4, -44), at + Vector2(8, -30), at + Vector2(-2, -8), at + Vector2(-17, 6)]), ink, 4.0, true)
			draw_line(at + Vector2(-20, 7), at + Vector2(24, 7), ink, 7.0)
			draw_line(at + Vector2(20, 7), at + Vector2(23, 44), ink, 4.0)
		4:
			_star(at + Vector2(-46, 0), 20.0, ink)
			_star(at, 20.0, ink)
			_star(at + Vector2(46, 0), 20.0, ink, false)
		5:
			var dome := PackedVector2Array()
			for i: int in 21:
				dome.append(at + Vector2(-cos(i * PI / 20.0) * 42.0, 20.0 - sin(i * PI / 20.0) * 38.0))
			draw_colored_polygon(dome, ink)
			draw_circle(at + Vector2(0, -24), 6.0, ink)
			draw_line(at + Vector2(-52, 27), at + Vector2(52, 27), ink, 5.0)
