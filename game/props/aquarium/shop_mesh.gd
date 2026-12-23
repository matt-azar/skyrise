class_name ShopMesh
extends RefCounted
## Gathers many colored shapes into one mesh, so a toy, a jar shelf or a whole
## skeleton is a single draw.

## Below 1, rounds are made with fewer sides, for small things in numbers.
var detail := 1.0

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()

static var _balls: Dictionary[int, ArrayMesh] = {}
static var _finishes: Dictionary[String, StandardMaterial3D] = {}


## The material for these meshes: their own colors with this roughness.
static func finish(roughness := 0.6, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [roughness, metallic, glow]
	if not _finishes.has(key):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.roughness = roughness
		made.metallic = metallic
		if glow > 0.0:
			made.emission_enabled = true
			made.emission = Color.WHITE
			made.emission_energy_multiplier = glow
		_finishes[key] = made
	return _finishes[key]


func add(mesh: Mesh, at: Transform3D, color: Color) -> ShopMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] != null:
		var flat_points := PackedVector3Array()
		var flat_normals := PackedVector3Array()
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			flat_points.append(points[i])
			flat_normals.append(normals[i])
		points = flat_points
		normals = flat_normals
	return _put(at * points, Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * normals, color)


## An ellipsoid.
func ball(size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO, segments := 14) -> ShopMesh:
	segments = maxi(roundi(segments * detail), 6)
	if not _balls.has(segments):
		_balls[segments] = Shapes.sphere(Vector3.ONE, null, segments)
	return add(_balls[segments], Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at), color)


func rod(path: Array[Vector3], radius: float, color: Color, sides := 6) -> ShopMesh:
	return add(Shapes.tube(PackedVector3Array(path), radius, null, sides), Transform3D.IDENTITY, color)


func block(size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> ShopMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh, Transform3D(Basis.from_euler(turn), at), color)


func turned(outline: Array[Vector2], at: Vector3, color: Color, segments := 16, turn := Vector3.ZERO) -> ShopMesh:
	return add(Shapes.lathe(PackedVector2Array(outline), null, maxi(roundi(segments * detail), 5)), Transform3D(Basis.from_euler(turn), at), color)


func cut(outline: PackedVector2Array, depth: float, at: Transform3D, color: Color) -> ShopMesh:
	return add(Shapes.prism(outline, depth, null), at, color)


## A soft bar whose thickness changes along the way, for bones and arms.
## `girths` holds [half width, half height] for each point, and `side` is the
## way the width goes at the start.
func limb(path: Array[Vector3], girths: Array[Vector2], color: Color, sides := 8, side := Vector3.ZERO, tip := Color.TRANSPARENT) -> ShopMesh:
	sides = maxi(roundi(sides * detail), 4)
	var count := path.size()
	var rings: Array[PackedVector3Array] = []
	var ways: Array[PackedVector3Array] = []
	var across := side
	for i: int in count:
		var along := (path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along).normalized()
		var girth := girths[i].max(Vector2.ONE * 0.0002)
		var before := girths[maxi(i - 1, 0)]
		var after := girths[mini(i + 1, count - 1)]
		var run := maxf(path[mini(i + 1, count - 1)].distance_to(path[maxi(i - 1, 0)]), 0.0001)
		var slope := ((after.x + after.y) - (before.x + before.y)) / 2.0 / run
		var ring := PackedVector3Array()
		var way := PackedVector3Array()
		for j: int in sides:
			var angle := TAU * j / sides
			ring.append(path[i] + across * cos(angle) * girth.x + up * sin(angle) * girth.y)
			var out := (across * cos(angle) * girth.y + up * sin(angle) * girth.x).normalized()
			way.append((out - along * slope).normalized())
		rings.append(ring)
		ways.append(way)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var end := tip if tip.a > 0.0 else color
	for i: int in count - 1:
		var near := color.lerp(end, float(i) / (count - 1))
		var far := color.lerp(end, float(i + 1) / (count - 1))
		for j: int in sides:
			var k := (j + 1) % sides
			points.append_array([rings[i][j], rings[i + 1][k], rings[i + 1][j], rings[i][j], rings[i][k], rings[i + 1][k]])
			normals.append_array([ways[i][j], ways[i + 1][k], ways[i + 1][j], ways[i][j], ways[i][k], ways[i + 1][k]])
			colors.append_array([near, far, far, near, near, far])
	for last: int in [0, count - 1]:
		if girths[last].length() < 0.001:
			continue
		var out := (path[last] - path[1 if last == 0 else last - 1]).normalized()
		for j: int in range(1, sides - 1):
			var a := j if last == 0 else j + 1
			var b := j + 1 if last == 0 else j
			points.append_array([rings[last][0], rings[last][b], rings[last][a]])
			normals.append_array([out, out, out])
			var tint := color if last == 0 else end
			colors.append_array([tint, tint, tint])
	_points.append_array(points)
	_normals.append_array(normals)
	_colors.append_array(colors)
	return self


## For many small things of one kind.
static func rough(new_detail: float) -> ShopMesh:
	var made := ShopMesh.new()
	made.detail = new_detail
	return made


## Everything another one holds, moved.
func join(other: ShopMesh, at: Transform3D) -> ShopMesh:
	_points.append_array(_wound(at * other._points, at))
	_normals.append_array(_wound(Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * other._normals, at))
	_colors.append_array(other._colors)
	return self


func triangles() -> int:
	return _points.size() / 3


func commit(material: Material = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material if material != null else finish())
	return mesh


## Turns triangles the right way round again after a mirroring move.
static func _wound(points: PackedVector3Array, at: Transform3D) -> PackedVector3Array:
	if at.basis.determinant() >= 0.0:
		return points
	for i: int in range(0, points.size(), 3):
		var kept := points[i]
		points[i] = points[i + 1]
		points[i + 1] = kept
	return points


func _put(points: PackedVector3Array, normals: PackedVector3Array, color: Color) -> ShopMesh:
	_points.append_array(points)
	_normals.append_array(normals)
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	_colors.append_array(colors)
	return self
