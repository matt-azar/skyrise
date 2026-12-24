class_name Office80Weld
extends RefCounted
## Joins many small shapes into one mesh with a surface for each material, so a
## detailed part made by a script draws quickly.

var _tools: Dictionary[Material, SurfaceTool] = {}


func add(mesh: Mesh, at := Vector3.ZERO, degrees := Vector3.ZERO) -> Office80Weld:
	return place(mesh, Transform3D(Basis.from_euler(degrees * PI / 180.0), at))


func place(mesh: Mesh, at: Transform3D) -> Office80Weld:
	var material := mesh.surface_get_material(0)
	if not _tools.has(material):
		_tools[material] = SurfaceTool.new()
		_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material].set_material(material)
	# Shapes differ in what they store, so keep only what all of them have.
	var arrays := mesh.surface_get_arrays(0)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	if arrays[Mesh.ARRAY_INDEX] == null: # Mixed with indexed shapes, it would vanish.
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tools[material].append_from(plain, 0, at)
	return self


func box(size: Vector3, at: Vector3, material: String, degrees := Vector3.ZERO, radius := 0.0) -> Office80Weld:
	return add(Blocks.rounded_mesh(size, radius, material) if radius > 0.0 else Blocks.box_mesh(size, material), at, degrees)


func cylinder(radius: float, height: float, at: Vector3, material: String, degrees := Vector3.ZERO) -> Office80Weld:
	return add(Blocks.cylinder_mesh(Vector3(radius * 2, height, radius * 2), material), at, degrees)


func lathe(outline: Array[Vector2], at: Vector3, material: String, degrees := Vector3.ZERO, segments := 24) -> Office80Weld:
	return add(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), segments), at, degrees)


func tube(path: PackedVector3Array, radius: float, material: String, sides := 8) -> Office80Weld:
	return add(Shapes.tube(path, radius, Blocks.material(material), sides))


func done() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for material: Material in _tools:
		_tools[material].commit(mesh)
	return mesh


## A path with its corners rounded off.
static func rounded(path: PackedVector3Array, radius: float, steps := 6) -> PackedVector3Array:
	var smooth := PackedVector3Array([path[0]])
	for i: int in range(1, path.size() - 1):
		var back := path[i - 1] - path[i]
		var on := path[i + 1] - path[i]
		var cut := minf(radius, minf(back.length(), on.length()) * 0.49)
		var from := path[i] + back.normalized() * cut
		var to := path[i] + on.normalized() * cut
		for step: int in steps + 1:
			var part := float(step) / steps
			smooth.append(from.lerp(path[i], part).lerp(path[i].lerp(to, part), part))
	smooth.append(path[-1])
	return smooth


## A transform whose Y axis runs along `way`, for things made upright.
static func along(way: Vector3, at: Vector3) -> Transform3D:
	var up := way.normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, up, side.cross(up)), at)
