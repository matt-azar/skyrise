class_name MobyWorksMold
extends RefCounted
## Joins small parts into one mesh with a surface for each material, so a tool made
## of twenty pieces draws in two or three goes. Every place is the part's middle.

var _tools: Dictionary[Material, SurfaceTool] = {}


func add(mesh: Mesh, at: Transform3D) -> MobyWorksMold:
	for i: int in mesh.get_surface_count():
		var material := mesh.surface_get_material(i)
		if material == null and mesh is PrimitiveMesh:
			material = (mesh as PrimitiveMesh).material
		if not _tools.has(material):
			_tools[material] = SurfaceTool.new()
			_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[material].set_material(material)
		var arrays := mesh.surface_get_arrays(i)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_tools[material].append_from(Shapes.loose(plain), 0, at)
	return self


## `turn` is in degrees.
func box(size: Vector3, at: Vector3, material: String, turn := Vector3.ZERO) -> MobyWorksMold:
	return add(Blocks.box_mesh(size, material), _put(at, turn))


func rounded(size: Vector3, radius: float, at: Vector3, material: String, turn := Vector3.ZERO) -> MobyWorksMold:
	return add(Blocks.rounded_mesh(size, radius, material), _put(at, turn))


func rod(radius: float, height: float, at: Vector3, material: String, turn := Vector3.ZERO, sides := 10) -> MobyWorksMold:
	return lathe([Vector2(0, -height / 2.0), Vector2(radius, -height / 2.0), Vector2(radius, height / 2.0), Vector2(0, height / 2.0)], at, material, turn, sides)


func lathe(outline: Array[Vector2], at: Vector3, material: String, turn := Vector3.ZERO, sides := 16) -> MobyWorksMold:
	return add(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), sides), _put(at, turn))


func ball(size: Vector3, at: Vector3, material: String, turn := Vector3.ZERO, sides := 12) -> MobyWorksMold:
	return add(Shapes.sphere(size, Blocks.material(material), sides), _put(at, turn))


func tube(path: Array[Vector3], radius: float, material: String, sides := 7) -> MobyWorksMold:
	return add(Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), sides), Transform3D.IDENTITY)


func prism(outline: Array[Vector2], depth: float, at: Vector3, material: String, turn := Vector3.ZERO) -> MobyWorksMold:
	return add(Shapes.prism(PackedVector2Array(outline), depth, Blocks.material(material)), _put(at, turn))


func mesh() -> ArrayMesh:
	var made := ArrayMesh.new()
	for material: Material in _tools:
		_tools[material].commit(made)
	return made


func _put(at: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0), at)
