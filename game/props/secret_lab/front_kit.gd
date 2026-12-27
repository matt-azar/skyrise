class_name LabFrontKit
## Small things the front office, the airlock and the passages share.

const SHEET := "res://data/secret_lab/front_sheet.json"
const INK := Color("26282a")
const PEN := Color("2d3d6e")

static var _places: Dictionary = {}
static var _files: Dictionary[String, Dictionary] = {} # Each model file's meshes, by name.
static var _models: Dictionary[String, ArrayMesh] = {}


## A thing from art/models/`file`/, made by tools/secret_lab/office_front.py or office_files.py, with a
## surface for each of its finishes. Every caller gets the same mesh, so don't change it.
static func model(id: String, file := "lab_front") -> ArrayMesh:
	var key := file + "/" + id
	if _models.has(key):
		return _models[key]
	if not _files.has(file):
		var found := {}
		var scene := (load("res://art/models/%s/%s.glb" % [file, file]) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			found[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
		_files[file] = found
	var made := ArrayMesh.new()
	var next := id
	while _files[file].has(next): # Its finishes are id, id__2, id__3.
		var mesh := _files[file][next] as Mesh
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(0))
		next = "%s__%d" % [id, made.get_surface_count() + 1]
	if made.get_surface_count() == 0:
		push_error("Nothing in %s called %s" % [file, id])
	_models[key] = made
	return made


static func at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## Lays small parts together as one mesh with a surface for each material: [[mesh, place], ...].
static func join(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for entry: Array in parts:
		var mesh := entry[0] as Mesh
		var material := mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := Shapes.arrays_of(mesh)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		tools[material].append_from(LooseMesh.of(arrays), 0, entry[1])
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(made)
	return made


## A box with beveled edges that catch the light like round ones. A seventh of the triangles
## of Blocks.rounded_mesh(). It has no texture coordinates, so give it plain paint, or join() it.
static func soft(size: Vector3, radius: float, paint: String) -> ArrayMesh:
	var key := [&"front_soft", size, radius]
	var surface := Shapes.kept(key)
	if surface.is_empty():
		surface = _soft(size, minf(radius, size[size.min_axis_index()] * 0.499))
		Shapes.keep(key, surface)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, Blocks.material(paint))
	Shapes.know(mesh, surface)
	return mesh


## Each of the eight corners has a point on each of its three faces, numbered corner * 3 + axis.
static func _soft(size: Vector3, radius: float) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for corner: int in 8:
		var side := Vector3(-1 if corner & 1 else 1, -1 if corner & 2 else 1, -1 if corner & 4 else 1)
		for axis: int in 3:
			var normal := Vector3.ZERO
			normal[axis] = side[axis]
			points.append(side * (size / 2.0 - Vector3.ONE * radius) + normal * radius)
			normals.append(normal)
	var add := func(a: int, b: int, c: int) -> void:
		var out := normals[a] + normals[b] + normals[c]
		if (points[b] - points[a]).cross(points[c] - points[a]).dot(out) > 0.0: # The front is clockwise.
			indices.append_array([a, c, b])
		else:
			indices.append_array([a, b, c])
	for axis: int in 3:
		var one := 1 << ((axis + 1) % 3)
		var two := 1 << ((axis + 2) % 3)
		for far: int in [0, 1 << axis]:
			add.call(far * 3 + axis, (far | one) * 3 + axis, (far | one | two) * 3 + axis)
			add.call(far * 3 + axis, (far | one | two) * 3 + axis, (far | two) * 3 + axis)
		for from: int in [0, one, two, one | two]: # The bevels along this axis.
			var to := from | (1 << axis)
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			add.call(from * 3 + u, from * 3 + v, to * 3 + v)
			add.call(from * 3 + u, to * 3 + v, to * 3 + u)
	for corner: int in 8:
		add.call(corner * 3, corner * 3 + 1, corner * 3 + 2)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_INDEX] = indices
	return surface


## The width and height in meters of a picture on the sheet that tools/assets/lab_front.py draws.
static func size_of(picture: String) -> Vector2:
	var place := _place(picture)
	return Vector2(place[4], place[5])


## A flat piece facing +Z that shows a picture from the sheet, or the part of it that `part` names.
static func picture(name: String, scale := 1.0, part := Rect2(0, 0, 1, 1)) -> ArrayMesh:
	var place := _place(name)
	var size := Vector2(place[4], place[5]) * part.size * scale / 2.0
	var from := Vector2(place[0], place[1]) + Vector2(place[2], place[3]) * part.position
	var to := from + Vector2(place[2], place[3]) * part.size
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-size.x, size.y, 0), Vector3(size.x, size.y, 0), Vector3(size.x, -size.y, 0), Vector3(-size.x, -size.y, 0)])
	surface[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	surface[Mesh.ARRAY_TEX_UV] = PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
	surface[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, Blocks.material("lab_front_sheet"))
	return mesh


## A round face cut out of a picture, such as a clock's.
static func disc(name: String, scale := 1.0) -> ArrayMesh:
	var place := _place(name)
	var middle := Vector2(place[0], place[1]) + Vector2(place[2], place[3]) / 2.0
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.BACK])
	var uvs := PackedVector2Array([middle])
	var corners := PackedInt32Array()
	for i: int in 40:
		var way := Vector2.UP.rotated(TAU * i / 40.0) * 0.492
		points.append(Vector3(way.x * float(place[4]), -way.y * float(place[5]), 0) * scale)
		normals.append(Vector3.BACK)
		uvs.append(middle + way * Vector2(place[2], place[3]))
		corners.append_array([0, i + 1, (i + 1) % 40 + 1])
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = uvs
	surface[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, Blocks.material("lab_front_sheet"))
	return mesh


## A coiled cord from one point to another, hanging in between.
static func coil(from: Vector3, to: Vector3, sag: float, turns: int, material: String) -> ArrayMesh:
	var path := PackedVector3Array()
	var steps := turns * 6
	for i: int in steps + 1:
		var part := float(i) / steps
		var middle := from.lerp(to, part) + Vector3.DOWN * sag * 4.0 * part * (1.0 - part)
		var ahead := (to - from + Vector3.DOWN * sag * 4.0 * (1.0 - 2.0 * part)).normalized()
		var side := ahead.cross(Vector3.BACK).normalized()
		var thin := clampf(minf(part, 1.0 - part) * 14.0, 0.0, 1.0)
		path.append(middle + (side * cos(TAU * part * turns) + ahead.cross(side) * sin(TAU * part * turns)) * 0.0075 * thin)
	return Shapes.tube(path, 0.0024, Blocks.material(material), 4)


static func player(near: Node) -> Player:
	return near.get_tree().get_first_node_in_group(&"player") as Player if near.is_inside_tree() else null


static func is_near(node: Node3D, reach: float) -> bool:
	var who := player(node)
	return who != null and who.global_position.distance_to(node.global_position) < reach


static func _place(name: String) -> Array:
	if _places.is_empty():
		_places = Building.read_json(SHEET)
	if not _places.has(name):
		push_error("Nothing on the sheet called " + name)
		return [0, 0, 0.1, 0.1, 0.1, 0.1]
	return _places[name]
