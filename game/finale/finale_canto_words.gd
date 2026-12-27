class_name FinaleCantoWords
extends Control
## Sets the name and some lines of a canto, white on black, for FinaleCanto to cut.

const DOTS := FinaleCanto.DOTS
const LARGEST := 0.056 ## Of the type, in meters.
const SMALLEST := 0.037 ## Longer lines are parted.
const STEP := 1.27 ## From one line to the next.
const GAP := 0.55 ## Between tercets.
const INDENT := 0.55 ## Of a tercet's second and third lines.
const ON := 1.5 ## Of what is left of a line that was parted.

var part := ""
var heading := ""
var rows: Array[Dictionary] = [] ## {"text", "at": Vector2, in dots}
var points := 0

var _head := 0.0
var _type: FontVariation


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func lay_out(of: String, canto: int, count: int, meters: Vector2, head: float, from := 0) -> void:
	part = of
	size = meters * DOTS
	_head = head * DOTS
	heading = FinalePoem.name_of(canto).to_upper()
	_type = FontVariation.new()
	_type.base_font = Lettering.font("garamond")
	_type.variation_embolden = 0.5 # A chisel is wider than a pen.
	var all := FinalePoem.lines(part, canto)
	var shown: Array = all.slice(from, from + count)
	var room := size - Vector2(0, _head)
	points = int(LARGEST * DOTS)
	while points > SMALLEST * DOTS and (_widest(shown) > room.x or _set_rows(shown, room.x) > room.y):
		points -= 1
	while _set_rows(shown, room.x) > room.y and points > 10:
		points -= 1
	# The words stand in the middle as one block, a little high.
	var widest := 0.0
	for row: Dictionary in rows:
		widest = maxf(widest, (row.at as Vector2).x + _long(row.text))
	var shift := Vector2((size.x - widest) / 2.0, _head + (room.y - _set_height()) * 0.3)
	for row: Dictionary in rows:
		row.at += shift


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var middle := size.x / 2.0
	var tall := roundi(0.076 * DOTS)
	var spaced := _type.duplicate() as FontVariation
	spaced.spacing_glyph = roundi(tall * 0.14)
	var wide := spaced.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x - spaced.spacing_glyph
	var foot := _head - 0.075 * DOTS
	draw_string(spaced, Vector2(middle - wide / 2.0, foot), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, tall)
	var under := foot + 0.035 * DOTS
	var line := 0.0028 * DOTS
	match part:
		"inferno":
			draw_rect(Rect2(middle - wide / 2.0, under, wide, line), Color.WHITE)
		"purgatorio": # The seven marks, or steps.
			for i: int in 7:
				var at := Vector2(middle + (i - 3) * 0.032 * DOTS, under)
				draw_colored_polygon([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)], Color.WHITE)
		"paradiso":
			_star(Vector2(middle, foot - 0.155 * DOTS), 0.052 * DOTS, 16)
			for side: float in [-1.0, 1.0]:
				_star(Vector2(middle + side * 0.115 * DOTS, foot - 0.105 * DOTS), 0.017 * DOTS, 8)
				_star(Vector2(middle + side * (wide / 2.0 + 0.045 * DOTS), foot - 0.022 * DOTS), 0.013 * DOTS, 8)
			draw_rect(Rect2(middle - 0.3 * DOTS, under, 0.6 * DOTS, line), Color.WHITE)
	for row: Dictionary in rows:
		draw_string(_type, row.at, row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points)


## A star whose rays are long and short by turns.
func _star(at: Vector2, long: float, rays: int) -> void:
	for i: int in rays:
		var way := Vector2.from_angle(TAU * i / rays - PI / 2.0)
		var side := way.orthogonal() * long * 0.09
		var reach := long * (1.0 if i % 2 == 0 else 0.62)
		draw_colored_polygon([at + way * long * 0.3 + side, at + way * reach, at + way * long * 0.3 - side], Color.WHITE)
	draw_circle(at, long * 0.24, Color.WHITE)


func _long(text: String) -> float:
	return _type.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x


func _widest(shown: Array) -> float:
	var out := 0.0
	for i: int in shown.size():
		out = maxf(out, _long(shown[i]) + (INDENT * points if i % 3 > 0 else 0.0))
	return out


## Sets the lines from the top at the size that `points` says, and gives their height.
func _set_rows(shown: Array, wide: float) -> float:
	rows.clear()
	var y := points * 0.8
	for i: int in shown.size():
		if i > 0:
			y += points * (STEP + (GAP if i % 3 == 0 else 0.0))
		var x := INDENT * points if i % 3 > 0 else 0.0
		var rest := String(shown[i])
		while x + _long(rest) > wide and " " in rest:
			var fits := rest
			while x + _long(fits) > wide and " " in fits:
				fits = fits.left(fits.rfind(" "))
			rows.append({"text": fits, "at": Vector2(x, y)})
			rest = rest.substr(fits.length() + 1)
			x = (INDENT + ON) * points
			y += points * STEP
		rows.append({"text": rest, "at": Vector2(x, y)})
	return _set_height()


func _set_height() -> float:
	return (rows[-1].at as Vector2).y - (rows[0].at as Vector2).y + points if not rows.is_empty() else 0.0
