class_name MobyHoldTooth
extends MeshInstance3D
## A sperm whale's tooth that can be scratched, blacked, wiped and polished anywhere.
##
## Places on it are Vector2(around, along): `around` goes from 0 to 1 and back to 0 with
## 0.5 facing +Z, and `along` from the root (0) to the tip (1). It lies along +X from its
## origin. capture() keeps the strokes, not the picture, so a full tooth is a few kilobytes.

const LONG := 0.172
const WIDE := 0.0345 ## Half its width at the belly.
const THIN := 0.8 ## How flat it is.
const MOST_POINTS := 7000
const GRID := 1023.0
const SOFT := 64
const RINGS := 40
const SIDES := 48

var pixels := 1024
var strokes: Array[Dictionary] = [] ## {"points": PackedVector2Array, "weight": float, "inked": bool}
var points := 0

var _cut: Image
var _ink: Image
var _soft: Image
var _cut_map: ImageTexture
var _ink_map: ImageTexture
var _soft_map: ImageTexture
var _changed := {"cut": false, "ink": false, "soft": false}
var _paint: ShaderMaterial
var _open := false
var _last := Vector2.ZERO
var _line := PackedVector2Array() ## The line being drawn, put in `strokes` when it ends.

static var _shape: ArrayMesh


func _init(new_pixels := 1024) -> void:
	pixels = new_pixels
	name = "Tooth"
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if _shape == null:
		_shape = _build()
	mesh = _shape
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/moby/hold_ivory.gdshader")
	_paint.set_shader_parameter(&"texel", 1.0 / pixels)
	material_override = _paint
	clean()
	show_pricks(null)


func clean() -> void:
	strokes.clear()
	points = 0
	_open = false
	_cut = Image.create_empty(pixels, pixels, false, Image.FORMAT_L8)
	_ink = Image.create_empty(pixels, pixels, false, Image.FORMAT_L8)
	_soft = Image.create_empty(SOFT, SOFT, false, Image.FORMAT_RGBA8)
	_soft.fill(Color(0, 0, 0, 1))
	_cut_map = ImageTexture.create_from_image(_cut)
	_ink_map = ImageTexture.create_from_image(_ink)
	_soft_map = ImageTexture.create_from_image(_soft)
	_paint.set_shader_parameter(&"cut_map", _cut_map)
	_paint.set_shader_parameter(&"ink_map", _ink_map)
	_paint.set_shader_parameter(&"soft_map", _soft_map)


func show_pricks(pricks: Texture2D) -> void:
	_paint.set_shader_parameter(&"pricks_map", pricks if pricks != null else _nothing())


static var _blank: ImageTexture


static func _nothing() -> ImageTexture:
	if _blank == null:
		_blank = ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_L8))
	return _blank


# Its form

static func _radius(along: float) -> float:
	var end := clampf((1.0 - along) / 0.2, 0.0, 1.0)
	return WIDE * (0.84 + 0.16 * sin(minf(along / 0.4, 1.0) * PI / 2.0)) * lerpf(1.0, 0.4, smoothstep(0.12, 1.12, along)) * sqrt(1.0 - (1.0 - end) * (1.0 - end))


## The middle of the tooth, which curves like a horn.
static func _spine(along: float) -> Vector2:
	return Vector2(along * LONG - 0.012 * along * along, 0.046 * along * along - 0.014 * along)


## A place on the surface, from the tooth's origin.
static func surface(at: Vector2) -> Vector3:
	var middle := _spine(at.y)
	var on := (_spine(at.y + 0.004) - _spine(at.y - 0.004)).normalized()
	var radius := _radius(at.y)
	var angle := TAU * (at.x - 0.5)
	var up := Vector3(-on.y, on.x, 0)
	return Vector3(middle.x, middle.y, 0) + up * sin(angle) * radius + Vector3.BACK * cos(angle) * radius * THIN


static func normal(at: Vector2) -> Vector3:
	var a := surface(at + Vector2(0.004, 0)) - surface(at - Vector2(0.004, 0))
	var low := clampf(at.y, 0.004, 0.985)
	var b := surface(Vector2(at.x, low + 0.004)) - surface(Vector2(at.x, low - 0.004))
	return b.cross(a).normalized()


## The distance around it, for turning hand movement into places.
static func girth(along: float) -> float:
	return maxf(TAU * _radius(along) * 0.9, 0.03)


static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in RINGS + 1:
		# Closer together toward the tip, where it turns.
		var along := 1.0 - pow(1.0 - float(ring) / RINGS, 1.7)
		for side: int in SIDES + 1:
			var at := Vector2(float(side) / SIDES, along)
			var way := normal(at) if along < 0.9999 else Vector3(1, 0.35, 0).normalized()
			var around := (surface(at + Vector2(0.004, 0)) - surface(at - Vector2(0.004, 0)))
			var tangent := around.normalized() if around.length() > 0.00001 else Vector3.UP
			tool.set_normal(way)
			tool.set_tangent(Plane(tangent.x, tangent.y, tangent.z, 1.0))
			tool.set_uv(at)
			tool.add_vertex(surface(at))
	for ring: int in RINGS:
		for side: int in SIDES:
			var a := ring * (SIDES + 1) + side
			var b := a + SIDES + 1
			for i: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(i)
	var made := tool.commit()
	# The root is hollow.
	var hollow := SurfaceTool.new()
	hollow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in SIDES:
		var edge: Array[Vector3] = [surface(Vector2(float(side) / SIDES, 0)), surface(Vector2(float(side + 1) / SIDES, 0))]
		var deep := Vector3(0.035, 0.0, 0)
		var inner: Array[Vector3] = [edge[0] * 0.72, edge[1] * 0.72]
		for corner: Array in [[edge[0], 0.0], [inner[0], 0.02], [edge[1], 0.0], [edge[1], 0.0], [inner[0], 0.02], [inner[1], 0.02], [inner[0], 0.02], [deep, 0.02], [inner[1], 0.02]]:
			hollow.set_normal(Vector3.LEFT)
			hollow.set_tangent(Plane(0, 1, 0, 1))
			hollow.set_uv(Vector2(0.02, float(corner[1])))
			hollow.add_vertex(corner[0] as Vector3)
	hollow.commit(made)
	return made


# Work

## Starts a new line. `weight` is how hard the needle is pressed, about 0.6 to 1.4.
func begin_stroke(at: Vector2, weight := 1.0) -> void:
	end_stroke()
	if points >= MOST_POINTS:
		return
	_open = true
	_last = _wrapped(at)
	_line = PackedVector2Array([_last])
	strokes.append({"points": _line, "weight": weight, "inked": false})
	points += 1
	_scratch(_last, _last, weight)


func extend_stroke(at: Vector2) -> void:
	if not _open or points >= MOST_POINTS:
		return
	var next := _wrapped(at)
	if absf(next.x - _last.x) > 0.5: # Around the back, where the picture's edges meet.
		begin_stroke(next, float(strokes[-1].weight))
		return
	if Vector2(next.x - _last.x, next.y - _last.y).length() < 2.5 / GRID:
		return
	_scratch(_last, next, float(strokes[-1].weight))
	_line.append(next)
	points += 1
	_last = next


func end_stroke() -> void:
	if _open:
		strokes[-1].points = _line
	_open = false


## Rubs lampblack on, into every cut under the finger.
func blacken(at: Vector2, amount := 0.5) -> void:
	_dab(at, 5.5, 0, amount)
	var reach := roundi(pixels * 0.045)
	var middle := Vector2i(roundi(fposmod(at.x, 1.0) * pixels), roundi(at.y * pixels))
	for shift: int in [-pixels, 0, pixels]:
		var from := Rect2i(middle + Vector2i(shift - reach, -reach), Vector2i.ONE * reach * 2).intersection(Rect2i(0, 0, pixels, pixels))
		if from.has_area():
			_ink.blit_rect(_cut, from, from.position)
	_changed.ink = true


func wipe(at: Vector2, amount := 0.4) -> void:
	_dab(at, 6.0, 0, -amount)


func polish(at: Vector2, amount := 0.12) -> void:
	_dab(at, 6.5, 1, amount)
	_dab(at, 6.5, 0, -amount * 0.5)


## How much black is still smeared on it, from 0 to 1.
func smeared() -> float:
	return _average(0)


func shine() -> float:
	return _average(1)


## True once some of the picture shows black.
func is_inked() -> bool:
	_mark_inked()
	return strokes.any(func(stroke: Dictionary) -> bool: return stroke.inked)


## Sends what changed to the graphics card. Call it once a frame while working.
func refresh() -> void:
	if _changed.cut:
		_cut_map.update(_cut)
	if _changed.ink:
		_ink_map.update(_ink)
	if _changed.soft:
		_soft_map.update(_soft)
	_changed = {"cut": false, "ink": false, "soft": false}


func _wrapped(at: Vector2) -> Vector2:
	var x := roundf(fposmod(at.x, 1.0) * GRID) / GRID
	return Vector2(x, roundf(clampf(at.y, 0.0, 0.985) * GRID) / GRID)


func _scratch(from: Vector2, to: Vector2, weight: float) -> void:
	var a := from * pixels
	var b := to * pixels
	var size := 1.25 * weight * pixels / 1024.0
	size = maxf(size, 0.62)
	var steps := maxi(1, ceili(a.distance_to(b) / 0.9))
	for i: int in steps + 1:
		var at := a.lerp(b, float(i) / steps)
		var stretch := clampf(0.19 / girth(at.y / pixels), 1.0, 3.0) # Narrower toward the tip.
		var wide := ceili(size * stretch)
		var high := ceili(size)
		for y: int in range(floori(at.y) - high, floori(at.y) + high + 2):
			if y < 0 or y >= pixels:
				continue
			for x: int in range(floori(at.x) - wide, floori(at.x) + wide + 2):
				var away := Vector2((x + 0.5 - at.x) / stretch, y + 0.5 - at.y).length()
				var deep := clampf(size + 0.5 - away, 0.0, 1.0)
				var column := posmod(x, pixels)
				if deep > 0.0 and deep > _cut.get_pixel(column, y).r:
					_cut.set_pixel(column, y, Color(deep, deep, deep))
	_changed.cut = true


func _dab(at: Vector2, radius: float, channel: int, amount: float) -> void:
	var middle := Vector2(fposmod(at.x, 1.0), clampf(at.y, 0.0, 1.0)) * SOFT
	for y: int in range(maxi(0, floori(middle.y - radius)), mini(SOFT, ceili(middle.y + radius))):
		for x: int in range(floori(middle.x - radius), ceili(middle.x + radius)):
			var near := 1.0 - Vector2(x + 0.5, y + 0.5).distance_to(middle) / radius
			if near > 0.0:
				var column := posmod(x, SOFT)
				var was := _soft.get_pixel(column, y)
				was[channel] = clampf(was[channel] + amount * minf(near * 2.0, 1.0), 0.0, 1.0)
				_soft.set_pixel(column, y, was)
	_changed.soft = true


func _average(channel: int) -> float:
	var total := 0.0
	for y: int in SOFT:
		for x: int in SOFT:
			total += _soft.get_pixel(x, y)[channel]
	return total / (SOFT * SOFT)


func _mark_inked() -> void:
	end_stroke()
	for stroke: Dictionary in strokes:
		var line := stroke.points as PackedVector2Array
		var middle := line[line.size() / 2] * pixels
		stroke.inked = _ink.get_pixel(mini(int(middle.x), pixels - 1), mini(int(middle.y), pixels - 1)).r > 0.25


# Keeping it

## Each line is its first point in four bytes, then a signed byte for each step.
func capture() -> Dictionary:
	_mark_inked()
	var lines: Array[String] = []
	for stroke: Dictionary in strokes:
		var line := stroke.points as PackedVector2Array
		var bytes := PackedByteArray()
		bytes.resize(6)
		bytes[0] = 1 if stroke.inked else 0
		bytes[1] = clampi(roundi(float(stroke.weight) * 100.0), 1, 255)
		bytes.encode_u16(2, roundi(line[0].x * GRID))
		bytes.encode_u16(4, roundi(line[0].y * GRID))
		for i: int in range(1, line.size()):
			var from := Vector2i((line[i - 1] * GRID).round())
			var to := Vector2i((line[i] * GRID).round())
			var parts := maxi(1, ceili(maxi(absi(to.x - from.x), absi(to.y - from.y)) / 127.0))
			for part: int in parts:
				var a := Vector2i(Vector2(from).lerp(to, float(part) / parts).round())
				var b := Vector2i(Vector2(from).lerp(to, float(part + 1) / parts).round())
				bytes.append((b.x - a.x) & 0xff)
				bytes.append((b.y - a.y) & 0xff)
		lines.append(Marshalls.raw_to_base64(bytes))
	return {"lines": lines, "soft": Marshalls.raw_to_base64(_soft.get_data().compress(FileAccess.COMPRESSION_ZSTD))}


func restore(state: Dictionary) -> void:
	clean()
	for text: Variant in state.get("lines", []) as Array:
		var bytes := Marshalls.base64_to_raw(String(text))
		if bytes.size() < 6:
			continue
		var at := Vector2i(bytes.decode_u16(2), bytes.decode_u16(4))
		var line := PackedVector2Array([Vector2(at) / GRID])
		for i: int in range(6, bytes.size() - 1, 2):
			at += Vector2i(bytes.decode_s8(i), bytes.decode_s8(i + 1))
			line.append(Vector2(at) / GRID)
		var weight := bytes[1] / 100.0
		_scratch(line[0], line[0], weight)
		for i: int in range(1, line.size()):
			_scratch(line[i - 1], line[i], weight)
		strokes.append({"points": line, "weight": weight, "inked": bytes[0] == 1})
		points += line.size()
	# Only the lines that were rubbed are black.
	var all := strokes.duplicate()
	if all.all(func(stroke: Dictionary) -> bool: return stroke.inked):
		_ink.copy_from(_cut)
	elif all.any(func(stroke: Dictionary) -> bool: return stroke.inked):
		var whole := _cut
		_cut = Image.create_empty(pixels, pixels, false, Image.FORMAT_L8)
		for stroke: Dictionary in strokes:
			if stroke.inked:
				var line := stroke.points as PackedVector2Array
				_scratch(line[0], line[0], float(stroke.weight))
				for i: int in range(1, line.size()):
					_scratch(line[i - 1], line[i], float(stroke.weight))
		_ink = _cut
		_cut = whole
	var soft := Marshalls.base64_to_raw(String(state.get("soft", ""))).decompress(SOFT * SOFT * 4, FileAccess.COMPRESSION_ZSTD) if String(state.get("soft", "")) != "" else PackedByteArray()
	if soft.size() == SOFT * SOFT * 4:
		_soft = Image.create_from_data(SOFT, SOFT, false, Image.FORMAT_RGBA8, soft)
	_changed = {"cut": true, "ink": true, "soft": true}
	refresh()


## Evens out the picture for looking at from further away, once it is done.
func settle() -> void:
	for pair: Array in [[_cut, &"cut_map"], [_ink, &"ink_map"]]:
		var picture := (pair[0] as Image).duplicate() as Image
		picture.generate_mipmaps()
		_paint.set_shader_parameter(pair[1] as StringName, ImageTexture.create_from_image(picture))
