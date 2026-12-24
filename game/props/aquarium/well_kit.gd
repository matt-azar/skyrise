class_name WellKit
## Builds one mesh out of many painted shapes for the Well. The color is kept in
## the corners, and its alpha says how much of it is metal.

const BRASS := Color(0.76, 0.6, 0.34)
const OLD_BRASS := Color(0.42, 0.33, 0.19)
const ENAMEL := Color(0.8, 0.82, 0.76)
const IRON := Color(0.09, 0.1, 0.105)
const RUBBER := Color(0.025, 0.025, 0.028)
const PAINT := Color(0.74, 0.75, 0.66)

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


func add(mesh: Mesh, place: Transform3D, color: Color, metal := 0.0) -> WellKit:
	var paint := Color(color.srgb_to_linear(), metal)
	var turn := place.basis.inverse().transposed()
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		var first := _points.size()
		for i: int in points.size():
			_points.append(place * points[i])
			_normals.append((turn * normals[i]).normalized())
			_colors.append(paint)
			_uvs.append(uvs[i] if i < uvs.size() else Vector2.ZERO)
		if arrays[Mesh.ARRAY_INDEX] == null:
			for i: int in points.size():
				_indices.append(first + i)
		else:
			for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				_indices.append(first + i)
	return self


## Adds corners made elsewhere, for shapes no mesh class can make.
func add_corner(point: Vector3, normal: Vector3, color: Color, uv := Vector2.ZERO) -> int:
	_points.append(point)
	_normals.append(normal)
	_colors.append(color)
	_uvs.append(uv)
	return _points.size() - 1


func add_triangle(a: int, b: int, c: int) -> void:
	_indices.append(a)
	_indices.append(b)
	_indices.append(c)


func box(size: Vector3, at: Vector3, color: Color, metal := 0.0, turn := Basis.IDENTITY) -> WellKit:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh, Transform3D(turn, at), color, metal)


func rounded(size: Vector3, radius: float, at: Vector3, color: Color, metal := 0.0, turn := Basis.IDENTITY) -> WellKit:
	return add(_bevelled(size, minf(radius, size[size.min_axis_index()] * 0.49)), Transform3D(turn, at), color, metal)


func rod(from: Vector3, to: Vector3, radius: float, color: Color, metal := 0.0, sides := 8) -> WellKit:
	return add(Shapes.tube(PackedVector3Array([from, to]), radius, null, sides), Transform3D.IDENTITY, color, metal)


func tube(path: Array[Vector3], radius: float, color: Color, metal := 0.0, sides := 8) -> WellKit:
	return add(Shapes.tube(PackedVector3Array(path), radius, null, sides), Transform3D.IDENTITY, color, metal)


## A turned shape. Its axis points along +Y of `place`.
func lathe(outline: Array[Vector2], place: Transform3D, color: Color, metal := 0.0, sides := 32) -> WellKit:
	return add(Shapes.lathe(PackedVector2Array(outline), null, sides), place, color, metal)


func ball(radius: float, at: Vector3, color: Color, metal := 0.0, sides := 10) -> WellKit:
	return add(Shapes.sphere(Vector3.ONE * radius * 2.0, null, sides), Transform3D(Basis.IDENTITY, at), color, metal)


## Flat letters facing +Z of `place`, with their middle there.
func words(text: String, height: float, place: Transform3D, color: Color, font := "sign", metal := 0.0) -> WellKit:
	var mesh := TextMesh.new()
	mesh.font = Lettering.font(font)
	mesh.text = text
	mesh.font_size = 32
	mesh.curve_step = 5.0
	mesh.depth = 0.0
	mesh.pixel_size = height / 24.0
	mesh.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return add(mesh, place, color, metal)


## Rivets in a ring around the +Y axis of `place`.
func rivets(count: int, across: float, size: float, place: Transform3D, color: Color, metal := 1.0) -> WellKit:
	var head := Shapes.lathe(PackedVector2Array([Vector2(size, 0), Vector2(size * 0.75, size * 0.5), Vector2(0, size * 0.75)]), null, 5)
	for i: int in count:
		var angle := TAU * (i + 0.5) / count
		add(head, place * Transform3D(Basis.IDENTITY, Vector3(sin(angle), 0, cos(angle)) * across), color, metal)
	return self


## A place whose +Y points along `way`.
static func facing(way: Vector3, at: Vector3) -> Transform3D:
	var up := way.normalized()
	var across := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.FORWARD).normalized()
	return Transform3D(Basis(across, up, across.cross(up)), at)


func corners() -> int:
	return _indices.size()


func mesh(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, material)
	return made


## A box with its edges cut off, which reads as rounded at 44 triangles.
static func _bevelled(size: Vector3, cut: float) -> ArrayMesh:
	var half := size / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each corner has one point on each of its three faces.
	var point := func(corner: Vector3, axis: int) -> Vector3:
		var at := corner * (half - Vector3.ONE * cut)
		at[axis] = corner[axis] * half[axis]
		return at
	var face := func(points: Array[Vector3], out: Vector3) -> void:
		for i: int in range(1, points.size() - 1):
			var three: Array[Vector3] = [points[0], points[i], points[i + 1]]
			if (three[1] - three[0]).cross(three[2] - three[0]).dot(out) > 0.0:
				three = [points[0], points[i + 1], points[i]]
			for at: Vector3 in three:
				tool.set_normal(out.normalized())
				tool.add_vertex(at)
	for axis: int in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var ring: Array[Vector3] = []
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := Vector3.ZERO
				corner[axis] = side
				corner[u] = pair.x
				corner[v] = pair.y
				ring.append(point.call(corner, axis))
			var out := Vector3.ZERO
			out[axis] = side
			face.call(ring, out)
			for other: float in [-1.0, 1.0]: # The edge along v.
				var a := Vector3.ZERO
				a[axis] = side
				a[u] = other
				a[v] = -1.0
				var b := a
				b[v] = 1.0
				var strip: Array[Vector3] = [point.call(a, axis), point.call(b, axis), point.call(b, u), point.call(a, u)]
				var lean := Vector3.ZERO
				lean[axis] = side
				lean[u] = other
				face.call(strip, lean)
	for i: int in 8:
		var corner := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var tip: Array[Vector3] = [point.call(corner, 0), point.call(corner, 1), point.call(corner, 2)]
		face.call(tip, corner)
	return tool.commit()
