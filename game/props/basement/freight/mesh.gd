class_name FreightMesh
extends RefCounted
## Builds small painted things as one mesh with one material, so that a whole
## shelf of them can be drawn at once. `at` is the middle of a part's underside,
## and `turn` is in degrees around the part's middle.

const PATH := "res://art/materials/freight_thing.tres"

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var looks := PackedVector2Array() # Metal and roughness. Metal has twice the number of the surface added, see freight_thing.gdshader.
var wraps := PackedVector2Array() # Where on that surface.
var shades := PackedFloat32Array() # Soft shadow in the folds.
var corners := PackedVector3Array() # The numbers of each triangle's three points, kept this way because adding to all of them is quick.

var _look := Vector2(0.0, 0.7)

static var _shapes: Dictionary[String, Array] = {} # Plain triangles of each shape used.
static var _lock := Mutex.new() # Shelves are drawn on several threads.
static var _material: Material


## Reads what the other threads need, as they may not wait for the main one.
static func make_ready() -> void:
	if _material == null:
		_material = load(PATH) as Material
		FreightMesh.new().box(Vector3.ONE, Vector3.ZERO, "#ffffff")


## Metal and roughness of the parts that follow.
func look(metal: float, rough: float) -> FreightMesh:
	_look = Vector2(metal, rough)
	return self


func box(size: Vector3, at: Vector3, color: String, turn := Vector3.ZERO) -> FreightMesh:
	return _add(_shape("box", func() -> Mesh: return BoxMesh.new()), size, at + Vector3.UP * size.y / 2.0, color, turn)


## Upright, or a cone if `top` is given.
func cyl(radius: float, height: float, at: Vector3, color: String, turn := Vector3.ZERO, sides := 10, top := -1.0) -> FreightMesh:
	var narrow := 1.0 if top < 0.0 else top / radius
	var made := _shape("cyl %d %.3f" % [sides, narrow], func() -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = 1.0
		mesh.top_radius = narrow
		mesh.height = 1.0
		mesh.radial_segments = sides
		mesh.rings = 0
		return mesh)
	return _add(made, Vector3(radius, height, radius), at + Vector3.UP * height / 2.0, color, turn)


func ball(size: Vector3, at: Vector3, color: String, turn := Vector3.ZERO, sides := 10) -> FreightMesh:
	var made := _shape("ball %d" % sides, func() -> Mesh:
		var mesh := SphereMesh.new()
		mesh.radial_segments = sides
		mesh.rings = maxi(3, sides / 2)
		return mesh)
	return _add(made, size, at + Vector3.UP * size.y / 2.0, color, turn)


func ring(radius: float, thick: float, at: Vector3, color: String, turn := Vector3.ZERO, sides := 12) -> FreightMesh:
	var made := _shape("ring %.3f %d" % [thick / radius, sides], func() -> Mesh:
		var mesh := TorusMesh.new()
		mesh.outer_radius = 1.0
		mesh.inner_radius = 1.0 - 2.0 * thick / radius
		mesh.rings = sides
		mesh.ring_segments = 5
		return mesh)
	return _add(made, Vector3.ONE * radius, at, color, turn)


## An outline of [radius, height] points, spun.
func lathe(outline: Array, at: Vector3, color: String, turn := Vector3.ZERO, sides := 12) -> FreightMesh:
	var made := _shape("lathe %s %d" % [outline, sides], func() -> Mesh:
		return Shapes.lathe(_flat(outline), null, sides))
	return _add(made, Vector3.ONE, at, color, turn)


## An outline of [x, y] points, cut out `deep` thick and standing up.
func prism(outline: Array, deep: float, at: Vector3, color: String, turn := Vector3.ZERO) -> FreightMesh:
	var made := _shape("prism %s %s" % [outline, deep], func() -> Mesh:
		return Shapes.prism(_flat(outline), deep, null))
	return _add(made, Vector3.ONE, at, color, turn)


func tube(path: Array, radius: float, color: String, sides := 5) -> FreightMesh:
	var made := _shape("tube %s %s %d" % [path, radius, sides], func() -> Mesh:
		return Shapes.tube(PackedVector3Array(path), radius, null, sides))
	return _add(made, Vector3.ONE, Vector3.ZERO, color, Vector3.ZERO)


## Adds another of these, moved.
func append(other: FreightMesh, at := Transform3D.IDENTITY) -> void:
	corners.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * points.size()) * other.corners)
	points.append_array(at * other.points)
	normals.append_array(Transform3D(at.basis.orthonormalized()) * other.normals)
	colors.append_array(other.colors)
	looks.append_array(other.looks)
	wraps.append_array(other.wraps)
	shades.append_array(other.shades)


## Paints the next `count` points.
func fill(count: int, color: Color, shine: Vector2) -> void:
	var paint := PackedColorArray()
	paint.resize(count)
	paint.fill(color)
	colors.append_array(paint)
	var shines := PackedVector2Array()
	shines.resize(count)
	shines.fill(shine)
	looks.append_array(shines)


func bounds() -> AABB:
	if points.is_empty():
		return AABB()
	var box_of := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box_of = box_of.expand(point)
	return box_of


## With `lods` it also gets a plainer version for far away, which takes a while.
func mesh(lods := false) -> ArrayMesh:
	if points.is_empty():
		return ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = looks
	arrays[Mesh.ARRAY_TEX_UV2] = wraps
	arrays[Mesh.ARRAY_CUSTOM0] = shades
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(corners.to_byte_array().to_float32_array()))
	var material := _material if _material != null else load(PATH) as Material
	var flags := Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var versions := {}
	if lods:
		var plainer := ImporterMesh.new()
		plainer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material, "", flags)
		plainer.generate_lods(25.0, 60.0, [])
		for i: int in plainer.get_surface_lod_count(0):
			var left := plainer.get_surface_lod_indices(0, i)
			if left.size() > corners.size(): # A third of the triangles. With fewer, small things melt into one.
				versions[plainer.get_surface_lod_size(0, i)] = left
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], versions, flags)
	made.surface_set_material(0, material)
	return made


func _add(shape: Array, size: Vector3, middle: Vector3, color: String, turn: Vector3) -> FreightMesh:
	var turned := Basis.from_euler(turn * PI / 180.0)
	points.append_array(Transform3D(turned * Basis.from_scale(size), middle) * (shape[0] as PackedVector3Array))
	var unsquash := Transform3D(turned * Basis.from_scale(Vector3.ONE / size.max(Vector3.ONE * 0.0001)))
	var first := normals.size()
	normals.append_array(unsquash * (shape[1] as PackedVector3Array))
	if not is_equal_approx(size.x, size.y) or not is_equal_approx(size.y, size.z) or size.x != 1.0:
		for i: int in range(first, normals.size()):
			normals[i] = normals[i].normalized()
	fill(points.size() - first, Color(color).srgb_to_linear(), _look)
	wraps.resize(points.size())
	for i: int in range(first, points.size(), 3):
		corners.append(Vector3(i, i + 1, i + 2))
	var lit := PackedFloat32Array()
	lit.resize(points.size() - first)
	lit.fill(1.0)
	shades.append_array(lit)
	return self


static func _flat(outline: Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point: Array in outline:
		made.append(Vector2(point[0], point[1]))
	return made


## A mesh as loose triangles: points and normals.
static func _shape(id: String, build: Callable) -> Array:
	_lock.lock()
	var known: Array = _shapes.get(id, [])
	_lock.unlock()
	if known.is_empty():
		var mesh := build.call() as Mesh
		if mesh is PrimitiveMesh:
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (mesh as PrimitiveMesh).get_mesh_arrays())
			mesh = plain
		var at := PackedVector3Array()
		var out := PackedVector3Array()
		for surface: int in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var all: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			if arrays[Mesh.ARRAY_INDEX] == null:
				at.append_array(all)
				out.append_array(ways)
				continue
			for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				at.append(all[i])
				out.append(ways[i])
		known = [at, out]
		_lock.lock()
		_shapes[id] = known
		_lock.unlock()
	return known
