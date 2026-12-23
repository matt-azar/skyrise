class_name PressedPage
extends Control
## One page of the album: a flower pressed flat and browned by time, held by
## strips of paper, with its name and a line in someone's hand.
##
## Any kind and form of flower can be drawn. Known words choose the shape and
## colors; unknown ones get a shape of their own that is always the same.

const PAPER := Color("e8dec4")
const INK := Color("33405e")
const OLD_INK := Color("5a4030")
## Petal colors as they look once dry.
const DRY: Dictionary[String, Color] = {
	"poppy": Color("a8403a"), "foxglove": Color("8f5a86"), "moonflower": Color("d9d0b6"), "orchid": Color("9c5f8e"), "rose": Color("a34f5c"),
	"lily": Color("cdb78c"), "iris": Color("5f5a8c"), "bluebell": Color("6a70a0"), "daisy": Color("dcd2b8"), "marigold": Color("c07a2c"),
	"camellia": Color("b5606a"), "jasmine": Color("ddd4b4"), "hibiscus": Color("b04a4e"), "cactus": Color("bd5f7c"), "lavender": Color("7d739c"),
	"primrose": Color("cfb45e"), "tulip": Color("b3563f"), "violet": Color("65538c"), "begonia": Color("c07060"), "lotus": Color("cc9a9a"),
}
const FORMS: Array[String] = ["cup", "star", "daisy", "spire", "bells", "trumpet", "orchid"]
const HINTS: Dictionary[String, String] = {
	"poppy": "cup", "rose": "cup", "camellia": "cup", "tulip": "cup", "lotus": "daisy", "hibiscus": "cup", "foxglove": "spire", "lavender": "spire",
	"moonflower": "trumpet", "jasmine": "star", "lily": "star", "daisy": "daisy", "marigold": "daisy", "cactus": "daisy", "orchid": "orchid",
	"iris": "orchid", "bluebell": "bells", "bell": "bells", "fern": "frond", "frond": "frond", "ivy": "vine", "vine": "vine", "maidenhair": "frond",
}

## Drawing needs its fonts to stay loaded.
static var _fonts: Dictionary[String, Font] = {}

var _data: Dictionary
var _number: int
var _random := RandomNumberGenerator.new()
var _petal: Color
var _leaf := Color("6d7042")


func _init(data: Dictionary, number: int) -> void:
	_data = data
	_number = number
	size = PressedAlbum.DOTS


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	_random.seed = 40 + _number
	for i: int in 60: # Foxed by damp.
		var at := Vector2(_random.randf() * size.x, _random.randf() * size.y)
		draw_circle(at, _random.randf_range(1.5, 7.0), Color(0.55, 0.38, 0.18, _random.randf_range(0.03, 0.1)), true, -1.0, true)
	for i: int in 14: # Darker toward the edges.
		draw_rect(Rect2(Vector2.ONE * i * 3.0, size - Vector2.ONE * i * 6.0), Color(0.45, 0.32, 0.15, 0.022), false, 6.0)
	if _data.is_empty():
		return
	var kind := String(_data.get("kind", ""))
	_random.seed = hash(kind)
	_petal = _color(kind)
	var form := _form(kind, String(_data.get("form", "")))
	_random.seed = hash(kind + ":" + String(_data.get("form", ""))) + (_number if bool(_data.get("mine", false)) else 0)
	# The page took up a little color around the plant.
	for ghost: bool in [true, false]:
		var from := _random.state
		_plant(form, ghost)
		if ghost:
			_random.state = from
	_caption(form)


func _color(kind: String) -> Color:
	for word: String in DRY:
		if kind.contains(word):
			return DRY[word]
	return Color.from_hsv(wrapf(_random.randf_range(0.78, 1.16), 0.0, 1.0), _random.randf_range(0.3, 0.55), _random.randf_range(0.6, 0.78))


func _form(kind: String, form: String) -> String:
	if form in FORMS or form in ["frond", "vine", "empty"]:
		return form
	for word: String in HINTS:
		if kind.contains(word) or form.contains(word):
			return HINTS[word]
	return FORMS[_random.randi_range(0, FORMS.size() - 1)]


func _plant(form: String, ghost: bool) -> void:
	var shift := Vector2(9, 11) if ghost else Vector2.ZERO
	draw_set_transform(shift, 0.0, Vector2.ONE)
	match form:
		"empty":
			_nothing(ghost)
		"frond":
			_frond(ghost)
		"vine":
			_vine(ghost)
		_:
			_flower(form, ghost)
	draw_set_transform(Vector2.ZERO)


func _flower(form: String, ghost: bool) -> void:
	var stem := PackedVector2Array()
	var lean := _random.randf_range(-70.0, 70.0)
	for i: int in 24:
		var part := i / 23.0
		stem.append(Vector2(360 + lean * sin(part * 2.4) + 40.0 * (part - 0.5), lerpf(700, 275, part)))
	for i: int in 5:
		var at := stem[3 + i * 3]
		var side := -1.0 if i % 2 == 0 else 1.0
		_blade(at, (-PI / 2.0) + side * _random.randf_range(0.55, 1.0), _random.randf_range(130, 200) * (1.0 - i * 0.1), _random.randf_range(38, 56), _leaf, ghost, side * 0.5)
	_line(stem, 8.0, 5.0, _leaf.darkened(0.15), ghost)
	var top := stem[-1]
	var up := (stem[-1] - stem[-3]).angle()
	match form:
		"cup":
			for ring: int in 2:
				var count := 5 - ring
				for i: int in count:
					_petal_at(top, up + lerpf(-1.75, 1.75, float(i) / (count - 1)) * (1.0 - ring * 0.35), 165.0 - ring * 32.0, 150.0 - ring * 20.0, _petal, ghost)
			_dots(top, 34.0, 26, Color("3a2a22"), ghost)
		"star":
			for i: int in 6:
				_blade(top, up + TAU * i / 6.0 + 0.2, _random.randf_range(150, 175), 62, _petal, ghost, 0.12)
			for i: int in 6:
				var way := Vector2.from_angle(up + TAU * i / 6.0 + 0.5) * 66.0
				_line([top, top + way * 0.6, top + way], 2.5, 2.0, Color("8a6a34"), ghost)
				_dot(top + way, 6.0, Color("9a5a24"), ghost)
		"daisy":
			for i: int in 22:
				_blade(top, up + TAU * i / 22.0 + _random.randf_range(-0.05, 0.05), _random.randf_range(118, 142), 27, _petal, ghost, 0.05)
			_dot(top, 40.0, Color("93692c"), ghost)
			_dots(top, 36.0, 60, Color("6a4618"), ghost)
		"spire":
			for i: int in 13:
				var part := i / 12.0
				var at := stem[-1].lerp(stem[9], 1.0 - part) + Vector2(0, -70.0 * part)
				var side := -1.0 if i % 2 == 0 else 1.0
				_bell(at, PI / 2.0 - side * lerpf(0.75, 1.15, part), lerpf(92.0, 26.0, part), lerpf(56.0, 15.0, part), _petal, ghost)
			_line([stem[-1], stem[-1] + Vector2(0, -80)], 5.0, 3.0, _leaf.darkened(0.15), ghost)
		"bells":
			var arch := PackedVector2Array()
			for i: int in 16:
				var part := i / 15.0
				arch.append(top + Vector2(170.0 * part, -90.0 * sin(part * 2.3)))
			_line(arch, 5.0, 2.5, _leaf.darkened(0.15), ghost)
			for i: int in 6:
				var at := arch[3 + i * 2 + (1 if i > 3 else 0)]
				_line([at, at + Vector2(3, 18)], 2.5, 2.0, _leaf.darkened(0.15), ghost)
				_bell(at + Vector2(3, 16), PI / 2.0 + _random.randf_range(-0.2, 0.2), 88.0 - i * 7.0, 60.0 - i * 5.0, _petal, ghost)
		"trumpet":
			_petal_at(top + Vector2.from_angle(up + PI) * 20.0, up, 95.0, 46.0, _petal.darkened(0.12), ghost)
			var face := top + Vector2.from_angle(up) * 95.0
			var edge := PackedVector2Array()
			for i: int in 80:
				var turn := TAU * i / 80.0
				edge.append(face + Vector2(cos(turn) * 150.0, sin(turn) * 122.0) * (1.0 + 0.045 * cos(turn * 5.0) + 0.014 * sin(turn * 17.0)))
			_shape(edge, _petal, ghost)
			for i: int in 5:
				var ray := Vector2.from_angle(TAU * i / 5.0 + 0.32)
				_blade(face, ray.angle(), 128.0, 26.0, _petal.lerp(Color("a89a62"), 0.4), ghost, 0.0)
			_dot(face, 13.0, Color("8a7a3e"), ghost)
		"orchid":
			for turn: float in [0.0, 2.2, -2.2]:
				_petal_at(top, up + turn, 150.0, 58.0, _petal.lightened(0.12), ghost)
			for turn: float in [1.15, -1.15]:
				_petal_at(top, up + turn, 150.0, 128.0, _petal, ghost)
			_petal_at(top, up + PI, 108.0, 92.0, _petal.darkened(0.3), ghost)
			_dots(top + Vector2.from_angle(up + PI) * 45.0, 34.0, 22, Color("5a2038"), ghost)
			_dot(top, 14.0, Color("c0a050"), ghost)


func _frond(ghost: bool) -> void:
	var rib := PackedVector2Array()
	for i: int in 40:
		var part := i / 39.0
		rib.append(Vector2(300 + 190.0 * part * part, lerpf(715, 130, part)))
	for i: int in range(7, 38, 3):
		var part := i / 39.0
		for side: float in [-1.0, 1.0]:
			var way := (rib[i] - rib[i - 1]).angle() + side * lerpf(1.15, 0.7, part)
			var long := 205.0 * pow(1.0 - part, 0.75) * smoothstep(0.0, 0.3, part) * 1.3 * _random.randf_range(0.9, 1.05)
			var twig := PackedVector2Array([rib[i], rib[i] + Vector2.from_angle(way) * long])
			_line(twig, 2.5, 1.2, Color("4a3428"), ghost)
			var leaflets := maxi(roundi(long / 20.0), 2)
			for j: int in leaflets:
				var at := twig[0].lerp(twig[1], (j + 0.7) / leaflets)
				for face: float in [-1.0, 1.0]:
					_petal_at(at, way + face * 1.05, 25.0 - 8.0 * j / leaflets, 17.0 - 5.0 * j / leaflets, _leaf.lerp(Color("7f7a48"), _random.randf() * 0.5), ghost, false)
	_line(rib, 6.0, 2.0, Color("4a3428"), ghost)


func _vine(ghost: bool) -> void:
	var stem := PackedVector2Array()
	for i: int in 40:
		var part := i / 39.0
		stem.append(Vector2(330 + 120.0 * sin(part * 5.2), lerpf(720, 130, part)))
	_line(stem, 6.0, 3.0, Color("5c4a34"), ghost)
	for i: int in 9:
		var at := stem[3 + i * 4]
		var side := -1.0 if i % 2 == 0 else 1.0
		var way := (stem[4 + i * 4] - stem[2 + i * 4]).angle() + side * 1.0
		var stalk := at + Vector2.from_angle(way) * 42.0
		_line([at, stalk], 3.0, 2.0, Color("5c4a34"), ghost)
		var big := lerpf(98.0, 46.0, i / 8.0)
		var points := PackedVector2Array()
		for corner: Vector2 in [Vector2(0, 0), Vector2(-0.12, 0.4), Vector2(0.1, 0.72), Vector2(0.4, 0.42), Vector2(0.75, 0.62), Vector2(0.72, 0.28), Vector2(1.25, 0), Vector2(0.72, -0.28),
				Vector2(0.75, -0.62), Vector2(0.4, -0.42), Vector2(0.1, -0.72), Vector2(-0.12, -0.4)]:
			points.append(stalk + (corner * big).rotated(way))
		_shape(_soften(points), Color("56643c").lerp(Color("7a6a3a"), _random.randf() * 0.4), ghost)
		if not ghost:
			for turn: float in [0.0, 0.62, -0.62, 1.35, -1.35]:
				draw_line(stalk, stalk + Vector2.from_angle(way + turn) * big * (1.05 if turn == 0.0 else 0.72), Color(0.85, 0.82, 0.62, 0.55), 2.0, true)


## A page with only the mark of something long gone, shaped like a door.
func _nothing(ghost: bool) -> void:
	if ghost:
		return
	for i: int in 9:
		var grow := i * 3.0
		draw_rect(Rect2(Vector2(265 - grow, 230 - grow), Vector2(190, 400) + Vector2.ONE * grow * 2.0), Color(0.5, 0.36, 0.18, 0.032))
	draw_rect(Rect2(265, 230, 190, 400), Color(PAPER.lightened(0.25), 0.75))
	draw_circle(Vector2(432, 442), 7.0, Color(0.5, 0.36, 0.18, 0.4), true, -1.0, true)


func _petal_at(at: Vector2, way: float, long: float, wide: float, color: Color, ghost: bool, veins := true) -> void:
	var points := PackedVector2Array()
	var wave := _random.randf() * TAU
	for i: int in 25:
		var part := i / 24.0
		var half_wide := wide / 2.0 * pow(sin(PI * pow(part, 0.72)), 0.62) if part < 1.0 else 0.0
		points.append(Vector2(long * part * (1.0 + 0.018 * sin(part * 17.0 + wave)), half_wide))
	for i: int in range(23, 0, -1):
		points.append(Vector2(points[i].x, -points[i].y * (1.0 + 0.05 * sin(i + wave))))
	points = Transform2D(way, at) * points
	_shape(points, color.lerp(Color("8a6a40"), _random.randf_range(0.05, 0.25)), ghost)
	if veins and not ghost:
		for i: int in 9:
			var turn := (i - 4) / 4.0
			var vein := PackedVector2Array()
			for j: int in 8:
				var part := lerpf(0.05, 0.9 - absf(turn) * 0.16, j / 7.0)
				vein.append(at + Vector2(long * part, wide * 0.42 * turn * pow(sin(PI * pow(part, 0.72)), 0.62)).rotated(way))
			draw_polyline(vein, Color(color.darkened(0.45), 0.28), 1.6, true)


## A narrow leaf or petal with a middle vein.
func _blade(at: Vector2, way: float, long: float, wide: float, color: Color, ghost: bool, bend: float) -> void:
	var middle := PackedVector2Array()
	var pose := at
	for i: int in 17:
		middle.append(pose)
		pose += Vector2.from_angle(way + bend * i / 16.0) * long / 16.0
	var points := PackedVector2Array()
	for side: float in [1.0, -1.0]:
		for i: int in 17:
			var k := i if side > 0.0 else 16 - i
			var across := Vector2.from_angle(way + bend * k / 16.0 + PI / 2.0)
			points.append(middle[k] + across * side * wide / 2.0 * sin(PI * pow(k / 16.0, 0.8)))
	points.remove_at(points.size() - 1)
	points.remove_at(17)
	_shape(points, color.lerp(Color("8a6a40"), _random.randf_range(0.0, 0.3)), ghost)
	if not ghost:
		draw_polyline(middle, Color(color.darkened(0.4), 0.55), 2.2, true)
		for i: int in range(3, 15, 2):
			for side: float in [-1.0, 1.0]:
				var tip := Vector2.from_angle(way + bend * i / 16.0 + side * 0.75) * wide * 0.5 * sin(PI * pow(i / 16.0, 0.8))
				draw_line(middle[i], middle[i] + tip, Color(color.darkened(0.4), 0.28), 1.4, true)


func _bell(at: Vector2, way: float, long: float, wide: float, color: Color, ghost: bool) -> void:
	var points := PackedVector2Array()
	for corner: Vector2 in [Vector2(0, 0.1), Vector2(0.14, 0.32), Vector2(0.5, 0.36), Vector2(0.8, 0.42), Vector2(1.0, 0.62), Vector2(0.94, 0.3), Vector2(1.08, 0.0),
			Vector2(0.94, -0.3), Vector2(1.0, -0.62), Vector2(0.8, -0.42), Vector2(0.5, -0.36), Vector2(0.14, -0.32), Vector2(0, -0.1)]:
		points.append(at + (corner * Vector2(long, wide)).rotated(way))
	_shape(_soften(points), color.lerp(Color("8a6a40"), _random.randf_range(0.05, 0.25)), ghost)
	if not ghost:
		for turn: float in [-0.2, 0.0, 0.2]:
			draw_line(at + Vector2(long * 0.15, turn * wide * 0.6).rotated(way), at + Vector2(long * 0.85, turn * wide).rotated(way), Color(color.darkened(0.45), 0.3), 1.6, true)
	_dot(at, wide * 0.17, _leaf, ghost)


func _dots(at: Vector2, reach: float, count: int, color: Color, ghost: bool) -> void:
	for i: int in count:
		_dot(at + Vector2.from_angle(i * 2.39996) * reach * sqrt(float(i) / count), 3.4, color, ghost)


func _dot(at: Vector2, radius: float, color: Color, ghost: bool) -> void:
	if ghost:
		draw_circle(at, radius + 4.0, Color(0.5, 0.36, 0.18, 0.1), true, -1.0, true)
	else:
		draw_circle(at, radius, Color(color, 0.92), true, -1.0, true)


func _line(path: PackedVector2Array, thick: float, thin: float, color: Color, ghost: bool) -> void:
	for i: int in path.size() - 1:
		var wide := lerpf(thick, thin, float(i) / path.size())
		draw_line(path[i], path[i + 1], Color(0.5, 0.36, 0.18, 0.13) if ghost else color, wide + (5.0 if ghost else 0.0), true)
		if not ghost:
			draw_circle(path[i + 1], wide / 2.0, color, true, -1.0, true)


## Thin as tissue, with a darker rim where the juice dried.
func _shape(points: PackedVector2Array, color: Color, ghost: bool) -> void:
	if Geometry2D.triangulate_polygon(points).is_empty():
		return
	if ghost:
		draw_colored_polygon(points, Color(0.5, 0.36, 0.18, 0.11))
		return
	draw_colored_polygon(points, Color(color, 0.8))
	var rim := points.duplicate()
	rim.append(points[0])
	draw_polyline(rim, Color(color.darkened(0.35), 0.6), 2.4, true)


func _soften(points: PackedVector2Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	var count := points.size()
	for i: int in count:
		for j: int in 4:
			made.append(points[i].cubic_interpolate(points[(i + 1) % count], points[(i - 1 + count) % count], points[(i + 2) % count], j / 4.0))
	return made


func _caption(form: String) -> void:
	if form != "empty":
		for strip: Array in [[Vector2(350, 655), 0.12], [Vector2(372, 480), -0.2]]:
			var at: Vector2 = strip[0]
			if form == "vine":
				at.x += 30.0 if at.y > 600.0 else -60.0
			elif form == "frond":
				at.x -= 40.0
			draw_set_transform(at, strip[1])
			draw_rect(Rect2(-48, -9, 100, 20), Color(0.35, 0.25, 0.12, 0.18))
			draw_rect(Rect2(-50, -12, 100, 20), Color("f3ecd8"))
		draw_set_transform(Vector2.ZERO)
	var mine := bool(_data.get("mine", false))
	for id: String in ["serif", "serif_bold", "hand"]:
		if not _fonts.has(id):
			_fonts[id] = Lettering.font(id)
	var title := String(_data.get("name", ""))
	draw_line(Vector2(120, 762), Vector2(600, 762), Color(OLD_INK, 0.45), 2.0, true)
	if not title.is_empty():
		draw_string(_fonts["serif_bold"], Vector2(40, 804), title, HORIZONTAL_ALIGNMENT_CENTER, 640, 34, OLD_INK)
	draw_multiline_string(_fonts["hand"], Vector2(40, 852), String(_data.get("note", "")), HORIZONTAL_ALIGNMENT_CENTER, 640, 40, -1, INK if mine else OLD_INK.lerp(INK, 0.35 * (_number % 3)))
	draw_string(_fonts["serif"], Vector2(0, 60), str(_number + 1), HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(OLD_INK, 0.7))
