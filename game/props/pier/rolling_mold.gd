class_name PierRollingMold
extends RefCounted
## Casts many small painted shapes into one mesh with one material, so that a
## toy or a tool draws at once. Paint is written as for Blocks: "#c0a080 r0.6 m0.4 g1".

static var _paint: ShaderMaterial
static var _soft: ShaderMaterial

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _corners := PackedInt32Array()


static func material(soft := false) -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://game/props/pier/rolling_mold.gdshader")
		_soft = _paint.duplicate() as ShaderMaterial
		_soft.set_shader_parameter(&"wear", 0.14)
	return _soft if soft else _paint


## An egg shape that fits inside `size`.
func ball(size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO, sides := 14) -> PierRollingMold:
	var rings := maxi(sides / 2, 4)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	var half := size / 2.0
	for i: int in rings + 1:
		var up := PI * i / rings - PI / 2.0
		for j: int in sides + 1:
			var round := TAU * j / sides
			var way := Vector3(cos(up) * sin(round), sin(up), cos(up) * cos(round))
			points.append(way * half)
			normals.append((way / half).normalized())
			if i < rings and j < sides:
				var a := i * (sides + 1) + j
				var b := a + sides + 1
				corners.append_array([a, b, a + 1, a + 1, b, b + 1])
	return _pour(points, normals, corners, at, paint, turn)


func box(size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO, radius := 0.004) -> PierRollingMold:
	return _press(Blocks.rounded_mesh(size, radius, "#ffffff"), at, paint, turn)


## `outline` holds [radius, height] points.
func lathe(outline: Array[Vector2], at: Vector3, paint: String, turn := Vector3.ZERO, sides := 16) -> PierRollingMold:
	return _press(Shapes.lathe(PackedVector2Array(outline), null, sides), at, paint, turn)


## An upright cylinder, standing on `at`.
func rod(radius: float, height: float, at: Vector3, paint: String, turn := Vector3.ZERO, sides := 14) -> PierRollingMold:
	return lathe([Vector2.ZERO, Vector2(radius, 0), Vector2(radius, height), Vector2(0, height)], at, paint, turn, sides)


func tube(path: Array[Vector3], radius: float, paint: String, sides := 7) -> PierRollingMold:
	return _press(Shapes.tube(PackedVector3Array(path), radius, null, sides), Vector3.ZERO, paint, Vector3.ZERO)


func ring(radius: float, thick: float, at: Vector3, paint: String, turn := Vector3.ZERO, sides := 18) -> PierRollingMold:
	var path := PackedVector3Array()
	for i: int in sides + 1:
		path.append(Vector3(sin(TAU * i / sides), 0, cos(TAU * i / sides)) * radius)
	return _press(Shapes.tube(path, thick, null, 6), at, paint, turn)


func prism(outline: Array[Vector2], depth: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> PierRollingMold:
	return _press(Shapes.prism(PackedVector2Array(outline), depth, null), at, paint, turn)


func mesh(soft := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, material(soft))
	return made


## Many copies of a mesh, drawn at once.
static func crowd(shape: Mesh, count: int, colors := false, cells := false) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_colors = colors
	made.multimesh.use_custom_data = cells
	made.multimesh.mesh = shape
	made.multimesh.instance_count = count
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return made


func _press(shape: ArrayMesh, at: Vector3, paint: String, turn: Vector3) -> PierRollingMold:
	var arrays := shape.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		corners = arrays[Mesh.ARRAY_INDEX]
	else:
		corners = PackedInt32Array(range(points.size()))
	return _pour(points, arrays[Mesh.ARRAY_NORMAL], corners, at, paint, turn)


func _pour(points: PackedVector3Array, normals: PackedVector3Array, corners: PackedInt32Array, at: Vector3, paint: String, turn: Vector3) -> PierRollingMold:
	var words := paint.split(" ")
	var color := Color(words[0]).srgb_to_linear()
	color.a = 0.0
	var finish := Vector2(0.6, 0)
	for word: String in words.slice(1):
		var amount := word.substr(1).to_float()
		match word[0]:
			"r":
				finish.x = amount
			"m":
				finish.y = amount
			"g":
				color.a = amount / 8.0
	var place := Transform3D(Basis.from_euler(turn * (PI / 180.0)), at)
	var first := _points.size()
	for i: int in points.size():
		_points.append(place * points[i])
		_normals.append(place.basis * normals[i])
		_colors.append(color)
		_uvs.append(finish)
	for corner: int in corners:
		_corners.append(first + corner)
	return self
