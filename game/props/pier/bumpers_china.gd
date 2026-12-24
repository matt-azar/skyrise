class_name PierBumpersChina
extends RefCounted
## Builds cups, saucers and pots, from the size of a bathtub to the size of a real
## cup, for bumpers_china.gdshader.

## The rows of china.jpg.
enum Pattern { ROSES, WILLOW, DOTS, HARLEQUIN, SWAGS, SPRIGS, POT, PLAIN }

const GLAZE := Color("d9cdb0")
const GILT := Color("91733c")
const PRINT := Color(0, 0, 0, 0) # Stands for the pattern.
const DOOR := 0.36 # Half the angle of the doorway in a cup that people ride.
const SILL := 0.3 # The doorway's foot.
const SHELL: Array[Vector2] = [
	Vector2(0.4, 0.09), Vector2(0.52, 0.14), Vector2(0.61, 0.22), Vector2(0.66, 0.3), Vector2(0.7, 0.4), Vector2(0.725, 0.52),
	Vector2(0.735, 0.64), Vector2(0.75, 0.75), Vector2(0.785, 0.84), Vector2(0.8, 0.86),
]

static var _paint: ShaderMaterial
static var _kept: Dictionary[String, ArrayMesh] = {}

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _once := PackedVector2Array()


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://game/props/pier/bumpers_china.gdshader")
		_paint.set_shader_parameter(&"china", load("res://art/textures/pier_bumpers/china.jpg"))
		_paint.set_shader_parameter(&"cracks", load("res://art/textures/pier_bumpers/cracks.png"))
	return _paint


## Shows a piece with its pattern and its own cracks.
static func show(mesh: Mesh, pattern: Pattern, mend: float, parent: Node3D, broken := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.set_instance_shader_parameter(&"pattern", float(pattern))
	node.set_instance_shader_parameter(&"mend", mend)
	node.set_instance_shader_parameter(&"broken", broken)
	parent.add_child(node)
	return node


# Pieces. They stand on their origin.

## A cup to sit in, with a doorway toward -Z and its handle at the back.
static func big_cup() -> ArrayMesh:
	if not _kept.has("big_cup"):
		var c := PierBumpersChina.new()
		c.turned([Vector2(0.4, 0.0), Vector2(0.42, 0.02), Vector2(0.41, 0.05), Vector2(0.385, 0.075), Vector2(0.4, 0.09)], GILT, 48)
		c.turned(SHELL.slice(0, 4), PRINT, 64, 4.0, Vector2(1.0, 0.72), 0.0)
		c.turned(SHELL.slice(3), PRINT, 64, 4.0, Vector2(0.72, 0.0), DOOR)
		var inner: Array[Vector2] = [Vector2(0.8, 0.86), Vector2(0.785, 0.872), Vector2(0.765, 0.862), Vector2(0.735, 0.82), Vector2(0.71, 0.75), Vector2(0.695, 0.64), Vector2(0.685, 0.52), Vector2(0.665, 0.4), Vector2(0.625, SILL)]
		c.turned(inner.slice(0, 4), GILT, 64, 1.0, Vector2(0, 0.06), DOOR)
		c.turned(inner.slice(3), GLAZE, 64, 1.0, Vector2(0.06, 0.6), DOOR)
		for side: float in [-1.0, 1.0]: # The doorway's gilt edges
			var turn := -PI / 2.0 + side * DOOR
			var path: Array[Vector3] = []
			for i: int in 7:
				var out := SHELL[3 + i]
				path.append(Vector3(cos(turn) * (out.x - 0.028), out.y, sin(turn) * (out.x - 0.028)))
			c.limb(path, [0.026, 0.026, 0.026, 0.026, 0.026, 0.027, 0.024], GILT, 8)
		var sill: Array[Vector3] = []
		for i: int in 9:
			var turn := -PI / 2.0 + lerpf(-DOOR, DOOR, i / 8.0)
			sill.append(Vector3(cos(turn) * 0.638, SILL, sin(turn) * 0.638))
		c.limb(sill, [0.026, 0.026, 0.026, 0.026, 0.026, 0.026, 0.026, 0.026, 0.026], GILT, 8)
		c._handle(Vector3(0, 0, 0), 1.0)
		_kept["big_cup"] = c.commit()
	return _kept["big_cup"]


## The same cup without a doorway, the size of a real one when `size` is 0.06.
static func cup(size: float) -> ArrayMesh:
	var key := "cup %s" % size
	if not _kept.has(key):
		var c := PierBumpersChina.new()
		var out: Array[Vector2] = [Vector2(0.36, 0.0), Vector2(0.38, 0.05), Vector2(0.35, 0.09)]
		out.append_array(SHELL)
		var inside: Array[Vector2] = [Vector2(0.8, 0.86), Vector2(0.77, 0.86), Vector2(0.71, 0.72), Vector2(0.69, 0.5), Vector2(0.58, 0.24), Vector2(0.3, 0.13), Vector2(0.0, 0.12)]
		c.turned(_scaled(out, size), PRINT, 28, 2.0, Vector2(1, 0))
		c.turned(_scaled(inside, size), GLAZE, 28, 1.0, Vector2(0, 0.4))
		c._handle(Vector3.ZERO, size, 8)
		_kept[key] = c.commit()
	return _kept[key]


static func saucer(size: float, sides := 72) -> ArrayMesh:
	var key := "saucer %s" % size
	if not _kept.has(key):
		var c := PierBumpersChina.new()
		var top: Array[Vector2] = [Vector2(1.03, 0.135), Vector2(0.98, 0.128), Vector2(0.86, 0.09), Vector2(0.7, 0.055), Vector2(0.52, 0.04)]
		c.turned(_scaled([Vector2(0.5, 0.0), Vector2(0.56, 0.0), Vector2(0.6, 0.02), Vector2(0.9, 0.07), Vector2(1.02, 0.115), Vector2(1.035, 0.128), Vector2(1.03, 0.135)], size), GLAZE, sides, 1.0, Vector2(0.9, 0.8))
		c.turned(_scaled(top, size), PRINT, sides, 6.0 if size > 0.5 else 2.0, Vector2(0.0, 0.8))
		c.turned(_scaled([Vector2(0.52, 0.04), Vector2(0.44, 0.045), Vector2(0.43, 0.03), Vector2(0, 0.03)], size), GLAZE, sides, 1.0, Vector2(0.8, 0.9))
		_kept[key] = c.commit()
	return _kept[key]


## A round pot on a foot with its spout toward +X. 1 is the giant's.
static func pot(size: float) -> ArrayMesh:
	var key := "pot %s" % size
	if not _kept.has(key):
		var c := PierBumpersChina.new()
		var sides := 64 if size > 0.5 else 28
		c.turned(_scaled([Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.52, 0.04), Vector2(0.47, 0.09), Vector2(0.46, 0.13)], size), GILT, sides)
		var belly: Array[Vector2] = []
		for i: int in 17:
			var turn := lerpf(-1.12, 1.16, i / 16.0)
			belly.append(Vector2(0.98 * pow(cos(turn), 0.85), 0.73 + 0.665 * sin(turn)))
		c.turned(_scaled(belly, size), PRINT, sides, 6.0 if size > 0.5 else 4.0, Vector2(1, 0))
		c.turned(_scaled([belly[-1], Vector2(belly[-1].x + 0.02, 1.36), Vector2(belly[-1].x + 0.015, 1.39), Vector2(belly[-1].x - 0.04, 1.39), Vector2(belly[-1].x - 0.05, 1.3)], size), GILT, sides)
		var spout: Array[Vector3] = [Vector3(0.78, 0.55, 0), Vector3(1.0, 0.58, 0), Vector3(1.19, 0.7, 0), Vector3(1.29, 0.9, 0), Vector3(1.35, 1.12, 0), Vector3(1.45, 1.29, 0), Vector3(1.56, 1.36, 0)]
		c.limb(_grown(spout, size), _thick([0.25, 0.215, 0.165, 0.125, 0.1, 0.09, 0.1], size), GLAZE, 18 if size > 0.5 else 10, true)
		c.limb(_grown([Vector3(1.53, 1.345, 0), Vector3(1.565, 1.362, 0), Vector3(1.585, 1.37, 0)], size), _thick([0.1, 0.112, 0.104], size), GILT, 18, true)
		var handle: Array[Vector3] = [Vector3(-0.72, 1.16, 0), Vector3(-0.98, 1.27, 0), Vector3(-1.23, 1.2, 0), Vector3(-1.36, 0.98, 0), Vector3(-1.32, 0.72, 0), Vector3(-1.16, 0.51, 0), Vector3(-0.86, 0.42, 0)]
		c.limb(_grown(handle, size), _thick([0.1, 0.075, 0.07, 0.068, 0.064, 0.06, 0.08], size), GILT if size > 0.5 else GLAZE, 14 if size > 0.5 else 8)
		_kept[key] = c.commit()
	return _kept[key]


static func lid(size: float) -> ArrayMesh:
	var key := "lid %s" % size
	if not _kept.has(key):
		var c := PierBumpersChina.new()
		var sides := 48 if size > 0.5 else 24
		c.turned(_scaled([Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.44, 0.03)], size), GILT, sides)
		c.turned(_scaled([Vector2(0.44, 0.03), Vector2(0.4, 0.09), Vector2(0.28, 0.16), Vector2(0.12, 0.2), Vector2(0.07, 0.205)], size), PRINT, sides, 3.0, Vector2(0.98, 0.72))
		c.turned(_scaled([Vector2(0.07, 0.205), Vector2(0.055, 0.24), Vector2(0.1, 0.3), Vector2(0.12, 0.36), Vector2(0.1, 0.42), Vector2(0.05, 0.45), Vector2(0, 0.455)], size), GILT, 24)
		_kept[key] = c.commit()
	return _kept[key]


static func plate(size: float) -> ArrayMesh:
	var key := "plate %s" % size
	if not _kept.has(key):
		var c := PierBumpersChina.new()
		c.turned(_scaled([Vector2(0.55, 0.0), Vector2(0.96, 0.12), Vector2(1.0, 0.15)], size), GLAZE, 28)
		c.turned(_scaled([Vector2(1.0, 0.15), Vector2(0.96, 0.15), Vector2(0.66, 0.05)], size), PRINT, 28, 3.0, Vector2(0, 0.75))
		c.turned(_scaled([Vector2(0.66, 0.05), Vector2(0.6, 0.035), Vector2(0, 0.035)], size), GLAZE, 28)
		_kept[key] = c.commit()
	return _kept[key]


static func _scaled(outline: Array[Vector2], size: float) -> Array[Vector2]:
	var made: Array[Vector2] = []
	for point: Vector2 in outline:
		made.append(point * size)
	return made


static func _grown(path: Array[Vector3], size: float) -> Array[Vector3]:
	var made: Array[Vector3] = []
	for point: Vector3 in path:
		made.append(point * size)
	return made


static func _thick(radii: Array[float], size: float) -> Array[float]:
	var made: Array[float] = []
	for radius: float in radii:
		made.append(radius * size)
	return made


# Shapes

## Spins an outline of [radius, height] points. `rows` is where its two ends lie in the
## pattern, `repeat` how often that goes round, and `gap` half the angle left open toward -Z.
func turned(outline: Array[Vector2], tint: Color, sides: int, repeat := 1.0, rows := Vector2(0, 1), gap := 0.0) -> void:
	var long: Array[float] = [0.0]
	for i: int in outline.size() - 1:
		long.append(long[i] + outline[i].distance_to(outline[i + 1]))
	for i: int in outline.size() - 1:
		var flat := (outline[i + 1] - outline[i]).normalized()
		var before := (outline[i] - outline[maxi(i - 1, 0)]).normalized()
		var after := (outline[mini(i + 2, outline.size() - 1)] - outline[mini(i + 1, outline.size() - 1)]).normalized()
		var low := (flat + before).normalized() if before.dot(flat) > 0.6 else flat
		var high := (flat + after).normalized() if after.dot(flat) > 0.6 else flat
		for j: int in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i]:
				var share := float(j + corner.y) / sides
				var turn := -PI / 2.0 + gap + share * (TAU - 2.0 * gap)
				var part := (gap + share * (TAU - 2.0 * gap)) / TAU
				var point := outline[i + corner.x]
				var along := low if corner.x == 0 else high
				_points.append(Vector3(cos(turn) * point.x, point.y, sin(turn) * point.x))
				_normals.append(Vector3(cos(turn) * along.y, -along.x, sin(turn) * along.y).normalized())
				_put(tint, Vector2(part * repeat, lerpf(rows.x, rows.y, long[i + corner.x] / long[-1])), part)


## A bar whose thickness changes. An open one shows its inside at the end.
func limb(path: Array[Vector3], radii: Array[float], tint: Color, sides := 10, is_open := false) -> void:
	var rows := PierBumpersMesh.limb_rows(path, radii, sides)
	var normals := PierBumpersMesh.smooth(rows, false, true)
	for i: int in rows.size() - 1:
		for j: int in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i]:
				_points.append(rows[i + corner.x][j + corner.y])
				_normals.append(normals[i + corner.x][j + corner.y])
				_put(tint, Vector2.ZERO, 0.5)
	for end: int in [0, rows.size() - 1]:
		var out := (path[end] - path[1 if end == 0 else end - 1]).normalized()
		for j: int in sides:
			for one: Vector3 in ([path[end], rows[end][j + 1], rows[end][j]] if end == 0 else [path[end], rows[end][j], rows[end][j + 1]]) as Array[Vector3]:
				_points.append(one)
				_normals.append(out)
				_put(Color("2a201a") if is_open and end > 0 else tint, Vector2.ZERO, 0.5)


func commit() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _once
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint())
	return mesh


func _put(tint: Color, uv: Vector2, around: float) -> void:
	var color := tint.srgb_to_linear()
	color.a = 1.0 if tint.a == 0.0 else 0.0
	_colors.append(color)
	_uv.append(uv if tint != GILT else Vector2(0, 5)) # Which the shader makes metal.
	# Parts without the pattern have no place in the picture of the cracks, except the foot, which has none.
	_once.append(Vector2(around, uv.y if tint.a == 0.0 else 0.93))


## An ear with a thumb rest, at +Z.
func _handle(at: Vector3, size: float, sides := 12) -> void:
	var path: Array[Vector3] = [Vector3(0, 0.7, 0.72), Vector3(0, 0.77, 0.85), Vector3(0, 0.74, 0.99), Vector3(0, 0.6, 1.06), Vector3(0, 0.44, 1.02), Vector3(0, 0.32, 0.88), Vector3(0, 0.29, 0.66)]
	var grown: Array[Vector3] = []
	for point: Vector3 in path:
		grown.append(at + point * size)
	limb(grown, _thick([0.06, 0.045, 0.045, 0.045, 0.04, 0.04, 0.055], size), GILT if size > 0.5 else GLAZE, sides)
	limb([at + Vector3(0, 0.745, 0.84) * size, at + Vector3(0, 0.82, 0.9) * size, at + Vector3(0, 0.84, 0.98) * size], _thick([0.03, 0.03, 0.012], size), GILT if size > 0.5 else GLAZE, 8)
