class_name PierBumpersMesh
extends RefCounted
## Gathers the parts of a car or a ride into one mesh for bumpers_worn.gdshader, so
## that it is a single draw however many parts it has.

## Color, roughness, metal, rust and glow. "paint" and "trim" take the owner's colors.
const LOOKS: Dictionary[String, Array] = {
	"paint": ["ffffff", 0.62, 0.0, 0.3, 0.0],
	"vinyl": ["ffffff", 0.6, 0.0, 0.0, 0.0], # In the second color
	"trim": ["ffffff", 0.62, 0.0, 0.4, 0.0],
	"chrome": ["b9b2a4", 0.36, 0.5, 0.34, 0.0],
	"rubber": ["24211f", 0.93, 0.0, 0.0, 0.0],
	"gray": ["5b5751", 0.9, 0.0, 0.0, 0.0],
	"dark": ["1b1816", 0.95, 0.0, 0.1, 0.0],
	"iron": ["4a4744", 0.7, 0.5, 0.45, 0.0],
	"gold": ["9a7a3e", 0.5, 0.6, 0.12, 0.0],
	"leather": ["6d2f28", 0.7, 0.0, 0.0, 0.0],
	"cream": ["cfc0a0", 0.75, 0.0, 0.22, 0.0],
	"teal": ["4b7f79", 0.75, 0.0, 0.3, 0.0],
	"coral": ["a8503f", 0.75, 0.0, 0.3, 0.0],
	"wood": ["6f6354", 0.9, 0.0, 0.0, 0.0],
	"lens": ["e8d9ae", 0.25, 0.0, 0.0, 2.6],
	"red_lens": ["8e2a1c", 0.3, 0.0, 0.0, 1.6],
	"tape": ["b3aa93", 0.95, 0.0, 0.0, 0.0],
}

static var _paint: ShaderMaterial

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _surface := PackedVector2Array() # Roughness and metal.
var _wear := PackedVector2Array() # Rust and glow.


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://game/props/pier/bumpers_worn.gdshader")
		_paint.set_shader_parameter(&"rust_picture", load("res://art/textures/pier_rust/color.jpg"))
		_paint.set_shader_parameter(&"numbers", load("res://art/textures/pier_bumpers/numbers.png"))
	return _paint


func add(mesh: Mesh, look: String, at := Transform3D.IDENTITY) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] != null:
		var flat := PackedVector3Array()
		var flat_normals := PackedVector3Array()
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			flat.append(points[i])
			flat_normals.append(normals[i])
		points = flat
		normals = flat_normals
	_put(at * points, Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * normals, look)


func block(size: Vector3, at: Vector3, look: String, radius := 0.0, turn := Vector3.ZERO) -> void:
	var mesh: Mesh = Blocks.rounded_mesh(size, radius, "#ffffff")
	if radius <= 0.0:
		mesh = BoxMesh.new()
		(mesh as BoxMesh).size = size
	add(mesh, look, Transform3D(Basis.from_euler(turn), at))


func ball(size: Vector3, at: Vector3, look: String, sides := 14) -> void:
	add(Shapes.sphere(size, null, sides), look, Transform3D(Basis.IDENTITY, at))


## A turned shape. `axis` is where its top points.
func turned(outline: Array[Vector2], at: Vector3, look: String, axis := Vector3.UP, sides := 16) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), null, sides), look, Transform3D(Basis(Quaternion(Vector3.UP, axis.normalized())), at))


func rod(path: Array[Vector3], radius: float, look: String, sides := 8) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, null, sides), look)


func ring(radius: float, thick: float, at: Transform3D, look: String, steps := 28, sides := 8) -> void:
	var rows: Array[PackedVector3Array] = []
	for i: int in sides + 1:
		var row := PackedVector3Array()
		var way := TAU * i / sides
		for j: int in steps + 1:
			var turn := TAU * j / steps
			row.append(at * (Vector3(cos(turn), 0, sin(turn)) * (radius + cos(way) * thick) + Vector3.UP * sin(way) * thick))
		rows.append(row)
	sheet(rows, look, false, true)


## A bar whose thickness changes along the way.
func limb(path: Array[Vector3], radii: Array[float], look: String, sides := 12) -> void:
	_put_sheet(limb_rows(path, radii, sides), look, false, true, true)


## A smooth surface through rows of points. `inside` turns it over, and a
## `closed` one joins its first and last columns without a crease.
func sheet(rows: Array[PackedVector3Array], look: String, inside := false, closed := false) -> void:
	_put_sheet(rows, look, inside, closed, false)


func commit() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _surface
	arrays[Mesh.ARRAY_TEX_UV2] = _wear
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint())
	return mesh


static func limb_rows(path: Array[Vector3], radii: Array[float], sides: int) -> Array[PackedVector3Array]:
	var rows: Array[PackedVector3Array] = []
	var across := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along)
		var row := PackedVector3Array()
		for j: int in sides + 1:
			var turn := TAU * j / sides
			row.append(path[i] + (across * cos(turn) + up * sin(turn)) * radii[i])
		rows.append(row)
	return rows


## Normals for rows of points, from their neighbors.
static func smooth(rows: Array[PackedVector3Array], inside: bool, closed: bool) -> Array[PackedVector3Array]:
	var made: Array[PackedVector3Array] = []
	var last := rows[0].size() - 1
	for i: int in rows.size():
		var normals := PackedVector3Array()
		for j: int in last + 1:
			var left := (last - 1 if closed else 0) if j == 0 else j - 1
			var right := (1 if closed else last) if j == last else j + 1
			var across := rows[i][right] - rows[i][left]
			var up := rows[mini(i + 1, rows.size() - 1)][j] - rows[maxi(i - 1, 0)][j]
			if across.length_squared() < 1e-12: # A pole, where the whole row is one point.
				var near := 1 if i == 0 else rows.size() - 2
				across = rows[near][right] - rows[near][left]
			var normal := up.cross(across).normalized()
			normals.append(-normal if inside else normal)
		made.append(normals)
	return made


func _put_sheet(rows: Array[PackedVector3Array], look: String, inside: bool, closed: bool, capped: bool) -> void:
	var normals := smooth(rows, inside, closed)
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	for i: int in rows.size() - 1:
		for j: int in rows[i].size() - 1:
			for corner: Vector2i in ([Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] if inside \
					else [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]) as Array[Vector2i]:
				points.append(rows[i + corner.x][j + corner.y])
				ways.append(normals[i + corner.x][j + corner.y])
	_put(points, ways, look)
	if capped:
		for end: int in [0, rows.size() - 1]:
			var middle := Vector3.ZERO
			for j: int in rows[end].size() - 1:
				middle += rows[end][j] / (rows[end].size() - 1)
			var out := (rows[end][1] - middle).cross(rows[end][0] - middle).normalized() * (-1.0 if end == 0 else 1.0)
			var cap := PackedVector3Array()
			for j: int in rows[end].size() - 1:
				cap.append_array([middle, rows[end][j + (1 if end == 0 else 0)], rows[end][j + (0 if end == 0 else 1)]])
			var flat := PackedVector3Array()
			flat.resize(cap.size())
			flat.fill(out)
			_put(cap, flat, look)


func _put(points: PackedVector3Array, normals: PackedVector3Array, look: String) -> void:
	var spec := LOOKS[look]
	var color := Color(String(spec[0])).srgb_to_linear()
	color.a = 0.5 if look == "paint" else 0.0 if look in ["trim", "vinyl"] else 1.0
	var colors := PackedColorArray()
	var surface := PackedVector2Array()
	var wear := PackedVector2Array()
	for list: Variant in [colors, surface, wear]:
		list.resize(points.size())
	colors.fill(color)
	surface.fill(Vector2(spec[1], spec[2]))
	wear.fill(Vector2(spec[3], spec[4]))
	_points.append_array(points)
	_normals.append_array(normals)
	_colors.append_array(colors)
	_surface.append_array(surface)
	_wear.append_array(wear)
