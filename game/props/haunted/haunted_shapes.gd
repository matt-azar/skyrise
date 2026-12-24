class_name HauntedShapes
## The same shapes as Shapes, made much faster and shared. The house builds
## thousands of small parts as it loads, and many of them are alike.
##
## Never change a mesh from here, such as with surface_set_material: other
## props may be using it. Take one from Shapes for that.

static var _made: Dictionary[Array, WeakRef] = {} # Weak, so they go when the floor does.
static var _rounds: Dictionary[int, PackedVector2Array] = {}
## What every rounded box has in common: for each point, the corner it belongs
## to, the way it faces from there, and where it is on its face.
static var _corners: PackedVector3Array = []
static var _facing: PackedVector3Array = []
static var _across: PackedVector2Array = []
static var _bends: PackedVector2Array = []
static var _box_indices: PackedInt32Array = []


static func lathe(outline: PackedVector2Array, material: Material, segments := Shapes.SEGMENTS, stretch := Vector2.ONE) -> ArrayMesh:
	var key := [&"lathe", outline.duplicate(), _id(material), segments, stretch]
	var found := _find(key)
	return found if found != null else _keep(key, _lathe(outline, material, segments, stretch))


static func sphere(size: Vector3, material: Material, segments := Shapes.SEGMENTS) -> ArrayMesh:
	var key := [&"sphere", size, _id(material), segments]
	var found := _find(key)
	if found != null:
		return found
	var outline := PackedVector2Array()
	var steps := maxi(segments / 2, 4)
	for i: int in steps + 1:
		var angle := PI * i / steps - PI / 2.0
		outline.append(Vector2(maxf(cos(angle), 0.0) * 0.5, sin(angle) * size.y / 2.0))
	return _keep(key, _lathe(outline, material, segments, Vector2(size.x, size.z)))


static func tube(path: PackedVector3Array, radius: float, material: Material, sides := 10) -> ArrayMesh:
	var key := [&"tube", path.duplicate(), radius, _id(material), sides]
	var found := _find(key)
	return found if found != null else _keep(key, _tube(path, radius, material, sides))


static func prism(outline: PackedVector2Array, depth: float, material: Material) -> ArrayMesh:
	var key := [&"prism", outline.duplicate(), depth, _id(material)]
	var found := _find(key)
	return found if found != null else _keep(key, Shapes.prism(outline, depth, material))


static func rounded(size: Vector3, radius: float, material: String) -> ArrayMesh:
	var key := [&"rounded", size, radius, material]
	var found := _find(key)
	return found if found != null else _keep(key, _rounded(size, radius, Blocks.material(material)))


static func _id(material: Material) -> int:
	return material.get_instance_id() if material != null else 0


static func _find(key: Array) -> ArrayMesh:
	var held: WeakRef = _made.get(key)
	return held.get_ref() as ArrayMesh if held != null else null


static func _keep(key: Array, mesh: ArrayMesh) -> ArrayMesh:
	_made[key] = weakref(mesh)
	return mesh


## Points around a circle, the first one again at the end.
static func _round(segments: int) -> PackedVector2Array:
	if not _rounds.has(segments):
		var made := PackedVector2Array()
		for turn: int in segments + 1:
			made.append(Vector2(sin(TAU * turn / segments), cos(TAU * turn / segments)))
		_rounds[segments] = made
	return _rounds[segments]


static func _lathe(outline: PackedVector2Array, material: Material, segments: int, stretch: Vector2) -> ArrayMesh:
	var circle := _round(segments)
	var flat := PackedVector2Array()
	for i: int in outline.size() - 1:
		var along := outline[i + 1] - outline[i]
		flat.append(Vector2(along.y, -along.x).normalized())
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	points.resize(flat.size() * segments * 6)
	normals.resize(points.size())
	var n := 0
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
		var from_x := from.x * stretch.x
		var from_z := from.x * stretch.y
		var to_x := to.x * stretch.x
		var to_z := to.x * stretch.y
		var low_x := low.x / stretch.x
		var low_z := low.x / stretch.y
		var high_x := high.x / stretch.x
		var high_z := high.x / stretch.y
		var way := circle[0]
		var a := Vector3(way.x * from_x, from.y, way.y * from_z)
		var d := Vector3(way.x * to_x, to.y, way.y * to_z)
		var a_out := Vector3(way.x * low_x, low.y, way.y * low_z).normalized()
		var d_out := Vector3(way.x * high_x, high.y, way.y * high_z).normalized()
		for turn: int in segments:
			way = circle[turn + 1]
			var b := Vector3(way.x * from_x, from.y, way.y * from_z)
			var c := Vector3(way.x * to_x, to.y, way.y * to_z)
			var b_out := Vector3(way.x * low_x, low.y, way.y * low_z).normalized()
			var c_out := Vector3(way.x * high_x, high.y, way.y * high_z).normalized()
			# Godot's front faces wind clockwise. A corner on the axis has no area.
			var face := (b - a).cross(c - a)
			if face.length_squared() >= 1e-14:
				points[n] = a
				normals[n] = a_out
				if face.dot(a_out + b_out + c_out) >= 0.0:
					points[n + 1] = c
					normals[n + 1] = c_out
					points[n + 2] = b
					normals[n + 2] = b_out
				else:
					points[n + 1] = b
					normals[n + 1] = b_out
					points[n + 2] = c
					normals[n + 2] = c_out
				n += 3
			face = (c - a).cross(d - a)
			if face.length_squared() >= 1e-14:
				points[n] = a
				normals[n] = a_out
				if face.dot(a_out + c_out + d_out) >= 0.0:
					points[n + 1] = d
					normals[n + 1] = d_out
					points[n + 2] = c
					normals[n + 2] = c_out
				else:
					points[n + 1] = c
					normals[n + 1] = c_out
					points[n + 2] = d
					normals[n + 2] = d_out
				n += 3
			a = b
			d = c
			a_out = b_out
			d_out = c_out
	return _mesh(points, normals, n, material)


static func _tube(path: PackedVector3Array, radius: float, material: Material, sides: int) -> ArrayMesh:
	var circle := _round(sides)
	var last := path.size() - 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	points.resize(last * sides * 6 + sides * 6)
	normals.resize(points.size())
	var n := 0
	var across := Vector3.ZERO
	var first := PackedVector3Array()
	var before := PackedVector3Array()
	for i: int in last + 1:
		var along := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along).normalized()
		var ring := PackedVector3Array()
		for side: int in sides + 1:
			ring.append(across * circle[side].y + up * circle[side].x)
		if i > 0:
			for side: int in sides:
				var a := path[i - 1] + before[side] * radius
				var b := path[i - 1] + before[side + 1] * radius
				var c := path[i] + ring[side + 1] * radius
				var d := path[i] + ring[side] * radius
				var face := (b - a).cross(c - a)
				if face.length_squared() >= 1e-14:
					var flip := face.dot(before[side] + before[side + 1] + ring[side + 1]) >= 0.0
					points[n] = a
					normals[n] = before[side]
					points[n + 1] = c if flip else b
					normals[n + 1] = ring[side + 1] if flip else before[side + 1]
					points[n + 2] = b if flip else c
					normals[n + 2] = before[side + 1] if flip else ring[side + 1]
					n += 3
				face = (c - a).cross(d - a)
				if face.length_squared() >= 1e-14:
					var flip := face.dot(before[side] + ring[side + 1] + ring[side]) >= 0.0
					points[n] = a
					normals[n] = before[side]
					points[n + 1] = d if flip else c
					normals[n + 1] = ring[side] if flip else ring[side + 1]
					points[n + 2] = c if flip else d
					normals[n + 2] = ring[side + 1] if flip else ring[side]
					n += 3
		else:
			first = ring
		before = ring
	for end: int in [0, last]:
		var ring := first if end == 0 else before
		var out := (path[end] - path[1 if end == 0 else end - 1]).normalized()
		for side: int in sides:
			var b := path[end] + ring[side] * radius
			var c := path[end] + ring[side + 1] * radius
			var face := (b - path[end]).cross(c - path[end])
			if face.length_squared() < 1e-14:
				continue
			var flip := face.dot(out) >= 0.0
			points[n] = path[end]
			points[n + 1] = c if flip else b
			points[n + 2] = b if flip else c
			normals[n] = out
			normals[n + 1] = out
			normals[n + 2] = out
			n += 3
	return _mesh(points, normals, n, material)


## As Blocks.rounded_mesh.
static func _rounded(size: Vector3, radius: float, material: Material) -> ArrayMesh:
	const PAD := 0.02
	if _corners.is_empty():
		_plan_box()
	radius = minf(radius, size[size.min_axis_index()] * 0.499)
	var half := size / 2.0
	var inner := half - Vector3.ONE * radius
	var sheet := Vector2(2.0 * (size.x + size.z) + 5.0 * PAD, size.y + size.z + 3.0 * PAD)
	var points := PackedVector3Array()
	var patches := PackedVector2Array()
	points.resize(_corners.size())
	patches.resize(_corners.size())
	for i: int in _corners.size():
		points[i] = _corners[i] * inner + _facing[i] * radius
	var row_ends: Array[float] = [PAD, PAD]
	var each := _corners.size() / 6
	for face: int in 6:
		var wide := size[[0, 0, 2, 2, 0, 0][face]]
		var tall := size[[1, 1, 1, 1, 2, 2][face]]
		var row := 1 if face > 3 else 0
		var middle := Vector2(row_ends[row] + wide / 2.0, (PAD if row == 0 else size.y + 2.0 * PAD) + tall / 2.0)
		row_ends[row] += wide + PAD
		var flat := Vector2(wide, tall) / 2.0 - Vector2.ONE * radius
		for i: int in range(face * each, (face + 1) * each):
			patches[i] = (middle + _across[i] * flat + _bends[i] * radius) / sheet
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = _facing
	arrays[Mesh.ARRAY_TEX_UV2] = patches
	arrays[Mesh.ARRAY_INDEX] = _box_indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, material)
	var texel: float = ProjectSettings.get_setting("rendering/lightmapping/primitive_meshes/texel_size", 0.2)
	made.lightmap_size_hint = Vector2i((sheet / texel).ceil()).maxi(4)
	return made


static func _plan_box() -> void:
	const STEPS := 2
	const COUNT := 2 * STEPS + 2
	for face: int in 6:
		var axis: int = [2, 2, 0, 0, 1, 1][face]
		var across: int = [0, 0, 2, 2, 0, 0][face]
		var up: int = [1, 1, 1, 1, 2, 2][face]
		var side := 1.0 if face % 2 == 0 else -1.0
		var first := _corners.size()
		for i: int in COUNT:
			for j: int in COUNT:
				var at := Vector2(-1.0 if i <= STEPS else 1.0, -1.0 if j <= STEPS else 1.0)
				var bend := Vector2(_bend(i, STEPS), _bend(j, STEPS))
				var corner := Vector3.ZERO
				corner[axis] = side
				corner[across] = at.x
				corner[up] = at.y
				var way := Vector3.ZERO
				way[axis] = side
				way[across] = bend.x
				way[up] = bend.y
				_corners.append(corner)
				_facing.append(way.normalized())
				_across.append(at)
				_bends.append(bend)
		var tangent := Vector3.ZERO
		tangent[across] = 1.0
		var rise := Vector3.ZERO
		rise[up] = 1.0
		var flip := tangent.cross(rise)[axis] * side > 0.0
		for i: int in COUNT - 1:
			for j: int in COUNT - 1:
				var a := first + i * COUNT + j
				var b := a + COUNT
				_box_indices.append_array(PackedInt32Array([a, a + 1, b, b, a + 1, b + 1] if flip else [a, b, a + 1, b, b + 1, a + 1]))


static func _bend(i: int, steps: int) -> float:
	return -tan(PI / 4.0 * (steps - i) / steps) if i <= steps else tan(PI / 4.0 * (i - steps - 1) / steps)


static func _mesh(points: PackedVector3Array, normals: PackedVector3Array, count: int, material: Material) -> ArrayMesh:
	var made := ArrayMesh.new()
	if count == 0:
		return made
	points.resize(count)
	normals.resize(count)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, material)
	return made
