class_name Bark
## Builds trunks and boughs as one mesh that carries a bark texture. Flora makes
## the leaves; this makes the wood.
##
##   var wood := Bark.new(3)
##   wood.limb([Vector3.ZERO, Vector3(0.1, 1, 0), Vector3(0.3, 2, 0)], [0.1, 0.08, 0.04], 10)
##   part(wood.mesh(Bark.material("greenhouse_bark")), Vector3.ZERO)

const SHADER := preload("res://game/props/greenhouse/bark.gdshader")
const TEXTURES := "res://art/textures/"
## How much wood one copy of the texture covers, in meters.
const TILE := 1.1

static var _materials: Dictionary[String, ShaderMaterial] = {}

var random := RandomNumberGenerator.new()
var lumps := FastNoiseLite.new()

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _tangents := PackedFloat32Array()
var _colors := PackedColorArray()
var _places := PackedVector2Array()
var _indices := PackedInt32Array()


func _init(seed_number := 1) -> void:
	random.seed = seed_number
	lumps.seed = seed_number
	lumps.frequency = 1.0


static func material(texture: String, tint := Color(0.62, 0.52, 0.42), own_color := 0.35, carving := Vector3.ZERO) -> ShaderMaterial:
	var key := "%s %s %s %s" % [texture, tint, own_color, carving]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"bark", load(TEXTURES + texture + "/color.jpg"))
		made.set_shader_parameter(&"bark_normal", load(TEXTURES + texture + "/normal.jpg"))
		made.set_shader_parameter(&"bark_arm", load(TEXTURES + texture + "/arm.jpg"))
		made.set_shader_parameter(&"tint", tint)
		made.set_shader_parameter(&"own_color", own_color)
		made.set_shader_parameter(&"carving", carving)
		_materials[key] = made
	return _materials[key]


## A round limb along a path, with a thickness for each point. `paint` tints it
## and its alpha is moss, which grows on upper sides.
func limb(path: Array[Vector3], thickness: Array[float], sides: int, paint := Color(1, 1, 1, 0.3), knobbly := 0.12) -> void:
	var rows: Array[PackedVector3Array] = []
	var paints: Array[PackedColorArray] = []
	var heights: Array[float] = [0.0]
	var around := maxi(1, roundi(TAU * thickness[0] / TILE))
	var across := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along)
		var row := PackedVector3Array()
		var colors := PackedColorArray()
		for side: int in sides + 1:
			var angle := TAU * (side % sides) / sides
			var out := across * cos(angle) + up * sin(angle)
			var thick := thickness[i] * (1.0 + knobbly * lumps.get_noise_3dv(path[i] * 1.7 + out * 0.8) * 2.0)
			row.append(path[i] + out * thick)
			var shaded := paint.darkened(clampf(-out.y, 0.0, 1.0) * 0.3)
			shaded.a = clampf(paint.a + out.y * 0.45, 0.0, 1.0)
			colors.append(shaded)
		rows.append(row)
		paints.append(colors)
		if i > 0:
			var middle := maxf((thickness[i] + thickness[i - 1]) / 2.0, 0.008)
			heights.append(heights[i - 1] + path[i].distance_to(path[i - 1]) * around / (TAU * middle))
	grid(rows, paints, heights, around, Callable())


## Joins rows of points into a skin. Each row goes once around and its last point
## is its first again. `keep` may leave out quads, given their middle.
func grid(rows: Array[PackedVector3Array], paints: Array[PackedColorArray], heights: Array[float], around: float, keep := Callable()) -> void:
	var first := _points.size()
	var wide := rows[0].size()
	for i: int in rows.size():
		for side: int in wide:
			var next := rows[i][side + 1 if side < wide - 1 else 1]
			var before := rows[i][side - 1 if side > 0 else wide - 2]
			var tangent := next - before
			var up := rows[mini(i + 1, rows.size() - 1)][side] - rows[maxi(i - 1, 0)][side]
			var normal := up.cross(tangent).normalized()
			tangent = (tangent - normal * tangent.dot(normal)).normalized()
			_points.append(rows[i][side])
			_normals.append(normal)
			_tangents.append_array([tangent.x, tangent.y, tangent.z, 1.0 if normal.cross(tangent).dot(up) > 0.0 else -1.0])
			_colors.append(paints[i][side])
			_places.append(Vector2(around * side / (wide - 1.0), -heights[i]))
	for i: int in rows.size() - 1:
		for side: int in wide - 1:
			if keep.is_valid() and not keep.call((rows[i][side] + rows[i + 1][side + 1]) / 2.0):
				continue
			var a := first + i * wide + side
			_indices.append_array(PackedInt32Array([a, a + wide + 1, a + wide, a, a + 1, a + wide + 1]))


func triangles() -> int:
	return floori(_indices.size() / 3.0)


func mesh(paint: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TANGENT] = _tangents
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _places
	arrays[Mesh.ARRAY_INDEX] = _indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint)
	return made
