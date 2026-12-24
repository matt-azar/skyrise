class_name WhiteRoomMeshes
## Joins small meshes into one, with a surface for each material.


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
			tools[paint].append_from(plain, 0, place)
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
	var paint := Blocks.material(material).duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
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
