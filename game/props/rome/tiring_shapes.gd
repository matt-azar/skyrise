class_name RomeTiringShapes
## Joins painted parts into one mesh that draws in one go, for the puppets, the costumes
## and the properties of the tiring house.

const THINGS := "res://art/models/rome_things/rome_things.glb"

static var _paint: StandardMaterial3D


## A thing from tools/rome/things.py as one mesh, with a surface for each of its finishes.
static func model(what: String) -> ArrayMesh:
	var made := ArrayMesh.new()
	var kit := (load(THINGS) as PackedScene).instantiate()
	for child: Node in kit.find_children(what + "*", "MeshInstance3D", true, false):
		var spot := String(child.name)
		if spot != what and not spot.begins_with(what + "__"):
			continue
		var mesh := (child as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(surface))
			made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface))
	kit.free()
	return made


## One material for everything here. The colors are in the meshes.
static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.72
		_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _paint


## Each part is [mesh, place, color]. The place is a Vector3 or a Transform3D.
static func joined(parts: Array) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for piece: Array in parts:
		var mesh := piece[0] as Mesh
		var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
		var turn := place.basis.inverse().transposed()
		var color := Color(String(piece[2])) if piece[2] is String else piece[2] as Color
		for surface: int in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var first := points.size()
			for point: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				points.append(place * point)
				colors.append(color)
			for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
				normals.append((turn * normal).normalized())
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size() - first))
			for index: int in order:
				indices.append(first + index)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint())
	return made


## A place turned by degrees and stretched.
static func at(x: float, y: float, z: float, turn := Vector3.ZERO, stretch := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * (PI / 180.0)).scaled_local(stretch), Vector3(x, y, z))


static func block(x: float, y: float, z: float) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(x, y, z)
	return mesh


static func rod(radius: float, height: float, top := -1.0, sides := 10) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return mesh


static func ball(x: float, y: float, z: float, sides := 14) -> ArrayMesh:
	return Shapes.sphere(Vector3(x, y, z), null, sides)


static func turned(outline: Array[Vector2], sides := 16) -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array(outline), null, sides)


static func bar(path: Array[Vector3], radius: float, sides := 6) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array(path), radius, null, sides)


static func cut(outline: Array[Vector2], depth: float) -> ArrayMesh:
	return Shapes.prism(PackedVector2Array(outline), depth, null)


## Hanging cloth, from the hem up, with folds that are deepest at the hem.
static func cloth(outline: Array[Vector2], stretch: Vector2, folds: int, depth: float) -> ArrayMesh:
	return PenthouseRoom.folded(outline, stretch, folds, depth, null)


## A bent sheet of cloth. `where` turns two numbers from 0 to 1 into a point.
static func sheet(across: int, along: int, where: Callable) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in along + 1:
		for i: int in across + 1:
			tool.add_vertex(where.call(float(i) / across, float(j) / along) as Vector3)
	for j: int in along:
		for i: int in across:
			var a := j * (across + 1) + i
			for corner: int in [a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


static func wreath(radius: float, leaf: float, color: String, count := 16) -> Array:
	var parts: Array = [[Shapes.lathe(PackedVector2Array([Vector2(radius, -leaf * 0.12), Vector2(radius + leaf * 0.12, 0), Vector2(radius, leaf * 0.12)]), null, 18), Vector3.ZERO, Color(color).darkened(0.3)]]
	for i: int in count:
		var angle := TAU * i / count
		var place := Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, 0.5 if i % 2 else -0.45) * Basis(Vector3.UP, 1.0), Vector3(sin(angle), 0, cos(angle)) * (radius + leaf * 0.1))
		parts.append([ball(leaf * 0.42, leaf * 0.12, leaf, 6), place, Color(color).lightened(0.12 * (i % 3))])
	return parts


static func moved(parts: Array, place: Transform3D) -> Array:
	var made: Array = []
	for piece: Array in parts:
		var was: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
		made.append([piece[0], place * was, piece[2]])
	return made
