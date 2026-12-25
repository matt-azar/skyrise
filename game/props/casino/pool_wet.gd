class_name CasinoPoolWet
extends RefCounted
## Joins shapes into one mesh for something that lies in the pool. Each shape brings its own
## paint, in the vertex colors that pool_wet.gdshader reads.

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _paints := PackedColorArray()


## `glow` is 0 to 1.
func put(mesh: Mesh, color: Color, at := Transform3D.IDENTITY, glow := 0.0) -> CasinoPoolWet:
	var paint := color.srgb_to_linear()
	paint.a = glow
	var arrays := Shapes.arrays_of(mesh)
	var points: PackedVector3Array = at * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var turn := at.basis.inverse().transposed()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		order = arrays[Mesh.ARRAY_INDEX]
	else:
		order = PackedInt32Array(range(points.size()))
	for i: int in order:
		_points.append(points[i])
		_normals.append((turn * normals[i]).normalized())
		_paints.append(paint)
	return self


func ball(size: Vector3, at: Vector3, color: Color, glow := 0.0, sides := 14) -> CasinoPoolWet:
	return put(Shapes.sphere(size, null, sides), color, Transform3D(Basis.IDENTITY, at), glow)


func turned(outline: Array[Vector2], at: Vector3, color: Color, sides := 16, basis := Basis.IDENTITY) -> CasinoPoolWet:
	return put(Shapes.lathe(PackedVector2Array(outline), null, sides), color, Transform3D(basis, at))


func pipe(path: Array[Vector3], radius: float, color: Color, sides := 8) -> CasinoPoolWet:
	return put(Shapes.tube(PackedVector3Array(path), radius, null, sides), color)


func box(size: Vector3, at: Vector3, color: Color, basis := Basis.IDENTITY, glow := 0.0) -> CasinoPoolWet:
	var mesh := BoxMesh.new()
	mesh.size = size
	return put(mesh, color, Transform3D(basis, at), glow)


func cut(outline: PackedVector2Array, depth: float, at: Transform3D, color: Color, glow := 0.0) -> CasinoPoolWet:
	return put(Shapes.prism(outline, depth, null), color, at, glow)


func done(parent: Node3D, scales := false) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _paints
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Blocks.material("casino_pool_scales" if scales else "casino_pool_wet"))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Leaves the small parts of a prop out from this far away.
static func only_near(prop: Node3D, meters: float) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		if part.get_aabb().get_longest_axis_size() < 0.4:
			part.visibility_range_end = meters
