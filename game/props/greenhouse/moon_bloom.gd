class_name MoonBloom
extends Flora
## Adds flowers that open to Flora. Grow the same flower closed and open, and
## `opening` makes one mesh of it that the bloom shader opens on the graphics card.
##
##   var grow := func(sprout: MoonBloom, number: int, open: float) -> void: ...
##   node.mesh = MoonBloom.opening(5, 7, grow, MoonBloom.paint())
##   node.set_instance_shader_parameter(&"open", 1.0)

const BLOOM_SHADER := preload("res://game/props/greenhouse/bloom.gdshader")

static var _paints: Dictionary[String, ShaderMaterial] = {}


static func paint(strength := 2.2, color := Color("9fc4ff")) -> ShaderMaterial:
	var key := "%.2f %s" % [strength, color]
	if not _paints.has(key):
		var made := ShaderMaterial.new()
		made.shader = BLOOM_SHADER
		made.set_shader_parameter(&"strength", strength)
		made.set_shader_parameter(&"glow_color", color)
		_paints[key] = made
	return _paints[key]


## One mesh of `count` flowers. `grow` is called twice for each, with 0 for
## closed and 1 for open, and must do the same steps both times.
static func opening(seed_number: int, count: int, grow: Callable, paint_with: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var ways := PackedFloat32Array()
	var turns := PackedFloat32Array()
	var indices := PackedInt32Array()
	var box := AABB()
	for number: int in count:
		var shut := MoonBloom.new(seed_number * 101 + number)
		var wide := MoonBloom.new(seed_number * 101 + number)
		grow.call(shut, number, 0.0)
		grow.call(wide, number, 1.0)
		var turn := shut.random.randf()
		var first := points.size()
		points.append_array(shut._points)
		normals.append_array(shut._normals)
		colors.append_array(shut._colors)
		for i: int in shut._points.size():
			var way := wide._points[i] - shut._points[i]
			var lean := wide._normals[i] - shut._normals[i]
			ways.append_array([way.x, way.y, way.z, turn])
			turns.append_array([lean.x, lean.y, lean.z, 0.0])
			box = box.expand(wide._points[i])
		for index: int in shut._indices:
			indices.append(first + index)
	var made := ArrayMesh.new()
	if points.is_empty():
		return made
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = ways
	arrays[Mesh.ARRAY_CUSTOM1] = turns
	arrays[Mesh.ARRAY_INDEX] = indices
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	made.surface_set_material(0, paint_with)
	made.custom_aabb = made.get_aabb().merge(box).grow(0.03)
	return made


## A trumpet like a morning glory's, along +Y. Closed, it is a furled bud.
func trumpet(at: Transform3D, length: float, radius: float, open: float, color: Color, throat := Color("b9c98a")) -> void:
	_sheet(at, 7, 15,
			func(up: float, angle: float) -> Vector3:
				var bud := (0.05 + 0.13 * sin(PI * pow(up, 0.8))) * radius * (1.0 - 0.75 * up * up)
				var flare := (0.1 + 0.08 * up + 0.82 * pow(smoothstep(0.42, 1.0, up), 1.4)) * radius * (1.0 + 0.05 * cos(angle * 5.0) * up)
				var twist := angle + (1.0 - open) * up * 2.4
				var high := lerpf(up * length, length * (0.98 * (1.0 - pow(1.0 - up, 1.7)) - 0.1 * smoothstep(0.8, 1.0, up)), open)
				var wide := lerpf(bud, flare, open)
				return Vector3(cos(twist) * wide, high, sin(twist) * wide),
			func(up: float, angle: float) -> Color:
				var star := pow(0.5 + 0.5 * cos(angle * 5.0), 4.0) * 0.6 * up
				var made := throat.lerp(color, smoothstep(0.15, 0.55, up)).lerp(color.lightened(0.85), star * 1.6)
				made.a = 0.25 * up
				return made)
	for i: int in 5:
		leaf(at * aim(Vector3.ZERO, 72.0 * i, 62.0), length * 0.3, radius * 0.22, 10.0, Color("5d7a48"), Color(0, 0, 0, 0), [0.6, 1.0, 0.0], 14.0, 0.1)


## A ribbed paper lantern that hangs down from `at`. Open, its mouth curls up
## around a lit berry.
func lantern(at: Transform3D, height: float, radius: float, open: float, color: Color) -> void:
	_sheet(at, 7, 12,
			func(down: float, angle: float) -> Vector3:
				var rib := 1.0 + 0.09 * absf(cos(angle * 3.0)) - 0.06
				var shut := pow(sin(PI * clampf(down * 0.93 + 0.05, 0.0, 1.0)), 0.75) * (1.0 - 0.3 * down)
				var bell := pow(sin(PI * clampf(down * 0.62 + 0.05, 0.0, 1.0)), 0.7) * (1.0 + 0.32 * smoothstep(0.75, 1.0, down))
				var wide := radius * lerpf(shut, bell, open) * rib
				var low := height * lerpf(down, down * 0.8 - 0.12 * smoothstep(0.86, 1.0, down), open)
				return Vector3(cos(angle) * wide, -low, sin(angle) * wide),
			func(down: float, angle: float) -> Color:
				var rib := pow(absf(cos(angle * 3.0)), 8.0)
				var made := color.darkened(0.3 * rib).lerp(color.lightened(0.3), down)
				made.a = 0.0
				return made)
	blob(at * Vector3(0, -height * 0.5, 0), Vector3.ONE * radius * 0.36, Color("fdfdf4"), 5, 8)


## A low cushion with a lumpy top, for moss. `lumps` are (x, z, radius).
func cushion(radius: float, height: float, lumps: Array[Vector3], color: Color) -> void:
	var lean := random.randf() * TAU
	_sheet(Transform3D.IDENTITY, 13, 34,
			func(out: float, angle: float) -> Vector3:
				var edge := 0.84 + 0.1 * sin(angle * 2.0 + lean) + 0.06 * sin(angle * 5.0 + lean * 3.0)
				var flat := Vector2.from_angle(angle) * maxf(out, 0.01) * radius * edge
				return Vector3(flat.x, cushion_height(flat, radius * edge, height, lumps), flat.y),
			func(out: float, angle: float) -> Color:
				var made := color.lerp(Color("7f9440"), 0.35 + 0.35 * sin(angle * 3.0 + out * 9.0 + lean)).darkened(0.35 * smoothstep(0.7, 1.0, out))
				made.a = 0.0
				return made)


static func cushion_height(at: Vector2, radius: float, height: float, lumps: Array[Vector3]) -> float:
	var up := 0.0
	for lump: Vector3 in lumps:
		up = maxf(up, sqrt(maxf(1.0 - at.distance_squared_to(Vector2(lump.x, lump.y)) / (lump.z * lump.z), 0.0)))
	return height * (0.35 + 0.65 * up) * sqrt(maxf(1.0 - pow(at.length() / radius, 4.0), 0.0))


## A smooth surface from a function of 0 to 1 along it and an angle around it.
func _sheet(at: Transform3D, rows: int, sides: int, shape: Callable, color: Callable) -> void:
	const NEAR := 0.004
	var first := _points.size()
	for i: int in rows + 1:
		var along := float(i) / rows
		for side: int in sides:
			var angle := TAU * side / sides
			var low := maxf(along - NEAR, 0.0)
			var high := minf(along + NEAR, 1.0)
			var rise: Vector3 = shape.call(high, angle) - shape.call(low, angle)
			var turn: Vector3 = shape.call(along, angle + 0.02) - shape.call(along, angle - 0.02)
			_points.append(at * (shape.call(along, angle) as Vector3))
			_normals.append((at.basis * rise.cross(turn)).normalized())
			_colors.append(color.call(along, angle))
	for i: int in rows:
		for side: int in sides:
			var next := (side + 1) % sides
			var row := first + i * sides
			_quad(row + side, row + sides + side, row + sides + next, row + next)
