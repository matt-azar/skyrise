class_name P92Letters
extends RefCounted
## Turns any text into places for birds: along the outline of every letter, and in rows inside it. It takes
## the outlines from the fonts themselves, so every script works that a font has. What no font has becomes a star.

const SIZE := 256 # The size at which outlines are read.
const STEPS := 5 # Pieces of each curve.
const LEAST := 0.2 # Birds are no closer than this, in meters.

var places := PackedVector3Array() ## x, y, and the order from 0 to 1.
var last := 1.0 ## The order from which on they belong to the last letter.
var last_middle := Vector2.ZERO

var _lines: Array[PackedVector2Array] = [] # Closed outlines, in units of the font.
var _owners: PackedInt32Array = [] # Which letter each belongs to.
var _wide := 1.0
var _low := 0.0
var _high := 1.0


## Lays the text out in the middle of a field of this size, with at most `count` places.
static func of(text: String, font: Font, field: Vector2, count: int) -> P92Letters:
	var made := P92Letters.new()
	made._read(text, font)
	made._fill(field, count)
	return made


func _read(text: String, font: Font) -> void:
	var server := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(text, font, SIZE)
	var at := 0.0
	var number := 0
	var newest := -1
	var newest_start := -1
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		for again: int in maxi(int(glyph.repeat), 1):
			var shapes: Array[PackedVector2Array] = []
			var space := int(glyph.flags) & (TextServer.GRAPHEME_IS_SPACE | TextServer.GRAPHEME_IS_VIRTUAL) != 0
			if (glyph.font_rid as RID).is_valid() and int(glyph.index) != 0:
				var outline := server.font_get_glyph_contours(glyph.font_rid, SIZE, glyph.index)
				if not outline.is_empty():
					shapes = _flatten(outline.points, outline.contours)
			if shapes.is_empty() and not space and int(glyph.count) > 0:
				shapes = [_star(maxf(glyph.advance, SIZE * 0.6))]
				at += maxf(SIZE * 0.6 - float(glyph.advance), 0.0) if float(glyph.advance) < SIZE * 0.6 else 0.0
			for shape: PackedVector2Array in shapes:
				for i: int in shape.size():
					shape[i] += Vector2(at + (glyph.offset as Vector2).x, -(glyph.offset as Vector2).y)
				_lines.append(shape)
				_owners.append(number)
			if not shapes.is_empty() and int(glyph.start) >= newest_start:
				newest_start = int(glyph.start)
				newest = number
			at += float(glyph.advance)
			number += 1
	# The last letter written gets the highest number, also where writing goes to the left.
	for i: int in _owners.size():
		if _owners[i] == newest:
			_owners[i] = 100000
	var box := Rect2()
	for i: int in _lines.size():
		for point: Vector2 in _lines[i]:
			box = Rect2(point, Vector2.ZERO) if box == Rect2() else box.expand(point)
	_wide = maxf(box.size.x, 1.0)
	_low = box.position.y
	_high = maxf(box.end.y, _low + 1.0)
	for shape: PackedVector2Array in _lines:
		for i: int in shape.size():
			shape[i].x -= box.position.x


static func _star(wide: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i: int in 16:
		var reach := wide * (0.46 if i % 4 == 0 else 0.3 if i % 4 == 2 else 0.12)
		shape.append(Vector2(wide * 0.5, SIZE * 0.34) + Vector2.from_angle(i * TAU / 16.0) * reach)
	return shape


## The curves of a font as short straight lines. Points off a curve pull it toward them.
static func _flatten(points: PackedVector3Array, ends: PackedInt32Array) -> Array[PackedVector2Array]:
	var made: Array[PackedVector2Array] = []
	var first := 0
	for end: int in ends:
		var ring := points.slice(first, end + 1)
		first = end + 1
		if ring.size() < 2:
			continue
		var start := -1
		for i: int in ring.size():
			if int(ring[i].z) & 1:
				start = i
				break
		if start < 0: # Every point is off the curve, so it begins between two.
			var between := (ring[0] + ring[-1]) / 2.0
			ring.insert(0, Vector3(between.x, between.y, 1))
			start = 0
		ring = ring.slice(start) + ring.slice(0, start)
		ring.append(ring[0])
		var pen := _flat(ring[0])
		var shape := PackedVector2Array([pen])
		var i := 1
		while i < ring.size():
			var at := _flat(ring[i])
			var tag := int(ring[i].z) & 3
			if tag & 1:
				shape.append(at)
				pen = at
				i += 1
			elif tag == 2 and i + 2 < ring.size(): # Two such in a row make a cubic.
				for k: int in range(1, STEPS + 1):
					shape.append(pen.bezier_interpolate(at, _flat(ring[i + 1]), _flat(ring[i + 2]), k / float(STEPS)))
				pen = _flat(ring[i + 2])
				i += 3
			else:
				var following := ring[mini(i + 1, ring.size() - 1)]
				var on := int(following.z) & 1 != 0
				var to := _flat(following) if on else (at + _flat(following)) / 2.0
				for k: int in range(1, STEPS + 1):
					var t := k / float(STEPS)
					shape.append(pen.lerp(at, t).lerp(at.lerp(to, t), t))
				pen = to
				i += 2 if on else 1
		made.append(shape)
	return made


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, -point.y) # Fonts are read with y down here.


func _fill(field: Vector2, count: int) -> void:
	if _lines.is_empty():
		return
	var scale := minf(field.x / _wide, field.y / (_high - _low))
	var middle := Vector2(_wide, _high + _low) / 2.0
	var around := 0.0
	var area := 0.0
	for shape: PackedVector2Array in _lines:
		for i: int in shape.size():
			var a := shape[i]
			var b := shape[(i + 1) % shape.size()]
			around += a.distance_to(b)
			area += a.cross(b) / 2.0
	around *= scale
	area = absf(area) * scale * scale
	# So many as there are: `around / apart` on the outlines, and the rest inside, half as dense.
	var apart := (around + sqrt(around * around + 4.0 * count * 0.9 * area * 0.5)) / (2.0 * count * 0.9)
	apart = maxf(apart, LEAST)
	var inner := apart * 1.42
	for i: int in _lines.size():
		_along(_lines[i], apart / scale, _owners[i])
	var highest := {}
	for owner: int in _owners:
		highest[owner] = true
	for owner: int in highest:
		_inside(owner, inner / scale)
	var middle_of_last := Vector2.ZERO
	var of_last := 0
	for i: int in places.size():
		var at := (Vector2(places[i].x, places[i].y) - middle) * scale
		var is_last := places[i].z >= 100000.0
		if is_last:
			middle_of_last += at
			of_last += 1
		places[i] = Vector3(at.x, at.y, 1.0 if is_last else clampf(places[i].x / _wide, 0.0, 1.0) * 0.98)
	last = 0.99
	last_middle = middle_of_last / maxf(of_last, 1.0)


func _along(shape: PackedVector2Array, apart: float, owner: int) -> void:
	var left := 0.0
	for i: int in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var long := a.distance_to(b)
		while left < long:
			var at := a.lerp(b, left / long)
			places.append(Vector3(at.x, at.y, owner))
			left += apart
		left -= long


func _inside(owner: int, apart: float) -> void:
	var row := 0
	var y := _low + apart * 0.5
	while y < _high:
		var cuts: Array[Vector2] = [] # x and which way the outline goes there.
		for i: int in _lines.size():
			if _owners[i] != owner:
				continue
			var shape := _lines[i]
			for k: int in shape.size():
				var a := shape[k]
				var b := shape[(k + 1) % shape.size()]
				if (a.y <= y) != (b.y <= y):
					cuts.append(Vector2(lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)), 1.0 if b.y > a.y else -1.0))
		cuts.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.x < other.x)
		var winding := 0.0
		for i: int in cuts.size() - 1:
			winding += cuts[i].y
			if absf(winding) > 0.5:
				var from := cuts[i].x + apart * 0.62
				var x := ceilf((from - (row % 2) * apart * 0.5) / apart) * apart + (row % 2) * apart * 0.5
				while x < cuts[i + 1].x - apart * 0.62:
					places.append(Vector3(x, y, owner))
					x += apart
		y += apart * 0.87
		row += 1


## As a picture for the shader: every bird gets a place in the sky, and those left over get none.
## `free` is the share that has none in any case.
func picture(across: int, deep: int, origin: Vector3, seed_: int, free := 0.0) -> Image:
	var count := across * deep
	var wanted := int(count * (1.0 - free))
	var order: Array[int] = []
	for i: int in count:
		order.append(i)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	for i: int in range(count - 1, 0, -1):
		var other := dice.randi_range(0, i)
		var kept := order[i]
		order[i] = order[other]
		order[other] = kept
	var data := PackedFloat32Array()
	data.resize(count * 4)
	var skip := maxf(places.size() / maxf(wanted, 1.0), 1.0)
	for i: int in count:
		var to := order[i] * 4
		if i < wanted and not places.is_empty():
			var which := int(i * skip)
			var again := 0.0 if which < places.size() else 0.16 # More birds than places: some share one.
			var at := places[which % places.size()]
			data[to] = origin.x + at.x + dice.randfn(0.0, again)
			data[to + 1] = origin.y + at.y + dice.randfn(0.0, again)
			data[to + 2] = origin.z
			data[to + 3] = at.z
		else:
			data[to + 3] = -1.0
	return Image.create_from_data(across, deep, false, Image.FORMAT_RGBAF, data.to_byte_array())
