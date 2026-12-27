class_name Shapes
## Meshes beyond boxes: turned, bent and cut-out forms. The floor generator and
## code-built props share them. Sizes are in meters.

const SEGMENTS := 24

## Surfaces made since the last `forget()`, by what they were made from. Props
## share many shapes, and working one out takes far longer than copying it.
static var _made: Dictionary[Array, Array] = {}
## The surfaces of meshes made or read lately, by the mesh's instance id.
static var _known: Dictionary[int, Array] = {}
## How often the graphics card had to be asked, for measuring.
static var asked := 0
static var _lock := Mutex.new() # Floors are read on another thread.


## A surface kept under a key, or an empty array.
static func kept(key: Array) -> Array:
	_lock.lock()
	var found: Array = _made.get(key, [])
	_lock.unlock()
	return found


static func keep(key: Array, surface: Array) -> void:
	_lock.lock()
	_made[key] = surface
	_lock.unlock()


## Lets go of the kept surfaces, once a floor is complete.
static func forget() -> void:
	_lock.lock()
	_made.clear()
	_known.clear()
	_lock.unlock()


## The same as `mesh.surface_get_arrays(index)`, which asks the graphics card and
## so waits for it. This only does that for meshes it has not seen.
static func arrays_of(mesh: Mesh, index := 0) -> Array:
	return _arrays_of(mesh, index).duplicate(true)


## The same, but shared: only for reading.
static func _arrays_of(mesh: Mesh, index: int) -> Array:
	var loose_mesh := mesh as LooseMesh
	if loose_mesh != null:
		return loose_mesh._surfaces[index]
	var primitive := mesh as PrimitiveMesh
	if primitive != null:
		return _primitive_arrays(primitive)
	if index > 0:
		return mesh.surface_get_arrays(index)
	_lock.lock()
	var surface: Array = _known.get(mesh.get_instance_id(), [])
	_lock.unlock()
	if surface.is_empty():
		asked += 1
		surface = mesh.surface_get_arrays(0)
		know(mesh, surface)
	return surface


## A mesh's surfaces for `SurfaceTool.append_from`, without asking the card.
static func loose(mesh: Mesh) -> LooseMesh:
	var made := LooseMesh.new()
	for i: int in mesh.get_surface_count():
		made._surfaces.append(_arrays_of(mesh, i))
	return made


## Remembers what the first surface of a new mesh was made from.
static func know(mesh: Mesh, surface: Array) -> void:
	_lock.lock()
	if _known.size() > 4000:
		_known.clear()
	_known[mesh.get_instance_id()] = surface
	_lock.unlock()


static func _primitive_arrays(mesh: PrimitiveMesh) -> Array:
	# Boxes and pipes differ only in size, so one of each is enough.
	var box := mesh as BoxMesh
	if box != null and box.subdivide_width + box.subdivide_height + box.subdivide_depth == 0 and not box.flip_faces:
		return _sized(BoxMesh.new(), box.size, [&"box"])
	var pipe := mesh as CylinderMesh
	if pipe != null and pipe.top_radius == pipe.bottom_radius and not pipe.flip_faces:
		var one := pipe.duplicate() as CylinderMesh
		one.top_radius = 1.0
		one.bottom_radius = 1.0
		one.height = 1.0
		one.add_uv2 = false
		return _sized(one, Vector3(pipe.top_radius, pipe.height, pipe.top_radius),
				[&"pipe", pipe.radial_segments, pipe.rings, pipe.cap_top, pipe.cap_bottom])
	var key: Array = [StringName(mesh.get_class())]
	for property: Dictionary in mesh.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE and property.name not in ["material", "script"]:
			key.append(mesh.get(property.name))
	var surface := kept(key)
	if surface.is_empty():
		surface = mesh.surface_get_arrays(0)
		keep(key, surface)
	return surface


## The arrays of a mesh that is 1 meter each way, stretched to a size.
static func _sized(one: PrimitiveMesh, size: Vector3, key: Array) -> Array:
	var surface := kept(key)
	if surface.is_empty():
		surface = one.surface_get_arrays(0)
		keep(key, surface)
	var result := surface.duplicate()
	result[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale(size), Vector3.ZERO) * (surface[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	return result


static func _mesh(surface: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not (surface[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
		mesh.surface_set_material(0, material)
		know(mesh, surface)
	return mesh


static func _surface(points: PackedVector3Array, normals: PackedVector3Array) -> Array:
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	return surface


## Spins an outline of [radius, height] points around the upright axis, like a
## vase on a wheel. Corners sharper than about 40 degrees stay sharp.
static func lathe(outline: PackedVector2Array, material: Material, segments := SEGMENTS, stretch := Vector2.ONE) -> ArrayMesh:
	var key := [&"lathe", outline, segments, stretch]
	var surface := kept(key)
	if surface.is_empty():
		surface = _lathe(outline, segments, stretch)
		keep(key, surface)
	return _mesh(surface, material)


static func _lathe(outline: PackedVector2Array, segments: int, stretch: Vector2) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var flat: Array[Vector2] = []
	for i: int in outline.size() - 1:
		var along := outline[i + 1] - outline[i]
		flat.append(Vector2(along.y, -along.x).normalized())
	var ways := PackedVector3Array()
	for turn: int in segments + 1:
		var angle := TAU * turn / segments
		ways.append(Vector3(sin(angle), 0, cos(angle)))
	for i: int in flat.size():
		var from := outline[i]
		var to := outline[i + 1]
		if from.distance_to(to) < 0.00001:
			continue
		var low := flat[i]
		var high := flat[i]
		if i > 0 and flat[i].dot(flat[i - 1]) > 0.76:
			low = (flat[i] + flat[i - 1]).normalized()
		if i < flat.size() - 1 and flat[i].dot(flat[i + 1]) > 0.76:
			high = (flat[i] + flat[i + 1]).normalized()
		var a := Vector3.ZERO # The low and high corners where the last step ended.
		var b := Vector3.ZERO
		var a_normal := Vector3.ZERO
		var b_normal := Vector3.ZERO
		for turn: int in segments + 1:
			var way := ways[turn]
			var c := Vector3(way.x * from.x * stretch.x, from.y, way.z * from.x * stretch.y)
			var d := Vector3(way.x * to.x * stretch.x, to.y, way.z * to.x * stretch.y)
			var c_normal := (Vector3(way.x * low.x / stretch.x, low.y, way.z * low.x / stretch.y)).normalized()
			var d_normal := (Vector3(way.x * high.x / stretch.x, high.y, way.z * high.x / stretch.y)).normalized()
			if turn > 0:
				# As in _triangle, written out because this runs so often.
				var face := (c - a).cross(d - a)
				if face.length_squared() >= 1e-14:
					points.append(a)
					normals.append(a_normal)
					if face.dot(a_normal + c_normal + d_normal) >= 0.0:
						points.append(d)
						points.append(c)
						normals.append(d_normal)
						normals.append(c_normal)
					else:
						points.append(c)
						points.append(d)
						normals.append(c_normal)
						normals.append(d_normal)
				face = (d - a).cross(b - a)
				if face.length_squared() >= 1e-14:
					points.append(a)
					normals.append(a_normal)
					if face.dot(a_normal + d_normal + b_normal) >= 0.0:
						points.append(b)
						points.append(d)
						normals.append(b_normal)
						normals.append(d_normal)
					else:
						points.append(d)
						points.append(b)
						normals.append(d_normal)
						normals.append(b_normal)
			a = c
			b = d
			a_normal = c_normal
			b_normal = d_normal
	return _surface(points, normals)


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
	var key := [&"tube", path, radius, sides]
	var surface := kept(key)
	if surface.is_empty():
		surface = _tube(path, radius, sides)
		keep(key, surface)
	return _mesh(surface, material)


## A path that bends through the same points instead of turning at each.
static func bent(points: PackedVector3Array, steps := 5) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in points.size() - 1:
		for step: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(step) / steps))
	path.append(points[-1])
	return path


static func _tube(path: PackedVector3Array, radius: float, sides: int) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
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
		var here := rings[i]
		var there := rings[i + 1]
		for side: int in sides:
			var next := (side + 1) % sides
			var a := path[i] + here[side] * radius
			var c := path[i + 1] + there[next] * radius
			_add(points, normals, a, path[i] + here[next] * radius, c, here[side], here[next], there[next])
			_add(points, normals, a, c, path[i + 1] + there[side] * radius, here[side], there[next], there[side])
	for end: int in [0, path.size() - 1]:
		var out := (path[end] - path[1 if end == 0 else end - 1]).normalized()
		for side: int in sides:
			_add(points, normals, path[end], path[end] + rings[end][side] * radius,
					path[end] + rings[end][(side + 1) % sides] * radius, out, out, out)
	return _surface(points, normals)


## A flat outline in x and y, given depth along z and centred on z = 0.
static func prism(outline: PackedVector2Array, depth: float, material: Material) -> ArrayMesh:
	var key := [&"prism", outline, depth]
	var surface := kept(key)
	if surface.is_empty():
		surface = _prism(outline, depth)
		keep(key, surface)
	return _mesh(surface, material)


static func _prism(outline: PackedVector2Array, depth: float) -> Array:
	var made := PackedVector3Array()
	var normals := PackedVector3Array()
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
			_add(made, normals, corners[0], corners[1], corners[2], way, way, way)
	var is_clockwise := Geometry2D.is_polygon_clockwise(points)
	for i: int in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var along := (b - a).normalized()
		var normal := Vector3(along.y, -along.x, 0)
		if is_clockwise:
			normal = -normal
		var low := Vector3(a.x, a.y, -depth / 2.0)
		var far := Vector3(b.x, b.y, depth / 2.0)
		_add(made, normals, low, Vector3(b.x, b.y, -depth / 2.0), far, normal, normal, normal)
		_add(made, normals, low, far, Vector3(a.x, a.y, depth / 2.0), normal, normal, normal)
	return _surface(made, normals)


## One triangle, turned the right way round. None if it has no area.
static func _add(points: PackedVector3Array, normals: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3,
		a_normal: Vector3, b_normal: Vector3, c_normal: Vector3) -> void:
	var face := (b - a).cross(c - a)
	if face.length_squared() < 1e-14:
		return
	points.append(a)
	normals.append(a_normal)
	# Godot's front faces wind clockwise.
	if face.dot(a_normal + b_normal + c_normal) >= 0.0:
		points.append(c)
		points.append(b)
		normals.append(c_normal)
		normals.append(b_normal)
	else:
		points.append(b)
		points.append(c)
		normals.append(b_normal)
		normals.append(c_normal)


static func _quad(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3]) -> void:
	_triangle(tool, [corners[0], corners[1], corners[2]], [normals[0], normals[1], normals[2]])
	_triangle(tool, [corners[0], corners[2], corners[3]], [normals[0], normals[2], normals[3]])


static func _triangle(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3]) -> void:
	var face := (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if face.length_squared() < 1e-14:
		return
	# Godot's front faces wind clockwise.
	var flip := face.dot(normals[0] + normals[1] + normals[2]) >= 0.0
	for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
		tool.set_normal(normals[i])
		tool.add_vertex(corners[i])
