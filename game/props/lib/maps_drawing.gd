class_name LibMapsDrawing
extends Control
## A map the player has drawn, in ink on old paper. `marks` is all there is of it:
## lists of whole numbers on a sheet of 1000 by 700, so it saves small. Each mark
## is ["coast", points], ["river", points], ["name", x, y, words] or a stamp and
## its place, such as ["hills", x, y].

const SHEET := Vector2(1000, 700)
const STAMPS: Array[String] = ["hills", "trees", "town", "ship", "monster", "rose"]
const INK := Color("3a2b20")
const SEA := Color("5b7f93")
const RED := Color("9c3a2a")

var marks: Array = []


func _init() -> void:
	size = SHEET
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## One mark by itself, for the buttons.
func show_only(mark: Array) -> void:
	marks = [mark]
	queue_redraw()


func _draw() -> void:
	var k := size.x / SHEET.x
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	if marks.size() != 1 or not has_meta(&"bare"):
		_draw_paper()
	for mark: Array in marks: # The sea's shading lies under all the ink.
		if mark[0] == "coast":
			var line := points_of(mark[1])
			if line.size() > 1:
				for wide: float in [34.0, 22.0, 11.0]:
					draw_polyline(line, Color(SEA, 0.13), wide)
	for mark: Array in marks:
		_draw_mark(mark)


func _draw_paper() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), Color("e2d3ac"))
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	for i: int in 26:
		draw_circle(Vector2(dice.randf() * SHEET.x, dice.randf() * SHEET.y), dice.randf_range(50, 190), Color("b08d54", 0.035))
	for x: float in [250.0, 500.0, 750.0]:
		draw_line(Vector2(x, 0), Vector2(x, SHEET.y), Color("7a5c34", 0.16), 1.5)
	draw_line(Vector2(0, 350), Vector2(1000, 350), Color("7a5c34", 0.16), 1.5)
	draw_rect(Rect2(22, 22, 956, 656), INK, false, 3.0)
	draw_rect(Rect2(32, 32, 936, 636), INK, false, 1.0)
	for i: int in 24:
		if i % 2 == 0:
			for y: float in [24.0, 671.0]:
				draw_rect(Rect2(32 + i * 39.0, y, 39.0, 6.0), INK)


static func points_of(flat: Array) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in range(0, flat.size() - 1, 2):
		points.append(Vector2(flat[i], flat[i + 1]))
	return points


func _draw_mark(mark: Array) -> void:
	match mark[0]:
		"coast", "river":
			var line := points_of(mark[1])
			if line.size() == 1:
				draw_circle(line[0], 2.0, INK)
			elif mark[0] == "coast":
				draw_polyline(line, INK, 2.6, true)
			else:
				draw_polyline(line, SEA.darkened(0.25), 2.2, true)
		"name":
			var font := Lettering.font("serif_italic")
			var words: String = mark[3]
			var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			draw_string(font, Vector2(mark[1] - wide / 2.0, mark[2] + 9.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
		_:
			var at := Vector2(mark[1], mark[2])
			var dice := RandomNumberGenerator.new()
			dice.seed = int(at.x * 7919.0 + at.y)
			call("_draw_" + String(mark[0]), at, dice)


func _pen(at: Vector2, flat: Array, wide := 1.8, color := INK) -> void:
	var line := points_of(flat)
	for i: int in line.size():
		line[i] += at
	draw_polyline(line, color, wide, true)


func _draw_hills(at: Vector2, dice: RandomNumberGenerator) -> void:
	for place: Vector2 in [Vector2(-26, 2), Vector2(22, 4), Vector2(-2, 12)]:
		var high := dice.randf_range(20, 32)
		var hump: PackedVector2Array = []
		for i: int in 13:
			var t := i / 12.0
			hump.append(at + place + Vector2((t - 0.5) * 46.0, -sin(t * PI) * high + absf(t - 0.4) * 3.0))
		draw_colored_polygon(hump, Color("e2d3ac"))
		draw_polyline(hump, INK, 1.9, true)
		for i: int in 6:
			var t := 0.54 + i * 0.075
			var top := at + place + Vector2((t - 0.5) * 46.0, -sin(t * PI) * high + 2.0)
			draw_line(top, top + Vector2(5.0 - i * 0.6, 8.0 + dice.randf() * 6.0 - i), INK, 1.1, true)


func _draw_trees(at: Vector2, dice: RandomNumberGenerator) -> void:
	for place: Vector2 in [Vector2(-18, -6), Vector2(14, -9), Vector2(-2, 6), Vector2(27, 5), Vector2(-31, 7)]:
		var foot := at + place + Vector2(dice.randf_range(-3, 3), dice.randf_range(-3, 3))
		draw_line(foot, foot + Vector2(0, -7), INK, 1.8, true)
		draw_circle(foot + Vector2(0, -13), 7.5, Color("7d8a5a"))
		draw_arc(foot + Vector2(0, -13), 7.5, -2.6, 3.0, 16, INK, 1.4, true)
		draw_line(foot + Vector2(3, -9), foot + Vector2(6, -13), INK, 1.1, true)


func _draw_town(at: Vector2, _dice: RandomNumberGenerator) -> void:
	for house: Array in [[-26, 14, 11], [-11, 12, 14], [18, 15, 10]]:
		var x: float = house[0]
		var w: float = house[1]
		var h: float = house[2]
		draw_colored_polygon(PackedVector2Array([at + Vector2(x - 2, -h), at + Vector2(x + w / 2, -h - 8), at + Vector2(x + w + 2, -h)]), RED)
		_pen(at, [x, 0, x, -h, x - 2, -h, x + w / 2, -h - 8, x + w + 2, -h, x + w, -h, x + w, 0, x, 0], 1.5)
		draw_rect(Rect2(at + Vector2(x + w / 2 - 2, -5), Vector2(4, 5)), INK)
	_pen(at, [3, 0, 3, -22, 10, -40, 17, -22, 17, 0, 3, 0], 1.6)
	_pen(at, [10, -40, 10, -49], 1.4)
	_pen(at, [6.5, -46, 13.5, -46], 1.4)


func _draw_ship(at: Vector2, _dice: RandomNumberGenerator) -> void:
	_pen(at, [-26, -7, -20, 5, 18, 5, 27, -11, 16, -4, -16, -4, -26, -7], 1.8)
	for mast: Array in [[-10, 30], [8, 36]]:
		var x: float = mast[0]
		var h: float = mast[1]
		_pen(at, [x, -4, x, -h], 1.6)
		for row: int in 2:
			var y := -h + 5.0 + row * 12.0
			var sail := points_of([x - 8, y, x + 8, y, x + 12, y + 5, x + 9, y + 11, x - 9, y + 11, x - 5, y + 5, x - 8, y])
			for i: int in sail.size():
				sail[i] += at
			draw_colored_polygon(sail.slice(0, 6), Color("efe4c6"))
			draw_polyline(sail, INK, 1.3, true)
		_pen(at, [x, -h, x + 9, -h - 3, x, -h - 6], 1.3, RED)
	for i: int in 3:
		_pen(at, [-24 + i * 20, 11, -19 + i * 20, 8, -14 + i * 20, 11], 1.2, SEA)


func _draw_monster(at: Vector2, _dice: RandomNumberGenerator) -> void:
	for i: int in 3:
		var hump: PackedVector2Array = []
		for j: int in 11:
			hump.append(at + Vector2(-18 + i * 21 - cos(j * PI / 10.0) * 9.5, -sin(j * PI / 10.0) * (20 - i * 4)))
		draw_polyline(hump, INK, 5.5, true)
		draw_polyline(hump, Color("6f8a5e"), 2.6, true)
		for j: int in [3, 5, 7]:
			draw_line(hump[j], hump[j] + (hump[j] - at - Vector2(-18 + i * 21, 0)).normalized() * 6.0, INK, 1.4, true)
	_pen(at, [-30, 0, -34, -14, -31, -27, -40, -34, -52, -29, -45, -26, -53, -23, -41, -22, -37, -12, -38, 0], 1.9)
	draw_circle(at + Vector2(-41, -30), 1.7, RED)
	_pen(at, [38, 0, 45, -12, 40, -19, 47, -15, 55, -19, 49, -10, 43, 0], 1.7)
	for i: int in 5:
		_pen(at, [-48 + i * 22, 6, -42 + i * 22, 3, -36 + i * 22, 6], 1.2, SEA)


func _draw_rose(at: Vector2, _dice: RandomNumberGenerator) -> void:
	draw_arc(at, 30, 0, TAU, 48, INK, 1.2, true)
	draw_arc(at, 26, 0, TAU, 48, INK, 0.8, true)
	for i: int in [1, 3, 5, 7, 0, 2, 4, 6]:
		var way := Vector2.UP.rotated(i * PI / 4.0)
		var long := 44.0 if i % 2 == 0 else 27.0
		var wide := way.orthogonal() * (7.0 if i % 2 == 0 else 5.0)
		var waist := at + way * 9.0
		draw_colored_polygon(PackedVector2Array([at, waist + wide, at + way * long]), INK if i % 2 == 0 else RED)
		draw_colored_polygon(PackedVector2Array([at, waist - wide, at + way * long]), Color("efe4c6"))
		draw_polyline(PackedVector2Array([at, waist - wide, at + way * long, waist + wide, at]), INK, 1.0, true)
	draw_string(Lettering.font("serif_bold"), at + Vector2(-6, -47), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
