class_name GreenhouseFlesh
extends Flora
## Plant parts that leaves and stems cannot make: curved sheets with a color on
## each side, ribbed cactus stems, and flowers that open.

const FLESH := preload("res://game/props/greenhouse/flesh.gdshader")
const PETAL := preload("res://game/props/greenhouse/petal.gdshader")
const CUSTOM := Mesh.ARRAY_CUSTOM_RGBA_FLOAT

static var _flesh: ShaderMaterial
static var _petal: ShaderMaterial

## The far side of points made by `sheet`, and how much they glow.
var _backs: Dictionary[int, Color] = {}


static func flesh() -> ShaderMaterial:
	if _flesh == null:
		_flesh = ShaderMaterial.new()
		_flesh.shader = FLESH
	return _flesh


static func petal() -> ShaderMaterial:
	if _petal == null:
		_petal = ShaderMaterial.new()
		_petal.shader = PETAL
	return _petal


## A curved surface through rows of points. Each row has a color, and `backs` is
## the same for the far side. The near side is the one that rows cross columns
## point to. `glow` is how much of the plant's light it gives off.
func sheet(grid: Array[PackedVector3Array], paints: Array[Color], backs: Array[Color], glow := 0.0) -> void:
	var first := _points.size()
	var wide := grid[0].size()
	for i: int in grid.size():
		for j: int in wide:
			var down := grid[mini(i + 1, grid.size() - 1)][j] - grid[maxi(i - 1, 0)][j]
			var closed := grid[i][0].is_equal_approx(grid[i][wide - 1])
			var next := grid[i][(j + 1) % wide if j < wide - 1 else (1 if closed else j)]
			var before := grid[i][j - 1 if j > 0 else (wide - 2 if closed else 0)]
			var normal := down.cross(next - before)
			_backs[_points.size()] = Color(backs[i], glow)
			_points.append(grid[i][j])
			_normals.append(normal.normalized() if normal.length_squared() > 1e-16 else Vector3.UP)
			_colors.append(paints[i])
	for i: int in grid.size() - 1:
		for j: int in wide - 1:
			var at := first + i * wide + j
			_quad(at, at + 1, at + wide + 1, at + wide)


## A cactus stem with upright ribs, and spines along them.
func ribbed(path: Array[Vector3], radius: float, ribs: int, color: Color, spine: Color) -> void:
	var grid: Array[PackedVector3Array] = []
	var paints: Array[Color] = []
	var across := Vector3.RIGHT
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along)
		var part := float(i) / (path.size() - 1)
		var left := 1.0 - minf(path[i].distance_to(path[path.size() - 1]) / radius, 1.0)
		var girth := radius * (0.9 + 0.1 * sin(part * PI) + 0.03 * sin(i * 1.3)) * sqrt(maxf(1.0 - left * left, 0.0))
		var row := PackedVector3Array()
		for j: int in ribs * 2 + 1:
			var angle := TAU * (j % (ribs * 2)) / (ribs * 2)
			var way := across * cos(angle) + up * sin(angle)
			var ridge := j % 2 == 0
			row.append(path[i] + way * girth * (1.0 if ridge else 0.6))
			if ridge and j < ribs * 2 and i > 0 and i < path.size() - 2:
				var turn := Basis.looking_at(way, along)
				for k: int in 4:
					var lean := turn * Basis.from_euler(Vector3(vary(0.0, 0.7), vary(0.0, 0.8), 0))
					_spine(row[j] - way * 0.002, lean, vary(0.021, 0.006), spine)
		grid.append(row)
		paints.append(shade(color, 0.05).lerp(color.lightened(0.15), part * part))
	var first := _points.size()
	sheet(grid, paints, paints)
	for i: int in _points.size() - first:
		if i % (ribs * 2 + 1) % 2 == 1: # Shade between the ribs.
			_colors[first + i] = _colors[first + i].darkened(0.42)
		_colors[first + i].a = 0.0


## One triangle, which is all a spine needs.
func _spine(at: Vector3, turn: Basis, length: float, color: Color) -> void:
	var first := _points.size()
	for corner: Vector3 in [Vector3(-0.0015, 0, 0), Vector3(0.0015, 0, 0), Vector3(0, 0, -length)]:
		_points.append(at + turn * corner)
		_normals.append(turn.y)
		_colors.append(Color(color, 0.0))
	_indices.append_array(PackedInt32Array([first, first + 2, first + 1]))


func mesh(paint: Material = null) -> ArrayMesh:
	var made := ArrayMesh.new()
	if _points.is_empty():
		return made
	var backs := PackedVector2Array()
	var glows := PackedVector2Array()
	for i: int in _points.size():
		var back: Color = _backs.get(i, Color(_colors[i], 0.0))
		backs.append(Vector2(back.r, back.g))
		glows.append(Vector2(back.b, back.a))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = backs
	arrays[Mesh.ARRAY_TEX_UV2] = glows
	arrays[Mesh.ARRAY_INDEX] = _indices
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint if paint != null else flesh())
	return made


## A flower whose petals open with the shader's `open`. It grows up along +Y.
## A ring is {count, length, width, color, tip, shut, open} with the last two as
## [lean from the axis, bend over the petal's length] in degrees. It may also
## have base (radius), rise (height), delay, turn and seam (darker edges).
static func petals(rings: Array[Dictionary]) -> ArrayMesh:
	const ROWS := 9
	const COLUMNS := 4
	const PROFILE: Array[float] = [0.34, 0.5, 0.68, 0.84, 0.96, 1.0, 0.94, 0.74, 0.4, 0.0]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var customs: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var indices := PackedInt32Array()
	var reach := 0.0
	var random_source := RandomNumberGenerator.new()
	random_source.seed = 58
	for ring: Dictionary in rings:
		var length: float = ring.length
		var shut: Array = ring.shut
		var wide: Array = ring.open
		reach = maxf(reach, length + float(ring.get("rise", 0.0)))
		for i: int in int(ring.count):
			var heading := TAU * (i + float(ring.get("turn", 0.0))) / int(ring.count) + random_source.randf_range(-0.05, 0.05)
			var long := length * random_source.randf_range(0.94, 1.04)
			var wobble := random_source.randf_range(-0.08, 0.08)
			var first := points.size()
			for row: int in ROWS + 1:
				var part := float(row) / ROWS
				var paint := (ring.color as Color).lerp(ring.tip, part)
				for column: int in COLUMNS + 1:
					var side := 2.0 * column / COLUMNS - 1.0
					var across := side * float(ring.width) * 0.5 * PROFILE[row]
					points.append(Vector3(across, long * part, 0))
					normals.append(Vector3.UP)
					colors.append(paint.darkened(0.07 * (1.0 - absf(side)) + float(ring.get("seam", 0.0)) * pow(absf(side), 3.0)))
					customs[0].append_array([long * part, across, heading, float(ring.get("delay", 0.0))])
					customs[1].append_array([deg_to_rad(shut[0]), deg_to_rad(shut[1]), deg_to_rad(wide[0]) + wobble, deg_to_rad(wide[1])])
					customs[2].append_array([float(ring.get("base", 0.01)), float(ring.get("rise", 0.0)), long, float(ring.width) * 1.1])
			for row: int in ROWS:
				for column: int in COLUMNS:
					var at := first + row * (COLUMNS + 1) + column
					var over := at + COLUMNS + 1
					indices.append_array(PackedInt32Array([at, at + 1, over + 1, at, over + 1, over]))
	var made := with_customs(points, normals, colors, customs, indices, petal())
	made.custom_aabb = AABB(Vector3(-reach, -reach * 0.5, -reach), Vector3(reach * 2.0, reach * 1.6, reach * 2.0))
	return made


## A mesh with three extra numbers-of-four at each point for its shader.
static func with_customs(points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		customs: Array[PackedFloat32Array], indices: PackedInt32Array, paint: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = customs[0]
	arrays[Mesh.ARRAY_CUSTOM1] = customs[1]
	arrays[Mesh.ARRAY_CUSTOM2] = customs[2]
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			(CUSTOM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (CUSTOM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (CUSTOM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	made.surface_set_material(0, paint)
	return made
