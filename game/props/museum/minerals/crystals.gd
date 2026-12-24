class_name MuseumCrystals
extends RefCounted
## Grows crystals and rocks as flat-faced meshes. Make one, add shapes to it,
## then call mesh(). COLOR.r runs from a crystal's root to its tip and COLOR.g
## differs for each crystal, which crystal.gdshader uses.

const FOLDER := "res://game/props/museum/minerals/"

## Weak, so that nothing outlives the floor.
static var _materials: Dictionary[String, WeakRef] = {}

var dice := RandomNumberGenerator.new()

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


func _init(seed_number: int) -> void:
	dice.seed = seed_number


## A shared material. `kind` is crystal, banded, opal, rock or iron. Colors are
## written as "#rrggbb".
static func material(kind: String, values: Dictionary = {}) -> ShaderMaterial:
	var key := kind + str(values)
	var made := (_materials[key].get_ref() if _materials.has(key) else null) as ShaderMaterial
	if made != null:
		return made
	made = ShaderMaterial.new()
	made.shader = load(FOLDER + kind + ".gdshader") as Shader
	for id: String in values:
		var value: Variant = values[id]
		made.set_shader_parameter(id, Color(String(value)) if value is String else value)
	_materials[key] = weakref(made)
	return made


func mesh(look: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, look)
	return made


## A six-sided crystal like quartz, rooted at `at.origin` and growing along +Y.
func spire(at: Transform3D, radius: float, length: float, sides := 6, tip := 1.5, taper := 0.92) -> void:
	var tone := dice.randf()
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	var shoulder := length - radius * tip
	for i: int in sides:
		var angle := TAU * i / sides
		var wide := radius * dice.randf_range(0.86, 1.1)
		low.append(at * (Vector3(cos(angle), 0, sin(angle)) * wide))
		high.append(at * (Vector3(cos(angle) * wide * taper, maxf(shoulder + radius * dice.randf_range(-0.35, 0.35), length * 0.15), sin(angle) * wide * taper)))
	var top := at * Vector3(radius * dice.randf_range(-0.2, 0.2), length, radius * dice.randf_range(-0.2, 0.2))
	var middle := at * Vector3(0, length * 0.4, 0)
	for i: int in sides:
		var next := (i + 1) % sides
		var near_top := 0.75
		_face([low[i], low[next], high[next]], [0.0, 0.0, near_top], tone, middle)
		_face([low[i], high[next], high[i]], [0.0, near_top, near_top], tone, middle)
		_face([high[i], high[next], top], [near_top, near_top, 1.0], tone, middle)


## A box-shaped crystal such as fluorite or pyrite, with its middle at `at`.
func cube(at: Transform3D, size: Vector3) -> void:
	var tone := dice.randf()
	var half := size / 2.0
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var point := Vector3.ZERO
				point[axis] = side * half[axis]
				point[(axis + 1) % 3] = corner.x * half[(axis + 1) % 3]
				point[(axis + 2) % 3] = corner.y * half[(axis + 2) % 3]
				corners.append(at * point)
			_face([corners[0], corners[1], corners[2]], [0.5, 0.8, 1.0], tone, at.origin)
			_face([corners[0], corners[2], corners[3]], [0.5, 1.0, 0.8], tone, at.origin)


## A double pyramid, such as magnetite, gold or alum.
func diamond(at: Transform3D, size: Vector3) -> void:
	var tone := dice.randf()
	var half := size / 2.0
	var ring: Array[Vector3] = [Vector3(half.x, 0, 0), Vector3(0, 0, half.z), Vector3(-half.x, 0, 0), Vector3(0, 0, -half.z)]
	for i: int in 4:
		for end: float in [-1.0, 1.0]:
			_face([at * ring[i], at * ring[(i + 1) % 4], at * Vector3(0, end * half.y, 0)], [0.6, 0.8, 1.0], tone, at.origin)


## Crystals standing on a patch, leaning outward, tallest in the middle.
func cluster(at: Vector3, count: int, spread: float, tall: float, radius: float, sides := 6, tip := 1.5) -> void:
	for i: int in count:
		var out := sqrt(dice.randf()) * spread if i > 0 else 0.0
		var angle := dice.randf() * TAU
		var share := (1.0 - 0.62 * out / maxf(spread, 0.001)) * dice.randf_range(0.65, 1.05)
		var way := Vector3(cos(angle) * out / maxf(spread, 0.001) * 0.75 + dice.randf_range(-0.12, 0.12), 1.0,
				sin(angle) * out / maxf(spread, 0.001) * 0.75 + dice.randf_range(-0.12, 0.12)).normalized()
		spire(aim(at + Vector3(cos(angle) * out, -tall * 0.06, sin(angle) * out), way, dice.randf() * TAU),
				radius * share * dice.randf_range(0.6, 1.15), tall * share, sides, tip)


## A lump of rock. `chips` makes it angular, `dents` leaves thumbprints.
func rock(at: Transform3D, size: Vector3, chips := 0.35, dents := 0.0, detail := 14, flat := true) -> void:
	var wobble := FastNoiseLite.new()
	wobble.seed = dice.randi() % 9999
	wobble.frequency = 0.9
	var cells := FastNoiseLite.new()
	cells.seed = wobble.seed
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	cells.frequency = 1.9
	var grid: Array[PackedVector3Array] = []
	for row: int in detail + 1:
		var line := PackedVector3Array()
		var climb := PI * row / detail
		for column: int in detail * 2 + 1:
			var angle := TAU * (column % (detail * 2)) / (detail * 2)
			var way := Vector3(sin(climb) * cos(angle), cos(climb), sin(climb) * sin(angle))
			var far := 1.0 + wobble.get_noise_3dv(way) * chips + wobble.get_noise_3dv(way * 3.1) * chips * 0.45
			if dents > 0.0:
				far -= dents * (1.0 - smoothstep(0.0, 1.0, (cells.get_noise_3dv(way) + 1.0) * 1.3))
			line.append(at * (way * far * size / 2.0))
		grid.append(line)
	var tone := dice.randf()
	for row: int in detail:
		for column: int in detail * 2:
			var a := grid[row][column]
			var b := grid[row][column + 1]
			var c := grid[row + 1][column + 1]
			var d := grid[row + 1][column]
			if row > 0:
				_face([a, b, c], [1.0, 1.0, 1.0], tone, at.origin)
			if row < detail - 1:
				_face([a, c, d], [1.0, 1.0, 1.0], tone, at.origin)
	if not flat:
		smooth()


## Shares normals between points that touch, for worn or melted surfaces.
func smooth() -> void:
	var sums: Dictionary[Vector3i, Vector3] = {}
	for i: int in _points.size():
		var key := Vector3i((_points[i] * 20000.0).round())
		sums[key] = sums.get(key, Vector3.ZERO) + _normals[i]
	for i: int in _points.size():
		_normals[i] = sums[Vector3i((_points[i] * 20000.0).round())].normalized()


## Native metal: small faceted lumps along branching twigs.
func branches(at: Vector3, way: Vector3, length: float, thick: float, depth: int) -> void:
	var steps := maxi(int(length / (thick * 0.9)), 2)
	var here := at
	for i: int in steps:
		way = (way + Vector3(dice.randf_range(-1, 1), dice.randf_range(-0.7, 0.9), dice.randf_range(-1, 1)) * 0.2).normalized()
		here += way * length / steps
		var size := thick * lerpf(1.0, 0.55, float(i) / steps) * dice.randf_range(0.8, 1.35)
		var pose := aim(here, way, dice.randf() * TAU)
		if dice.randf() < 0.5:
			diamond(pose, Vector3(size, size * 1.8, size) * 1.3)
		else:
			cube(pose, Vector3(size, size * 1.4, size))
		if depth > 0 and i > 0 and dice.randf() < 0.42:
			var side := way.cross(Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), dice.randf_range(-1, 1))).normalized()
			branches(here, (way * 0.6 + side).normalized(), length * dice.randf_range(0.3, 0.55), thick * 0.75, depth - 1)


static func aim(at: Vector3, up: Vector3, spin := 0.0) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP, up.normalized())) * Basis(Vector3.UP, spin), at)


## Adds a triangle facing away from `inside`.
func _face(corners: Array[Vector3], growth: Array[float], tone: float, inside: Vector3) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	var order: Array[int] = [0, 1, 2]
	if normal.dot((corners[0] + corners[1] + corners[2]) / 3.0 - inside) < 0.0:
		normal = -normal
		order = [0, 2, 1]
	for i: int in order:
		_points.append(corners[i])
		_normals.append(normal)
		_colors.append(Color(growth[i], tone, 0))
