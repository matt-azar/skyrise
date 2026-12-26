class_name MoonSurfaceShape
extends RefCounted
## Collects many small parts into one mesh with one material. Each part's paint, written as
## for Blocks ("#dfe2dc r0.45 m0.7 g1"), goes into its corners: color, roughness, metal and glow.
## Rotations are in degrees. Positions are the middles of parts.

const Pieces := preload("res://game/props/mall/pieces.gd")

## Where the next parts go, for putting together a thing beside the middle.
var frame := Transform3D.IDENTITY

var _tool := SurfaceTool.new()
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _any := false


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func add(mesh: Mesh, at: Transform3D, paint: String) -> void:
	var arrays := Shapes.arrays_of(mesh)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		arrays[extra] = null
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if arrays[Mesh.ARRAY_INDEX] == null: # They would be lost beside shapes that have one.
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
	var look := _paint(paint)
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(look[0])
	var uvs := PackedVector2Array()
	uvs.resize(count)
	uvs.fill(look[1])
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	_tool.append_from(LooseMesh.of(arrays), 0, frame * at)
	_any = true


## One part of a model from art/models, with the paint it came with.
func model(id: String, node: String, at: Transform3D) -> void:
	var mesh := Pieces.of(id, node)
	for i: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var look := mesh.surface_get_material(i) as StandardMaterial3D
		var colors := arrays[Mesh.ARRAY_COLOR] as PackedColorArray
		var uvs := PackedVector2Array()
		uvs.resize(colors.size())
		uvs.fill(Vector2(look.roughness, look.metallic))
		for k: int in colors.size():
			colors[k] = colors[k].linear_to_srgb()
		var made := []
		made.resize(Mesh.ARRAY_MAX)
		for kept: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			made[kept] = arrays[kept]
		made[Mesh.ARRAY_COLOR] = colors
		made[Mesh.ARRAY_TEX_UV] = uvs
		_tool.append_from(LooseMesh.of(made), 0, frame * at)
	_any = true


func box(size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO) -> void:
	add(Blocks.box_mesh(size, "#ffffff"), _at(at, turn), paint)


func rounded(size: Vector3, radius: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> void:
	add(Blocks.rounded_mesh(size, radius, "#ffffff"), _at(at, turn), paint)


func cylinder(radius: float, height: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> void:
	lathe([Vector2(0, -height / 2), Vector2(radius, -height / 2), Vector2(radius, height / 2), Vector2(0, height / 2)], at, paint, turn, 12 if radius < 0.08 else 20)


func ball(size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO, segments := 16) -> void:
	add(Shapes.sphere(size, null, segments), _at(at, turn), paint)


## The outline runs upward on the outside.
func lathe(outline: Array[Vector2], at: Vector3, paint: String, turn := Vector3.ZERO, segments := 20) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), null, segments), _at(at, turn), paint)


func tube(path: Array[Vector3], radius: float, paint: String, sides := 6) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, null, sides), Transform3D.IDENTITY, paint)


func prism(outline: Array[Vector2], depth: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> void:
	add(Shapes.prism(PackedVector2Array(outline), depth, null), _at(at, turn), paint)


## A sheet with four corners, seen from the side its normals point to. The corners may come in either order.
func sheet(corners: Array[Vector3], normals: Array[Vector3], paint: String) -> void:
	var look := _paint(paint)
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	var face := (corners[2] - corners[0]).cross(corners[1] - corners[0]) + (corners[3] - corners[0]).cross(corners[2] - corners[0])
	if face.dot(normals[0] + normals[2]) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		_points.append(frame * corners[i])
		_normals.append((frame.basis * normals[i]).normalized())
		_colors.append(look[0])
		_uvs.append(look[1])


func flat(corners: Array[Vector3], normal: Vector3, paint: String) -> void:
	sheet(corners, [normal, normal, normal, normal], paint)


func finish(material: Material) -> ArrayMesh:
	if not _points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_TEX_UV] = _uvs
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(_points.size()))
		_tool.append_from(LooseMesh.of(arrays), 0, Transform3D.IDENTITY)
	elif not _any:
		return ArrayMesh.new()
	_tool.set_material(material)
	return _tool.commit()


static func _at(at: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0), at)


## [color, (roughness, metal, or 1 + glow)]
static func _paint(paint: String) -> Array:
	var words := paint.split(" ")
	var other := Vector2(0.6, 0.0)
	for word: String in words.slice(1):
		var amount := word.substr(1).to_float()
		match word[0]:
			"r":
				other.x = amount
			"m":
				other.y = amount
			"g":
				other.y = 1.0 + amount
	return [Color(words[0]), other]
