class_name CathedralSchoolPage
extends Control
## Brother Anselm's page: Psalm 148 in Latin, with one word left out where his ink
## froze and a great L waiting for its gold. The player writes the word with a broad
## nib and rubs the gold on.
##
## The words are from the Clementine Vulgate (la.wikisource.org), Psalm 148, verses 7 and 8.

signal inked ## A stroke got longer.
signal gilded
signal finished

const SHEET := Vector2(720, 974)
const INK := Color("2a1d12")
const RUBRIC := Color("9c2c1c")
const FACE := "cathedral_school_black"
const POINTS := 64
const LINES: Array[Array] = [["audate Domi=", 318, 186], ["num de terra,", 318, 270], ["dracones et", 318, 354], ["omnes abyssi:", 98, 454], ["ignis, grando, nix,", 98, 538], ["spiritus procella=", 98, 706], ["rum, quæ faciunt", 98, 790], ["verbum ejus.", 98, 874]]
const WORD_AT := Vector2(112, 622) ## Where the missing word begins, on its line.
const TALL := 40.0 ## The height of a small letter.
const NIB := 11.0
const NIB_ANGLE := -0.70
const REACH := 15.0 ## How near the pen has to pass.
const ENOUGH := 0.9
const INITIAL := Rect2(92, 112, 200, 250)
const CELL := 12.5
const RUB := 26.0
const FIELDS: Array[Color] = [Color("23408f"), Color("2f6d4c"), Color("a92f24")]
## Each letter of "glacies,": its strokes, in small-letter heights, and how wide it is.
const LETTERS: Array[Array] = [
	[[[0.62, -0.92], [0.34, -1.0], [0.1, -0.72], [0.1, -0.3], [0.34, -0.03], [0.62, -0.2]], [[0.64, -1.0], [0.64, 0.2], [0.42, 0.52], [0.06, 0.42]], 0.92],
	[[[0.08, -1.7], [0.1, -0.22], [0.24, 0.0], [0.38, -0.1]], 0.52],
	[[[0.1, -0.82], [0.32, -1.0], [0.56, -0.84], [0.56, -0.16], [0.74, 0.0]], [[0.55, -0.58], [0.2, -0.48], [0.08, -0.22], [0.24, 0.0], [0.54, -0.2]], 0.9],
	[[[0.62, -0.84], [0.36, -1.0], [0.1, -0.7], [0.1, -0.3], [0.34, 0.0], [0.64, -0.16]], 0.78],
	[[[0.04, -0.88], [0.15, -1.0], [0.15, -0.16], [0.32, 0.0]], [[0.12, -1.42], [0.2, -1.34]], 0.5],
	[[[0.14, -0.48], [0.6, -0.62], [0.52, -0.92], [0.32, -1.0], [0.1, -0.7], [0.1, -0.3], [0.34, 0.0], [0.62, -0.16]], 0.78],
	[[[0.58, -0.86], [0.32, -1.0], [0.12, -0.8], [0.32, -0.54], [0.54, -0.28], [0.36, 0.0], [0.06, -0.12]], 0.74],
	[[[0.08, -0.08], [0.14, 0.04], [0.02, 0.28]], 0.4],
]
## The great L.
const GREAT: Array[Vector2] = [Vector2(0.20, 0.10), Vector2(0.42, 0.06), Vector2(0.56, 0.12), Vector2(0.50, 0.18), Vector2(0.49, 0.62), Vector2(0.52, 0.74), Vector2(0.66, 0.77), Vector2(0.80, 0.70), Vector2(0.90, 0.56), Vector2(0.93, 0.74), Vector2(0.84, 0.90), Vector2(0.62, 0.94), Vector2(0.44, 0.88), Vector2(0.24, 0.93), Vector2(0.14, 0.87), Vector2(0.27, 0.78), Vector2(0.29, 0.62), Vector2(0.29, 0.22), Vector2(0.24, 0.16)]

var field := 0
var is_inked := false
var is_gilded := false
var signed := false
## Which stroke points are written, and which bits of the L are gold.
var written := PackedByteArray()
var gold := PackedByteArray()

var _points := PackedVector2Array()
var _starts := PackedInt32Array() # The first point of each stroke.
var _bits: Array[PackedVector2Array] = []
var _middles := PackedVector2Array()


func _init() -> void:
	size = SHEET
	mouse_filter = MOUSE_FILTER_IGNORE
	var x := WORD_AT.x
	for letter: Array in LETTERS:
		for stroke: Array in letter.slice(0, -1):
			var path := PackedVector2Array()
			for point: Array in stroke:
				path.append(Vector2(x + float(point[0]) * TALL, WORD_AT.y + float(point[1]) * TALL))
			_starts.append(_points.size())
			_points.append_array(CathedralSchoolKit.smooth(path, 2.5))
		x += float(letter[-1]) * TALL + 5.0
	written.resize(_points.size())
	var great := PackedVector2Array()
	for point: Vector2 in GREAT:
		great.append(INITIAL.position + point * INITIAL.size)
	for row: int in ceili(INITIAL.size.y / CELL):
		for column: int in ceili(INITIAL.size.x / CELL):
			var at := INITIAL.position + Vector2(column, row) * CELL
			# A hair larger than the cell, so that no seams show.
			var cell := PackedVector2Array([at - Vector2(0.4, 0.4), at + Vector2(CELL + 0.4, -0.4), at + Vector2(CELL + 0.4, CELL + 0.4), at + Vector2(-0.4, CELL + 0.4)])
			for bit: PackedVector2Array in Geometry2D.intersect_polygons(great, cell):
				if absf(_area(bit)) > 1.0:
					_bits.append(bit)
					_middles.append(at + Vector2.ONE * CELL / 2.0)
	gold.resize(_bits.size())


static func _area(shape: PackedVector2Array) -> float:
	var sum := 0.0
	for i: int in shape.size():
		sum += shape[i].cross(shape[(i + 1) % shape.size()])
	return sum / 2.0


static func share(bits: PackedByteArray) -> float:
	return float(bits.count(1)) / maxi(bits.size(), 1)


func word_box() -> Rect2:
	return Rect2(WORD_AT + Vector2(-20, -90), Vector2(330, 130))


## The pen goes from one point to another, touching the page.
func draw_pen(from: Vector2, to: Vector2) -> void:
	if not is_inked:
		var more := false
		for i: int in _points.size():
			if written[i] == 0 and Geometry2D.get_closest_point_to_segment(_points[i], from, to).distance_to(_points[i]) < REACH:
				written[i] = 1
				more = true
		if more:
			if share(written) >= ENOUGH:
				written.fill(1)
				is_inked = true
			inked.emit()
			queue_redraw()
	if not is_gilded:
		var more := false
		for i: int in _bits.size():
			if gold[i] == 0 and Geometry2D.get_closest_point_to_segment(_middles[i], from, to).distance_to(_middles[i]) < RUB:
				gold[i] = 1
				more = true
		if more:
			if share(gold) >= 0.94:
				gold.fill(1)
				is_gilded = true
			gilded.emit()
			queue_redraw()
	if is_inked and is_gilded and not signed:
		signed = true
		finished.emit()


func finish() -> void:
	written.fill(1)
	gold.fill(1)
	is_inked = true
	is_gilded = true
	signed = true
	queue_redraw()


## The stroke point still to be written nearest to a place, for a pen that is steered.
func nearest(to: Vector2) -> Vector2:
	var best := to
	var away := INF
	for i: int in _points.size():
		if written[i] == 0 and _points[i].distance_to(to) < away:
			away = _points[i].distance_to(to)
			best = _points[i]
	return best


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), Color("e2d5b4"))
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	for i: int in 70: # Skin is never one color.
		draw_circle(Vector2(dice.randf() * SHEET.x, dice.randf() * SHEET.y), dice.randf_range(20, 110), Color(0.55, 0.40, 0.2, 0.018))
	for i: int in 260:
		draw_circle(Vector2(dice.randf() * SHEET.x, dice.randf() * SHEET.y), dice.randf_range(0.5, 1.2), Color(0.4, 0.28, 0.15, 0.35))
	var rule := Color(0.45, 0.32, 0.25, 0.35)
	for row: int in 9:
		var y := 186.0 + row * 84.0 + (16.0 if row > 2 else 0.0)
		draw_line(Vector2(80, y + 3), Vector2(650, y + 3), rule, 1.2)
		draw_line(Vector2(80, y - TALL), Vector2(650, y - TALL), rule, 0.8)
	for x: float in [84.0, 640.0]:
		draw_line(Vector2(x, 60), Vector2(x, 900), rule, 1.2)
	var font := Lettering.font(FACE)
	draw_string(font, Vector2(98, 78), "Psalmus cxlviij.", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, RUBRIC)
	for line: Array in LINES:
		draw_string(font, Vector2(line[1], line[2]), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS, INK)
	_draw_initial()
	_draw_word()
	_draw_margins()


func _draw_initial() -> void:
	draw_rect(INITIAL.grow(5), Color("2a1d12"))
	draw_rect(INITIAL.grow(3), Color("c79a45"))
	draw_rect(INITIAL, FIELDS[field])
	# White vine, winding round the letter
	var pale := Color("e9e2cc")
	for path: Array in [[[0.05, 0.96], [0.1, 0.7], [0.05, 0.45], [0.14, 0.24], [0.08, 0.06], [0.24, 0.03]], [[0.6, 0.66], [0.7, 0.5], [0.62, 0.36], [0.74, 0.26], [0.88, 0.34], [0.84, 0.48], [0.74, 0.44]], [[0.7, 0.24], [0.66, 0.1], [0.8, 0.05], [0.93, 0.12], [0.9, 0.24], [0.8, 0.2]], [[0.36, 0.97], [0.5, 0.965], [0.7, 0.975], [0.95, 0.93]]]:
		var line := PackedVector2Array()
		for point: Array in path:
			line.append(INITIAL.position + Vector2(point[0], point[1]) * INITIAL.size)
		var vine := CathedralSchoolKit.smooth(line, 5.0)
		draw_polyline(vine, Color("2a1d12"), 7.0, true)
		draw_polyline(vine, pale, 4.5, true)
		for i: int in range(6, vine.size() - 1, 9):
			var side := (vine[i + 1] - vine[i]).normalized().orthogonal() * (9.0 if i % 2 == 0 else -9.0)
			draw_circle(vine[i] + side, 5.0, Color("c75b45") if field != 2 else Color("23408f"))
			draw_circle(vine[i] + side, 2.0, pale)
	for i: int in _bits.size():
		var leaf := Color("8a3a24")
		if gold[i] == 1:
			var at := (_middles[i] - INITIAL.position) / INITIAL.size
			leaf = Color("c08a2c").lerp(Color("ffe9a0"), pow(0.5 + 0.5 * sin(at.x * 7.0 + at.y * 5.0 + 0.8), 3.0))
		draw_colored_polygon(_bits[i], leaf)
	var edge := PackedVector2Array()
	for point: Vector2 in GREAT:
		edge.append(INITIAL.position + point * INITIAL.size)
	edge.append(edge[0])
	draw_polyline(edge, INK, 2.5, true)


func _draw_word() -> void:
	var nib := Vector2(cos(NIB_ANGLE), sin(NIB_ANGLE)) * NIB / 2.0
	for stroke: int in _starts.size():
		var last := (_starts[stroke + 1] if stroke + 1 < _starts.size() else _points.size()) - 1
		for i: int in range(_starts[stroke], last):
			var a := _points[i]
			var b := _points[i + 1]
			if written[i] == 1 and written[i + 1] == 1:
				var way := (b - a).normalized() * 0.6
				var across := nib
				if absf((b - a).normalized().cross(nib.normalized())) < 0.12: # Along the nib's edge it still has some width.
					across = nib + nib.orthogonal().normalized() * 1.4
				draw_colored_polygon(PackedVector2Array([a - across - way, a + across - way, b + across + way, b - across + way]), INK)
			elif i % 3 == 0:
				draw_circle(a, 1.7, Color(0.61, 0.17, 0.11, 0.75))


func _draw_margins() -> void:
	var hand := Lettering.font("hand")
	var brown := Color("6b4326")
	draw_string(hand, Vector2(440, 606), "My ink froze at this word.", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, brown)
	draw_string(hand, Vector2(440, 632), "I see the joke. I do not laugh.", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, brown)
	draw_string(hand, Vector2(98, 944), "Thin ink. Bad light. No feeling in either foot. A.F." if not signed else "Finished in another hand, and a warmer one. A.F.", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, brown)
	# A snail in mittens, going the other way
	var shell := PackedVector2Array()
	for i: int in 40:
		shell.append(Vector2(662, 440) + Vector2.from_angle(i * 0.42) * (i * 0.62))
	draw_polyline(shell, brown, 2.2, true)
	draw_polyline(CathedralSchoolKit.smooth(PackedVector2Array([Vector2(700, 468), Vector2(660, 468), Vector2(630, 466), Vector2(618, 440), Vector2(610, 424)]), 3.0), brown, 2.2, true)
	for x: float in [604.0, 616.0]:
		draw_line(Vector2(612, 428), Vector2(x, 404), brown, 1.8, true)
		draw_circle(Vector2(x, 402), 5.0, Color("23408f"))
