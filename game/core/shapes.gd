class_name Shapes
## Meshes beyond boxes: turned, bent and cut-out forms. The floor generator and
## code-built props share them. Sizes are in meters.

const SEGMENTS := 24


## Spins an outline of [radius, height] points around the upright axis, like a
## vase on a wheel. Corners sharper than about 40 degrees stay sharp.
static func lathe(outline: PackedVector2Array, material: Material, segments := SEGMENTS, stretch := Vector2.ONE) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var flat: Array[Vector2] = []
	for i: int in outline.size() - 1:
		var along := outline[i + 1] - outline[i]
		flat.append(Vector2(along.y, -along.x).normalized())
	for i: int in flat.size():
		if outline[i].distance_to(outline[i + 1]) < 0.00001:
			continue
		var low := flat[i]
		var high := flat[i]
		if i > 0 and flat[i].dot(flat[i - 1]) > 0.76:
			low = (flat[i] + flat[i - 1]).normalized()
		if i < flat.size() - 1 and flat[i].dot(flat[i + 1]) > 0.76:
			high = (flat[i] + flat[i + 1]).normalized()
		for turn: int in segments:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var angle := TAU * (turn + step.x) / segments
				var way := Vector3(sin(angle), 0, cos(angle))
				var point := outline[i + step.y]
				var normal := low if step.y == 0 else high
				corners.append(Vector3(way.x * point.x * stretch.x, point.y, way.z * point.x * stretch.y))
				normals.append((Vector3(way.x * normal.x / stretch.x, normal.y, way.z * normal.x / stretch.y)).normalized())
			_quad(tool, corners, normals)
	return tool.commit()


## An ellipsoid that fits inside [param size].
static func sphere(size: Vector3, material: Material, segments := SEGMENTS) -> ArrayMesh:
	var outline := PackedVector2Array()
	var steps := maxi(segments / 2, 4)
	for i: int in steps + 1:
		var angle := PI * i / steps - PI / 2.0
		outline.append(Vector2(maxf(cos(angle), 0.0) * 0.5, sin(angle) * size.y / 2.0))
	return lathe(outline, material, segments, Vector2(size.x, size.z))


## A round bar along a path.
static func tube(path: PackedVector3Array, radius: float, material: Material, sides := 10) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var rings: Array[PackedVector3Array] = []
	var across := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along).normalized()
		var ring := PackedVector3Array()
		for side: int in sides:
			ring.append(across * cos(TAU * side / sides) + up * sin(TAU * side / sides))
		rings.append(ring)
	for i: int in path.size() - 1:
		for side: int in sides:
			var next := (side + 1) % sides
			var normals: Array[Vector3] = [rings[i][side], rings[i][next], rings[i + 1][next], rings[i + 1][side]]
			var corners: Array[Vector3] = [
				path[i] + normals[0] * radius, path[i] + normals[1] * radius,
				path[i + 1] + normals[2] * radius, path[i + 1] + normals[3] * radius,
			]
			_quad(tool, corners, normals)
	for end: int in [0, path.size() - 1]:
		var out := (path[end] - path[1 if end == 0 else end - 1]).normalized()
		for side: int in sides:
			_triangle(tool, [path[end], path[end] + rings[end][side] * radius,
					path[end] + rings[end][(side + 1) % sides] * radius], [out, out, out])
	return tool.commit()


## A flat outline in x and y, given depth along z and centred on z = 0.
static func prism(outline: PackedVector2Array, depth: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var points := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var triangles := Geometry2D.triangulate_polygon(points)
	for side: float in [-1.0, 1.0]:
		var way := Vector3(0, 0, side)
		for i: int in range(0, triangles.size(), 3):
			var corners: Array[Vector3] = []
			for j: int in 3:
				var point := points[triangles[i + j]]
				corners.append(Vector3(point.x, point.y, side * depth / 2.0))
			_triangle(tool, corners, [way, way, way])
	for i: int in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var along := (b - a).normalized()
		var normal := Vector3(along.y, -along.x, 0)
		if Geometry2D.is_polygon_clockwise(points):
			normal = -normal
		_quad(tool, [Vector3(a.x, a.y, -depth / 2.0), Vector3(b.x, b.y, -depth / 2.0),
				Vector3(b.x, b.y, depth / 2.0), Vector3(a.x, a.y, depth / 2.0)], [normal, normal, normal, normal])
	return tool.commit()


static func _quad(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3]) -> void:
	_triangle(tool, [corners[0], corners[1], corners[2]], [normals[0], normals[1], normals[2]])
	_triangle(tool, [corners[0], corners[2], corners[3]], [normals[0], normals[2], normals[3]])


static func _triangle(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3]) -> void:
	var face := (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if face.length_squared() < 1e-14:
		return
	# Godot's front faces wind clockwise.
	var order: Array[int] = [0, 1, 2] if face.dot(normals[0] + normals[1] + normals[2]) < 0.0 else [0, 2, 1]
	for i: int in order:
		tool.set_normal(normals[i])
		tool.add_vertex(corners[i])
