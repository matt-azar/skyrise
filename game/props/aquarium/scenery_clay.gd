class_name Clay
extends RefCounted
## Underwater shapes gathered into one mesh. scenery.gdshaderinc says what each
## corner carries. Set the pen (paint, shine, pattern), then add shapes.

const ROCK := 0.0
const POLYPS := 1.0
const MAZE := 2.0
const SAND := 3.0
const PLAIN := 4.0

var paint := Color.WHITE
## How much it shines under black light, 0 to 1.
var shine := 0.0
## Which height map, and how often it repeats in a meter.
var pattern := Vector2(ROCK, 1.0)

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var states := PackedVector2Array()
var patterns := PackedVector2Array()
var indices := PackedInt32Array()


func pen(color: Color, new_shine := 0.0, map := ROCK, repeats := 1.0) -> Clay:
	paint = color
	shine = new_shine
	pattern = Vector2(map, repeats)
	return self


func corner(at: Vector3, normal: Vector3, color: Color, loose := 0.0) -> int:
	points.append(at)
	normals.append(normal)
	colors.append(Color(color.r, color.g, color.b, loose))
	states.append(Vector2(1.0, shine))
	patterns.append(pattern)
	return points.size() - 1


## Adds a triangle, wound so that it faces the way its normals do. Where rock
## folds tightly they can mislead, and `out` helps to decide.
func triangle(a: int, b: int, c: int, out := Vector3.ZERO) -> void:
	var face := (points[b] - points[a]).cross(points[c] - points[a])
	if face.length_squared() < 1e-14:
		return
	if face.dot((normals[a] + normals[b] + normals[c]).normalized() + out * 1.4) >= 0.0:
		indices.append_array(PackedInt32Array([a, c, b]))
	else:
		indices.append_array(PackedInt32Array([a, b, c]))


## A bent, tapering bar with a round tip. One radius, color and looseness for each point.
func tube(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, tints: PackedColorArray = [], loose: PackedFloat32Array = []) -> void:
	var across := Vector3.ZERO
	var rows: Array[int] = []
	var along := Vector3.UP
	for i: int in path.size():
		along = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along).normalized()
		rows.append(points.size())
		var tint := tints[mini(i, tints.size() - 1)] if not tints.is_empty() else paint
		var give := loose[mini(i, loose.size() - 1)] if not loose.is_empty() else 0.0
		for side: int in sides:
			var out := across * cos(TAU * side / sides) + up * sin(TAU * side / sides)
			corner(path[i] + out * radii[i], out, tint, give)
	for i: int in path.size() - 1:
		for side: int in sides:
			var next := (side + 1) % sides
			triangle(rows[i] + side, rows[i] + next, rows[i + 1] + next)
			triangle(rows[i] + side, rows[i + 1] + next, rows[i + 1] + side)
	var end := path.size() - 1
	if radii[end] > 0.0015:
		var tip := corner(path[end] + along * radii[end] * 0.7, along,
				tints[mini(end, tints.size() - 1)] if not tints.is_empty() else paint,
				loose[mini(end, loose.size() - 1)] if not loose.is_empty() else 0.0)
		for side: int in sides:
			triangle(rows[end] + side, rows[end] + (side + 1) % sides, tip)


## A curved sheet. `shape` gets two numbers from 0 to 1 and returns a point.
## `tint`, if given, gets the same and returns a color whose alpha is looseness.
## The sheet faces away from `middle`, or along `facing` when that is given.
func patch(across: int, down: int, shape: Callable, middle: Vector3, tint := Callable(), facing := Vector3.ZERO) -> void:
	var first := points.size()
	for j: int in down + 1:
		for i: int in across + 1:
			var u := float(i) / across
			var v := float(j) / down
			var color: Color = tint.call(u, v) if tint.is_valid() else Color(paint, 0.0)
			corner(shape.call(u, v), Vector3.ZERO, color, color.a)
	var sums := PackedVector3Array()
	sums.resize(points.size() - first)
	var faces: Array[Vector3i] = []
	for j: int in down:
		for i: int in across:
			var a := j * (across + 1) + i
			for face: Vector3i in [Vector3i(a, a + 1, a + across + 2), Vector3i(a, a + across + 2, a + across + 1)]:
				var normal := (points[first + face.y] - points[first + face.x]).cross(points[first + face.z] - points[first + face.x])
				if normal.length_squared() < 1e-16:
					continue
				faces.append(face)
				for k: int in 3:
					sums[face[k]] += normal
	# The two ends of a closed sheet share their normals.
	for j: int in down + 1:
		var a := j * (across + 1)
		if points[first + a].distance_squared_to(points[first + a + across]) < 1e-8:
			var both := sums[a] + sums[a + across]
			sums[a] = both
			sums[a + across] = both
	var out := 0.0
	for i: int in sums.size():
		out += sums[i].dot(facing if facing != Vector3.ZERO else points[first + i] - middle)
	for i: int in sums.size():
		normals[first + i] = (sums[i] * signf(out)).normalized() if sums[i].length_squared() > 0.0 else Vector3.UP
	for face: Vector3i in faces:
		triangle(first + face.x, first + face.y, first + face.z)


## Takes in a finished mesh, such as those from Shapes and Blocks.
func absorb(mesh: Mesh, place: Transform3D) -> void:
	for surface: int in mesh.get_surface_count():
		var arrays := (mesh.surface_get_arrays(surface))
		var their_points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var their_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var first := points.size()
		for i: int in their_points.size():
			corner(place * their_points[i], (place.basis * their_normals[i]).normalized(), paint)
		var order := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			order = arrays[Mesh.ARRAY_INDEX]
		if order.is_empty():
			order = PackedInt32Array(range(their_points.size()))
		for i: int in range(0, order.size(), 3):
			triangle(first + order[i], first + order[i + 1], first + order[i + 2])


## A flat strip between two points, facing one way.
func ribbon(from: Vector3, to: Vector3, from_wide: float, to_wide: float, facing: Vector3, from_tint: Color, to_tint: Color) -> void:
	var across := (to - from).cross(facing).normalized()
	var a := corner(from - across * from_wide, facing, from_tint, from_tint.a)
	var b := corner(from + across * from_wide, facing, from_tint, from_tint.a)
	var c := corner(to + across * to_wide, facing, to_tint, to_tint.a)
	var d := corner(to - across * to_wide, facing, to_tint, to_tint.a)
	triangle(a, b, c)
	triangle(a, c, d)


func faces() -> PackedVector3Array:
	var result := PackedVector3Array()
	result.resize(indices.size())
	for i: int in indices.size():
		result[i] = points[indices[i]]
	return result


func add_to(mesh: ArrayMesh, id: String) -> void:
	if indices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = states
	arrays[Mesh.ARRAY_TEX_UV2] = patterns
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_name(mesh.get_surface_count() - 1, id)
