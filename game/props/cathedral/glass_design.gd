class_name CathedralGlassDesign
extends Control
## A window as it is being made: a drawing in pieces, the glass chosen for each, the
## player's own cuts and brush strokes. It draws itself at any size.
##
## Places are in meters from the lower left of the window, as in
## data/cathedral/glass_cartoons.json, which tools/cathedral/glass_workshop.py writes.

const DATA := "res://data/cathedral/glass_cartoons.json"
const SHEET := "res://art/pictures/cathedral_glass/shop/sheet.jpg"
const LEAD := Color("14161a")
const LEAD_WIDE := 0.0085
const BRUSH := 0.007
const NO_GLASS := -1
## The sheets on the rack, by the names the drawings use.
const GLASS: Array[String] = ["blue", "deep", "sky", "ice", "sea", "green", "leaf", "straw", "gold", "amber", "ruby", "wine", "rose", "plum", "milk", "smoke", "brown", "night"]
const NAMES: Array[String] = ["Cobalt", "Midnight", "Sky", "Ice", "Sea", "Bottle green", "Leaf", "Straw", "Gold", "Amber", "Ruby", "Wine", "Rose", "Plum", "Milk", "Smoke", "Brown", "Night"]

var cartoon := 0
var pieces: Array[PackedVector2Array] = []
var fills: Array[int] = []
var suggested: Array[int] = []
var cuts: Array[Array] = [] ## Each is [piece, from x, from y, to x, to y].
var strokes: Array[PackedVector2Array] = []
var hovered := -1
## A cut that is being drawn.
var ruler := PackedVector2Array()
var on_table := true ## Clear pieces show white, and the piece under the hand is outlined.

var _lines: Array = []
var _sheet: Texture2D

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


static func window_size() -> Vector2:
	var found: Array = (data() as Dictionary).size
	return Vector2(float(found[0]), float(found[1]))


static func count() -> int:
	return (data().cartoons as Array).size()


static func color_of(glass: int) -> Color:
	return Color(String((data().colors as Dictionary)[GLASS[glass]]))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet = load(SHEET)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	start(0)


func title() -> String:
	return String(data().cartoons[cartoon].name)


## Lays a drawing on the table, with nothing on it yet.
func start(which: int) -> void:
	cartoon = posmod(which, count())
	pieces.clear()
	fills.clear()
	suggested.clear()
	cuts.clear()
	strokes.clear()
	var chosen: Dictionary = data().cartoons[cartoon]
	for piece: Array in chosen.pieces:
		var outline := _points(piece[1])
		if Geometry2D.triangulate_polygon(outline).is_empty():
			continue
		pieces.append(outline)
		fills.append(NO_GLASS)
		suggested.append(maxi(GLASS.find("milk" if piece[0] == "white" else "smoke" if piece[0] in ["stone", "pale"] else String(piece[0])), 0))
	_lines = chosen.lines
	hovered = -1
	queue_redraw()


func _points(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in range(0, flat.size() - 1, 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out


## The piece at a place in the window, or -1.
func piece_at(at: Vector2) -> int:
	for i: int in range(pieces.size() - 1, -1, -1):
		if Geometry2D.is_point_in_polygon(at, pieces[i]):
			return i
	return -1


func fill(at: Vector2, glass: int) -> bool:
	var piece := piece_at(at)
	if piece < 0 or fills[piece] == glass:
		return false
	fills[piece] = glass
	queue_redraw()
	return true


## Cuts the piece under the middle of a line in two.
func cut(from: Vector2, to: Vector2) -> bool:
	var piece := piece_at((from + to) / 2.0)
	if piece < 0 or from.distance_to(to) < 0.01 or not _split(piece, from, to):
		return false
	cuts.append([piece, from.x, from.y, to.x, to.y])
	queue_redraw()
	return true


func _split(piece: int, from: Vector2, to: Vector2) -> bool:
	var along := (to - from).normalized() * 9.0
	var side := along.orthogonal()
	var found: Array[PackedVector2Array] = []
	for way: float in [1.0, -1.0]:
		var half := PackedVector2Array([from - along, from + along, from + along + side * way, from - along + side * way])
		for outline: PackedVector2Array in Geometry2D.intersect_polygons(pieces[piece], half):
			if _area(outline) > 0.00012 and not Geometry2D.triangulate_polygon(outline).is_empty():
				found.append(outline)
	if found.size() < 2:
		return false
	pieces[piece] = found[0]
	for i: int in range(1, found.size()):
		pieces.append(found[i])
		fills.append(fills[piece])
		suggested.append(suggested[piece])
	return true


func _area(outline: PackedVector2Array) -> float:
	var sum := 0.0
	for i: int in outline.size():
		sum += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(sum) / 2.0


func use_suggested() -> void:
	fills = suggested.duplicate()
	queue_redraw()


## Puts one glass into every piece that has none.
func fill_rest(glass: int) -> int:
	var changed := 0
	for i: int in fills.size():
		if fills[i] == NO_GLASS:
			fills[i] = glass
			changed += 1
	queue_redraw()
	return changed


func colored() -> int:
	return fills.size() - fills.count(NO_GLASS)


func capture() -> Dictionary:
	return {"cartoon": cartoon, "fills": fills.duplicate(), "cuts": cuts.duplicate(true), "strokes": strokes.map(func(line: PackedVector2Array) -> Array:
		var flat: Array = []
		for at: Vector2 in line:
			flat.append_array([snappedf(at.x, 0.001), snappedf(at.y, 0.001)])
		return flat)}


func restore(state: Dictionary) -> void:
	start(int(state.get("cartoon", 0)))
	for one: Array in state.get("cuts", []):
		var piece := int(one[0])
		if one.size() == 5 and piece < pieces.size() and _split(piece, Vector2(float(one[1]), float(one[2])), Vector2(float(one[3]), float(one[4]))):
			cuts.append(one.duplicate())
	var kept: Array = state.get("fills", [])
	for i: int in mini(kept.size(), fills.size()):
		fills[i] = clampi(int(kept[i]), NO_GLASS, GLASS.size() - 1)
	for flat: Array in state.get("strokes", []):
		strokes.append(_points(flat))
	queue_redraw()


## Where a point of this control is in the window, in meters.
func to_window(at: Vector2) -> Vector2:
	return Vector2(at.x, size.y - at.y) / _scale()


func _scale() -> float:
	return size.y / window_size().y


func _draw() -> void:
	var k := _scale()
	var place := func(at: Vector2) -> Vector2: return Vector2(at.x * k, size.y - at.y * k)
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0c0e"))
	var outlines: Array[PackedVector2Array] = []
	for i: int in pieces.size():
		var points := PackedVector2Array()
		var places := PackedVector2Array()
		# Each piece comes from another part of the sheet.
		var from := Vector2(fposmod(i * 0.37, 1.0), fposmod(i * 0.61, 1.0))
		var turn := i * 2.4
		for at: Vector2 in pieces[i]:
			points.append(place.call(at))
			places.append(from + at.rotated(turn) * 1.6)
		var color := Color("dfe6df") if on_table else Color("a9b8bc")
		if fills[i] != NO_GLASS:
			color = color_of(fills[i])
			color = color.lightened(0.05) if i % 3 == 0 else color.darkened(0.06 * (i % 4))
			color = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2)
		# Triangles from the drawing's own places, as a sliver from a cut may not divide at another size.
		var tint := PackedColorArray()
		tint.resize(points.size())
		tint.fill(color)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), Geometry2D.triangulate_polygon(pieces[i]), points, tint, places, PackedInt32Array(), PackedFloat32Array(), _sheet.get_rid())
		points.append(points[0])
		outlines.append(points)
	for points: PackedVector2Array in outlines: # Paint rubbed in toward the leads.
		draw_polyline(points, Color(0.08, 0.05, 0.03, 0.2), LEAD_WIDE * 3.4 * k, true)
		draw_polyline(points, Color(0.08, 0.05, 0.03, 0.24), LEAD_WIDE * 2.1 * k, true)
	for line: Array in _lines:
		_stroke(_points(line[1]), float(line[0]) * k * 0.8, place)
	for line: PackedVector2Array in strokes:
		_stroke(line, BRUSH * k, place)
	for points: PackedVector2Array in outlines:
		draw_polyline(points, LEAD, LEAD_WIDE * k, true)
		draw_polyline(points, Color("3a3f47"), LEAD_WIDE * 0.3 * k, true)
	for outline: Array in data().openings:
		var points := PackedVector2Array()
		for at: Vector2 in _points(outline):
			points.append(place.call(at))
		points.append(points[0])
		draw_polyline(points, LEAD, LEAD_WIDE * 1.7 * k, true)
	if on_table and hovered >= 0 and hovered < outlines.size():
		draw_polyline(outlines[hovered], Color("ffe9a8"), 3.0, true)
	if ruler.size() == 2:
		draw_line(place.call(ruler[0]), place.call(ruler[1]), Color("ffe9a8"), 3.0, true)


func _stroke(line: PackedVector2Array, wide: float, place: Callable) -> void:
	if line.size() < 2:
		return
	var points := PackedVector2Array()
	for at: Vector2 in line:
		points.append(place.call(at))
	draw_polyline(points, Color(0.1, 0.055, 0.03, 0.85), maxf(wide, 1.0), true)
