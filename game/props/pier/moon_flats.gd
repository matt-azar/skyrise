class_name PierMoonFlats
## Cuts the moon ride's painted flats out of plywood. tools/assets/pier_moon.py
## paints them and writes their outlines in data/pier_moon/flats.json.

const SHEETS := "res://art/textures/pier_moon/"
const THICK := 0.012
const PLY := 0.9925 ## Where bare plywood is on every sheet, from its top.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/pier_moon/flats.json")
	return _data


static func about(id: String) -> Dictionary:
	return data().flats[id]


static func paint(sheet: String) -> Texture2D:
	return load(SHEETS + sheet + ".webp") as Texture2D


static func luminous(sheet: String) -> Texture2D:
	return load(SHEETS + sheet + "_glow.webp") as Texture2D


static func start() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## Adds a flat to a mesh. Its pivot, or the middle of its foot, goes to `place`, and it faces +Z.
static func cut(tool: SurfaceTool, id: String, place := Transform3D.IDENTITY, flip := false) -> void:
	var flat := about(id)
	var uv: Array = flat.uv
	var size: Array = flat.size
	var pivot: Array = flat.pivot
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	for point: Array in flat.outline:
		var at := Vector2(point[0], point[1])
		places.append(Vector2(uv[0] + uv[2] * ((at.x + pivot[0]) / size[0] + 0.5), uv[1] + uv[3] * (1.0 - (at.y + pivot[1]) / size[1])))
		points.append(Vector2(-at.x if flip else at.x, at.y))
	var triangles := Geometry2D.triangulate_polygon(points)
	var half := Vector3(0, 0, THICK / 2.0)
	for i: int in range(0, triangles.size(), 3):
		var front: Array[Vector3] = []
		var back: Array[Vector3] = []
		var painted: Array[Vector2] = []
		var bare: Array[Vector2] = []
		for j: int in 3:
			var at := points[triangles[i + j]]
			front.append(place * (Vector3(at.x, at.y, 0) + half))
			back.append(place * (Vector3(at.x, at.y, 0) - half))
			painted.append(places[triangles[i + j]])
			bare.append(Vector2(0.5 + at.x * 0.1, PLY))
		_triangle(tool, front, painted, place.basis.z)
		_triangle(tool, back, bare, -place.basis.z)
	var clockwise := Geometry2D.is_polygon_clockwise(points)
	for i: int in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var out := Vector3(b.y - a.y, a.x - b.x, 0) * (-1.0 if clockwise else 1.0)
		bar(tool, place * (Vector3(a.x, a.y, 0) + half), place * (Vector3(b.x, b.y, 0) + half), place * (Vector3(b.x, b.y, 0) - half), place * (Vector3(a.x, a.y, 0) - half), place.basis * out)


## Four corners of bare plywood.
static func bar(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var spots: Array[Vector2] = [Vector2(0.3, PLY), Vector2(0.3 + a.distance_to(b) * 0.1, PLY), Vector2(0.3 + a.distance_to(b) * 0.1, PLY + 0.002), Vector2(0.3, PLY + 0.002)]
	_triangle(tool, [a, b, c], [spots[0], spots[1], spots[2]], out)
	_triangle(tool, [a, c, d], [spots[0], spots[2], spots[3]], out)


## A thin batten from one height to another behind a flat's pivot: a rod, or a string.
static func batten(tool: SurfaceTool, from: float, to: float, wide: float, place := Transform3D.IDENTITY) -> void:
	var w := wide / 2.0
	var z := -THICK
	for side: float in [1.0, -1.0]:
		var d := z + w * side
		bar(tool, place * Vector3(-w, from, d), place * Vector3(w, from, d), place * Vector3(w, to, d), place * Vector3(-w, to, d), place.basis.z * side)
		bar(tool, place * Vector3(w * side, from, z - w), place * Vector3(w * side, from, z + w), place * Vector3(w * side, to, z + w), place * Vector3(w * side, to, z - w), place.basis.x * side)


static func _triangle(tool: SurfaceTool, corners: Array[Vector3], spots: Array[Vector2], normal: Vector3) -> void:
	# Godot's front faces wind clockwise.
	var flipped := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) >= 0.0
	for i: int in ([0, 2, 1] if flipped else [0, 1, 2]):
		tool.set_normal(normal.normalized())
		tool.set_uv(spots[i])
		tool.add_vertex(corners[i])


## A flat for the lit side of the front wall, where the building's own light falls on it.
static func lit(sheet: String, glow := 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = paint(sheet)
	made.roughness = 0.85
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0.0:
		made.emission_enabled = true
		made.emission_texture = paint(sheet)
		made.emission_energy_multiplier = glow
	return made


## Makes one mesh of [mesh, transform] pieces in one material. SurfaceTool drops pieces that differ in what
## they store, such as a tube without UVs beside a box.
static func join(pieces: Array[Array], material: Material, onto: ArrayMesh = null) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for piece: Array in pieces:
		var mesh: Mesh = piece[0]
		var place: Transform3D = piece[1]
		for surface: int in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var first := points.size()
			var found: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			points.append_array(place * found)
			for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
				normals.append((place.basis * normal).normalized())
			if arrays[Mesh.ARRAY_INDEX] == null:
				indices.append_array(PackedInt32Array(range(first, first + found.size())))
			else:
				for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
					indices.append(first + index)
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_INDEX] = indices
	var whole := onto if onto != null else ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	whole.surface_set_material(whole.get_surface_count() - 1, material)
	return whole


## A toothed wheel 1 m across with four spokes, as thick as a finger. Scale it.
static func gear(teeth := 16) -> ArrayMesh:
	var iron := Blocks.material("pier_car_iron")
	var lying := Transform3D(Basis(Vector3.RIGHT, PI / 2.0))
	var pieces: Array[Array] = [
		[Shapes.lathe(PackedVector2Array([Vector2(0.34, -0.045), Vector2(0.43, -0.045), Vector2(0.43, 0.045), Vector2(0.34, 0.045), Vector2(0.34, -0.045)]), iron, 24), lying],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.11, -0.08), Vector2(0.11, 0.08), Vector2(0.0, 0.08)]), iron, 12), lying],
	]
	var tooth := PI * 0.43 / teeth
	var wedge := Shapes.prism(PackedVector2Array([Vector2(0.42, -tooth * 0.95), Vector2(0.5, -tooth * 0.5), Vector2(0.5, tooth * 0.5), Vector2(0.42, tooth * 0.95)]), 0.085, iron)
	for i: int in teeth:
		pieces.append([wedge, Transform3D(Basis(Vector3.BACK, TAU * i / teeth))])
	for i: int in 2:
		pieces.append([Blocks.box_mesh(Vector3(0.72, 0.07, 0.05), "pier_car_iron"), Transform3D(Basis(Vector3.BACK, PI / 2.0 * i))])
	return join(pieces, iron)
