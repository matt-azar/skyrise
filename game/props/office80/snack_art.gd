class_name Office80SnackArt
extends Control
## Paints one snack's wrapper from its entry in data/office80/breaks_snacks.json.

var _product: Dictionary
var _room: Vector2 # The part of the cell the wrapper shows.
var _paper: Color
var _second: Color
var _ink: Color


static func sheet() -> Control:
	var all := Control.new()
	var products := Office80Snack.products()
	for i: int in products.size():
		var one := Office80SnackArt.new()
		one._product = products[i]
		one.position = Vector2(i % Office80Snack.ACROSS, i / Office80Snack.ACROSS) * Vector2(Office80Snack.CELL)
		one.size = Office80Snack.CELL
		one.clip_contents = true
		all.add_child(one)
	return all


func _draw() -> void:
	_room = Office80Snack.SHAPES[String(_product.shape)][1]
	_paper = Color(String(_product.colors[0]))
	_second = Color(String(_product.colors[1]))
	_ink = Color(String(_product.colors[2]))
	draw_rect(Rect2(Vector2.ZERO, Vector2(Office80Snack.CELL)), _paper)
	if _room.x > 200.0:
		_pattern(_room)
		_front(_room)
	else: # Bars are printed along their length.
		draw_set_transform(Vector2(0, _room.y), -PI / 2.0)
		var along := Vector2(_room.y, _room.x)
		_pattern(along)
		_lengthwise(along)
	draw_set_transform(Vector2.ZERO)
	for y: float in [0.0, _room.y - 14.0]: # Crimped seams.
		draw_rect(Rect2(0, y, _room.x, 14), _paper.darkened(0.15))
		for x: int in range(0, int(_room.x), 8):
			draw_rect(Rect2(x, y, 3, 14), Color(1, 1, 1, 0.3))


func _pattern(area: Vector2) -> void:
	var middle := area * Vector2(0.5, 0.62)
	match String(_product.pattern):
		"rays":
			for i: int in 18:
				var a := TAU * i / 18.0
				draw_colored_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(a) * 700.0, middle + Vector2.from_angle(a + TAU / 36.0) * 700.0]), _second)
		"stripes":
			for x: int in range(0, int(area.x), int(area.x / 5.0) + 1):
				draw_rect(Rect2(x, 0, area.x / 10.0, area.y), _second)
		"checks":
			for y: int in range(0, int(area.y / 32.0) + 1):
				for x: int in range(y % 2, int(area.x / 32.0) + 1, 2):
					draw_rect(Rect2(x * 32, y * 32, 32, 32), _second)
		"dots":
			for y: int in range(0, int(area.y / 44.0) + 1):
				for x: int in range(0, int(area.x / 44.0) + 1):
					draw_circle(Vector2(x * 44 + (y % 2) * 22, y * 44), 11, _second, true, -1.0, true)
		"bands": # The decade's three diagonal stripes.
			for i: int in 3:
				var x := area.x * (0.35 + i * 0.16)
				draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + area.x * 0.11, 0), Vector2(x + area.x * 0.11 - area.y * 0.4, area.y), Vector2(x - area.y * 0.4, area.y)]), _second.lerp(_ink, i * 0.3))
		"sunset":
			for i: int in 7:
				var y := area.y * (0.48 + i * 0.08)
				draw_rect(Rect2(0, y, area.x, area.y * 0.012 * (i + 1)), _second)
			draw_circle(Vector2(area.x / 2.0, area.y * 0.5), area.x * 0.36, _second.lightened(0.25), true, -1.0, true)
		"bolts":
			for i: int in 4:
				var o := Vector2(area.x * (0.02 + 0.27 * i), area.y * (0.4 if i % 2 else 0.5))
				draw_colored_polygon(PackedVector2Array([o + Vector2(50, 0), o + Vector2(0, 90), o + Vector2(34, 90), o + Vector2(14, 180), o + Vector2(80, 66), o + Vector2(44, 66)]), _second)
		"stars":
			for i: int in 26:
				_star(Vector2(fposmod(i * 137.5, area.x), fposmod(i * 83.3, area.y)), 7.0 + i % 4 * 5.0, _second)
		"split":
			draw_colored_polygon(PackedVector2Array([Vector2(0, area.y * 0.55), Vector2(area.x, area.y * 0.38), area, Vector2(0, area.y)]), _second)
		"rings":
			for i: int in range(9, 0, -1):
				draw_circle(middle, i * area.length() * 0.075, _second if i % 2 else _paper, true, -1.0, true)


func _front(area: Vector2) -> void:
	_foods(Vector2(area.x * 0.5, area.y * 0.67), minf(area.x, area.y) * 0.3)
	var lines := String(_product.name).split(" ") if (_product.name as String).length() > 9 else PackedStringArray([_product.name])
	draw_set_transform(Vector2(area.x / 2.0, area.y * 0.25), -0.12)
	for i: int in lines.size():
		_name(lines[i], Vector2(0, (i - (lines.size() - 1) / 2.0) * 72.0), area.x * 0.9, 84)
	draw_set_transform(Vector2.ZERO)
	_small(String(_product.what), Vector2(area.x / 2.0, area.y * 0.9), 25, area.x * 0.9)
	draw_circle(Vector2(area.x * 0.83, area.y * 0.47), 32, _ink, true, -1.0, true)
	var burst := Office80Breaks.font("sign")
	draw_string(burst, Vector2(area.x * 0.83 - 40, area.y * 0.47 + 9), String(_product.get("burst", "NEW!")), HORIZONTAL_ALIGNMENT_CENTER, 80, 25, _paper)


func _lengthwise(area: Vector2) -> void:
	_foods(Vector2(area.x * 0.84, area.y * 0.5), area.y * 0.3)
	draw_set_transform_matrix(Transform2D(-PI / 2.0, Vector2(0, _room.y)) * Transform2D(-0.05, Vector2(area.x * 0.4, area.y * 0.42)))
	_name(String(_product.name), Vector2.ZERO, area.x * 0.66, 92)
	draw_set_transform_matrix(Transform2D(-PI / 2.0, Vector2(0, _room.y)))
	_small(String(_product.what), Vector2(area.x * 0.4, area.y * 0.86), 19, area.x * 0.66)


func _name(text: String, at: Vector2, width: float, points: int) -> void:
	var font := Office80Breaks.font(String(_product.get("font", "round")))
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if wide > width:
		points = int(points * width / wide)
	wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var spot := at + Vector2(-wide / 2.0, points * 0.35)
	draw_string_outline(font, spot + Vector2(4, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 16, _ink.darkened(0.5))
	draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 14, _ink)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color("fff6dc") if _ink.get_luminance() < 0.6 else Color("8a1c14"))


func _small(text: String, at: Vector2, points: int, width: float) -> void:
	var font := Office80Breaks.font("sign")
	var wide := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x, width)
	draw_rect(Rect2(at.x - wide / 2.0 - 10, at.y - points * 0.62, wide + 20, points * 1.25), _ink)
	draw_string(font, at + Vector2(-width / 2.0, points * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, width, points, Color("fff6dc") if _ink.get_luminance() < 0.6 else Color("401008"))


func _foods(at: Vector2, reach: float) -> void:
	var food := Color(String(_product.food).get_slice(" ", 0))
	var dark := food.darkened(0.45)
	var light := food.lightened(0.35)
	for i: int in ([1] if _product.kind in ["swirl", "bar"] else [0, 2, 1]):
		var o := at + Vector2((i - 1) * reach * 0.85, absf(i - 1) * reach * 0.2)
		var r := reach * (0.75 if i == 1 else 0.6)
		match String(_product.kind):
			"chips":
				draw_set_transform(o, (i - 1) * 0.5, Vector2(1.0, 0.72))
				_blob(Vector2.ZERO, r, food, dark)
				for k: int in range(-2, 3):
					draw_line(Vector2(k * r * 0.33, -r * 0.7), Vector2(k * r * 0.33 + 5, r * 0.7), dark.lerp(food, 0.5), 5, true)
				draw_set_transform(Vector2.ZERO)
			"puffs", "corn":
				for k: int in 5:
					_blob(o + Vector2.from_angle(k * 1.3 + i) * r * 0.5, r * 0.45, food if k % 2 else light, dark)
			"pretzel":
				for side: float in [-1.0, 1.0]:
					draw_arc(o + Vector2(side * r * 0.42, -r * 0.1), r * 0.5, 0, TAU, 24, dark, r * 0.32, true)
					draw_arc(o + Vector2(side * r * 0.42, -r * 0.1), r * 0.5, 0, TAU, 24, food, r * 0.2, true)
				for k: int in 6:
					draw_circle(o + Vector2.from_angle(k) * r * 0.7, 3, Color.WHITE)
			"nuts":
				for k: int in 2:
					_blob(o + Vector2(-0.3 + k * 0.6, -0.3 + k * 0.5) * r, r * 0.5, food, dark)
			"cookie":
				_blob(o, r, food, dark)
				for k: int in 7:
					draw_circle(o + Vector2.from_angle(k * 2.4) * r * (0.2 + 0.09 * k), r * 0.11, dark.darkened(0.4), true, -1.0, true)
			"square":
				draw_rect(Rect2(o - Vector2.ONE * r * 0.7, Vector2.ONE * r * 1.4), dark)
				draw_rect(Rect2(o - Vector2.ONE * r * 0.62, Vector2.ONE * r * 1.24), food)
				for k: int in 9:
					draw_circle(o + Vector2(k % 3 - 1, k / 3 - 1) * r * 0.36, r * 0.06, dark, true, -1.0, true)
			"swirl":
				_blob(o, r * 1.2, food, dark)
				for k: int in 60:
					draw_circle(o + Vector2.from_angle(k * 0.3) * r * k / 58.0, r * 0.08, dark if k % 3 else light, true, -1.0, true)
			"mint":
				_blob(o, r * 0.75, food, dark)
				draw_circle(o, r * 0.28, dark.lightened(0.3), true, -1.0, true)
			"bar":
				draw_rect(Rect2(o - Vector2(r * 0.7, r * 1.1), Vector2(r * 1.4, r * 2.2)), dark)
				draw_rect(Rect2(o - Vector2(r * 0.55, r * 0.95), Vector2(r * 1.1, r * 1.9)), food)
				draw_rect(Rect2(o - Vector2(r * 0.55, r * 0.95), Vector2(r * 1.1, r * 0.4)), light)


func _blob(at: Vector2, radius: float, fill: Color, edge: Color) -> void:
	draw_circle(at, radius, edge, true, -1.0, true)
	draw_circle(at - Vector2(0, radius * 0.06), radius * 0.88, fill, true, -1.0, true)
	draw_circle(at - Vector2(radius * 0.3, radius * 0.35), radius * 0.2, fill.lightened(0.4), true, -1.0, true)


func _star(at: Vector2, radius: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(at + Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * radius * (1.0 if i % 2 == 0 else 0.42))
	draw_colored_polygon(points, tint)
