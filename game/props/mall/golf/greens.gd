extends RefCounted
## Draws the lanes of the moon golf course from their data: felt, curbs and
## the light they spill on the carpet.

const Lane := preload("res://game/props/mall/golf/lane.gd")
const Painter := preload("res://game/props/mall/golf/painter.gd")
const CURB := 0.085
const ABOVE := 0.05
const SPILL := 0.5

var felt := Painter.new()
var curbs := Painter.new()
var spill := Painter.new()

var _lane: RefCounted
var _seen: Dictionary[Vector2, Array] = {}


func add(lane: RefCounted) -> void:
	_lane = lane
	_seen.clear()
	_lay_felt()
	for i: int in lane.outline.size():
		var count: int = lane.outline.size()
		_lay_curb(lane.outline[i - 1], lane.outline[i], lane.outline[(i + 1) % count], lane.outline[(i + 2) % count])
		_round_corner(lane.outline[i - 1], lane.outline[i], lane.outline[(i + 1) % lane.outline.size()])
	for block: Rect2 in lane.blocks:
		var middle := block.get_center()
		curbs.box(Vector3(block.size.x, 0.12, block.size.y), Vector3(middle.x, Lane.BASE + 0.06, middle.y), "#14102c", 1.0)
		curbs.box(Vector3(block.size.x + 0.02, 0.02, block.size.y + 0.02), Vector3(middle.x, Lane.BASE + 0.13, middle.y), lane.data.color)
	var cup: Vector2 = lane.cup
	var wide: float = lane.data.get("cup_radius", Lane.CUP) - 0.005
	var at := Vector3(cup.x, lane.ground(cup), cup.y)
	curbs.rod(wide, 0.004, at + Vector3.UP * 0.002, "#000000", 0.0, Vector3.ZERO, 24)
	if not lane.data.has("cup_radius"):
		curbs.hoop(wide - 0.002, wide + 0.014, at + Vector3.UP * 0.002, "#ffffff", 1.1)


func _lay_felt() -> void:
	var hole: Dictionary = _lane.data
	var cell := 0.09 if hole.has("ground") else 0.3
	var box := Rect2(_lane.outline[0], Vector2.ZERO)
	for point: Vector2 in _lane.outline:
		box = box.expand(point)
	var count := Vector2i((box.size / cell).ceil())
	for x: int in count.x:
		for y: int in count.y:
			var from := box.position + Vector2(x, y) * cell
			var square := PackedVector2Array([from, from + Vector2(cell, 0), from + Vector2(cell, cell), from + Vector2(0, cell)])
			var inside := 0
			for corner: Vector2 in square:
				inside += int(Geometry2D.is_point_in_polygon(corner, _lane.outline))
			if inside == 4:
				_triangle(square[0], square[1], square[2])
				_triangle(square[0], square[2], square[3])
				continue
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(square, _lane.outline):
				var order := Geometry2D.triangulate_polygon(piece)
				for i: int in range(0, order.size(), 3):
					_triangle(piece[order[i]], piece[order[i + 1]], piece[order[i + 2]])


func _triangle(a: Vector2, b: Vector2, c: Vector2) -> void:
	if (b - a).cross(c - a) < 0.0:
		var other := b
		b = c
		c = other
	# Godot's front faces wind clockwise, which seen from above is this order.
	for point: Vector2 in [a, b, c]:
		if not _seen.has(point):
			_seen[point] = _look(point)
		var found: Array = _seen[point]
		felt._points.append(found[0])
		felt._normals.append(found[1])
		felt._colors.append(found[2])


func _look(p: Vector2) -> Array:
	var tint := Color(String(_lane.data.color)).srgb_to_linear()
	var near := 1.0
	for wall: PackedVector2Array in _lane.walls:
		near = minf(near, p.distance_to(Geometry2D.get_closest_point_to_segment(p, wall[0], wall[1])))
	tint.a = near
	var h: float = _lane.ground(p)
	if _lane.data.has("bridge") and p.y > float(_lane.data.bridge.from) and p.y < float(_lane.data.bridge.to):
		h = Lane.BASE - 0.06 # The water covers it.
	var normal := Vector3.UP
	if _lane.data.has("ground"):
		normal = Vector3(h - _lane.ground(p + Vector2(0.01, 0)), 0.01, h - _lane.ground(p + Vector2(0, 0.01))).normalized()
	return [Vector3(p.x, h, p.y), normal, tint]


func _lay_curb(before: Vector2, a: Vector2, b: Vector2, after: Vector2) -> void:
	var out := _outward(a, b)
	# Where the outer edge turns with its neighbors.
	var turn_a := _miter(_outward(before, a), out)
	var turn_b := _miter(out, _outward(b, after))
	var tint := Color(String(_lane.data.color)).srgb_to_linear()
	var steps := maxi(1, ceili(a.distance_to(b) / 0.2)) if _lane.data.has("ground") else 1
	for i: int in steps:
		var p := a.lerp(b, float(i) / steps)
		var q := a.lerp(b, float(i + 1) / steps)
		var up := Vector3.UP * ABOVE
		var in_p := _high(p) + up
		var in_q := _high(q) + up
		var over := Vector3(out.x, 0, out.y)
		var way_p := turn_a if i == 0 else out
		var way_q := turn_b if i == steps - 1 else out
		var out_p := in_p + Vector3(way_p.x, 0, way_p.y) * CURB
		var out_q := in_q + Vector3(way_q.x, 0, way_q.y) * CURB
		var bright: Array[Color] = [_glow(tint, 1.0), _glow(tint, 1.0), _glow(tint, 1.0), _glow(tint, 1.0)]
		var dim: Array[Color] = [_glow(tint, 0.6), _glow(tint, 0.6), _glow(tint, 0.35), _glow(tint, 0.35)]
		var low: Array[Color] = [_glow(tint, 0.28), _glow(tint, 0.28), _glow(tint, 0.1), _glow(tint, 0.1)]
		curbs.quad([in_p, in_q, out_q, out_p], Vector3.UP, bright)
		curbs.quad([in_p, in_q, in_q - up * 1.4, in_p - up * 1.4], -over, dim)
		curbs.quad([out_p, out_q, Vector3(out_q.x, 0, out_q.z), Vector3(out_p.x, 0, out_p.z)], over, low)
	var edge_a := Vector3(a.x, 0.014, a.y) + Vector3(out.x, 0, out.y) * CURB
	var edge_b := Vector3(b.x, 0.014, b.y) + Vector3(out.x, 0, out.y) * CURB
	var far := Vector3(out.x, 0, out.y) * SPILL
	spill.quad([edge_a, edge_b, edge_b + far, edge_a + far], Vector3.UP, [_glow(tint, 0.5), _glow(tint, 0.5), _glow(tint, 0.0), _glow(tint, 0.0)])


func _miter(a: Vector2, b: Vector2) -> Vector2:
	return (a + b) / maxf(1.0 + a.dot(b), 0.5)


func _outward(a: Vector2, b: Vector2) -> Vector2:
	var out := (b - a).normalized().orthogonal()
	return -out if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.005, _lane.outline) else out


## Fills the gap in the spilled light where two edges meet.
func _round_corner(before: Vector2, at: Vector2, after: Vector2) -> void:
	var from := _outward(before, at)
	var to := _outward(at, after)
	if Geometry2D.is_point_in_polygon(at + (from + to).normalized() * 0.01, _lane.outline) or absf(from.angle_to(to)) < 0.02 \
			or Geometry2D.is_point_in_polygon((before + after) / 2.0, _lane.outline) == false and absf(from.angle_to(to)) > 1.0:
		return
	var tint := Color(String(_lane.data.color)).srgb_to_linear()
	var middle := Vector3(at.x, 0.014, at.y)
	for i: int in 4:
		var p := from.rotated(from.angle_to(to) * i / 4.0)
		var q := from.rotated(from.angle_to(to) * (i + 1) / 4.0)
		var near_p := middle + Vector3(p.x, 0, p.y) * CURB
		var near_q := middle + Vector3(q.x, 0, q.y) * CURB
		spill.quad([near_p, near_q, near_q + Vector3(q.x, 0, q.y) * SPILL, near_p + Vector3(p.x, 0, p.y) * SPILL], Vector3.UP,
				[_glow(tint, 0.5), _glow(tint, 0.5), _glow(tint, 0.0), _glow(tint, 0.0)])


func _high(p: Vector2) -> Vector3:
	return Vector3(p.x, _lane.ground(p), p.y)


func _glow(tint: Color, amount: float) -> Color:
	return Color(tint.r, tint.g, tint.b, amount)
