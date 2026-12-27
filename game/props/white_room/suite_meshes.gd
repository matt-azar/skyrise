class_name WhiteRoomMeshes
## Joins small meshes into one, with a surface for each material.

const TABLE := "res://art/models/white_room_table/white_room_table.glb"

static var _made: Dictionary[String, Mesh] = {}
static var _open: Dictionary[String, StandardMaterial3D] = {} ## Paints seen from both sides.


## One thing from tools/assets/white_room_table.py, such as "potato". Everyone gets the same mesh.
static func made(thing: String) -> Mesh:
	if _made.is_empty():
		var found: Dictionary[String, Array] = {}
		var scene := (load(TABLE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			var id := String(node.name).get_slice("__", 0)
			if not found.has(id):
				found[id] = []
			found[id].append([(node as MeshInstance3D).mesh, Vector3.ZERO])
		scene.free()
		for id: String in found:
			_made[id] = gather(found[id])
	return _made[thing]


## A petal that stands on its foot and opens toward +Z. `cup` rounds it from side to side, and `curl` bends its edge out.
static func petal(long: float, wide: float, cup: float, curl: float, paint: String) -> ArrayMesh:
	return sheet(4, 5, paint, func(across: float, up: float) -> Vector3:
		var x := (across - 0.5) * 2.0
		var broad := wide * 0.5 * sqrt(maxf(0.0, 1.0 - pow(absf(up * 1.7 - 1.0) / 1.02 if up > 0.588 else (1.0 - up / 0.62) * 0.86, 2.0)))
		return Vector3(x * broad, up * long * (1.0 - 0.08 * x * x), long * (curl * up * up - cup * sin(up * PI) * (1.0 - x * x) - 0.25 * curl * x * x * up)))


## Each part is [mesh, place], and the place is a Transform3D or a Vector3.
static func gather(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in parts:
		var mesh := piece[0] as Mesh
		var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
		for surface: int in mesh.get_surface_count():
			var paint := mesh.surface_get_material(surface)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
				tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[paint].set_material(paint)
			# Shapes differ in what they store, so keep only what all of them have.
			var arrays := mesh.surface_get_arrays(surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null: # Or it would be lost beside parts that have them.
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[paint].append_from(Shapes.loose(plain), 0, place)
	var joined := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(joined)
	return joined


## A mitered frame around an opening. `outline` goes from the opening outward, as
## (distance, depth).
static func frame(size: Vector2, outline: Array[Vector2], material: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	var half := size / 2.0
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in outline.size() - 1:
			var near := outline[i]
			var far := outline[i + 1]
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.add_vertex(turned * corners[at])
	return tool.commit()


## A bent sheet, such as cloth. `at` turns two numbers from 0 to 1 into a point.
static func sheet(across: int, along: int, material: String, at: Callable) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not _open.has(material):
		_open[material] = Blocks.material(material).duplicate() as StandardMaterial3D
		_open[material].cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(_open[material])
	for j: int in along + 1:
		for i: int in across + 1:
			tool.add_vertex(at.call(float(i) / across, float(j) / along) as Vector3)
	for j: int in along:
		for i: int in across:
			var a := j * (across + 1) + i
			for corner: int in [a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
