class_name PierWheelMold
extends RefCounted
## Collects many parts into one mesh with a surface for each material, so that a
## moving thing with hundreds of parts draws at once.

## The material of each surface of the finished mesh, in order.
var materials: Array[String] = []

var _tools: Array[SurfaceTool] = []
var _box := _plain(BoxMesh.new())
var _rod: ArrayMesh


func _init() -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 1.0
	rod.bottom_radius = 1.0
	rod.height = 1.0
	rod.radial_segments = 8
	rod.rings = 0
	_rod = _plain(rod)


func add(mesh: Mesh, at: Transform3D, material: String) -> void:
	_append(_plain(mesh), at, material)


func box(size: Vector3, at: Vector3, material: String, turn := Basis.IDENTITY) -> void:
	_append(_box, Transform3D(turn * Basis.from_scale(size), at), material)


## A square bar from one point to another. `across` is its width along X, if it runs in the YZ plane.
func bar(from: Vector3, to: Vector3, across: float, deep: float, material: String) -> void:
	_append(_box, _between(from, to, Vector3(across, from.distance_to(to), deep)), material)


func rod(from: Vector3, to: Vector3, radius: float, material: String) -> void:
	_append(_rod, _between(from, to, Vector3(radius, from.distance_to(to), radius)), material)


## A flat sheet with this outline, seen from both sides.
func sheet(outline: PackedVector3Array, material: String) -> void:
	var tool := _tool(material)
	var way := (outline[1] - outline[0]).cross(outline[2] - outline[0]).normalized()
	for side: float in [1.0, -1.0]:
		for i: int in outline.size() - 2:
			var corners: Array[Vector3] = [outline[0], outline[i + 1], outline[i + 2]]
			if side > 0.0: # Godot's front faces wind clockwise.
				corners.reverse()
			var raw := []
			raw.resize(Mesh.ARRAY_MAX)
			raw[Mesh.ARRAY_VERTEX] = PackedVector3Array(corners)
			raw[Mesh.ARRAY_NORMAL] = PackedVector3Array([way * side, way * side, way * side])
			raw[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, raw)
			tool.append_from(Shapes.loose(mesh), 0, Transform3D.IDENTITY)


func made() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i: int in _tools.size():
		_tools[i].set_material(Blocks.material(materials[i]))
		_tools[i].commit(mesh)
	return mesh


func _append(mesh: ArrayMesh, at: Transform3D, material: String) -> void:
	_tool(material).append_from(Shapes.loose(mesh), 0, at)


func _tool(material: String) -> SurfaceTool:
	var found := materials.find(material)
	if found >= 0:
		return _tools[found]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	materials.append(material)
	_tools.append(tool)
	return tool


static func _between(from: Vector3, to: Vector3, size: Vector3) -> Transform3D:
	var up := (to - from).normalized()
	var side := Vector3.RIGHT if absf(up.x) < 0.95 else Vector3.BACK
	var front := side.cross(up).normalized()
	return Transform3D(Basis(up.cross(front) * size.x, up * size.y, front * size.z), (from + to) / 2.0)


## Shapes differ in what they store, so this keeps only what all of them have.
static func _plain(mesh: Mesh) -> ArrayMesh:
	var from := mesh.surface_get_arrays(0)
	var raw := []
	raw.resize(Mesh.ARRAY_MAX)
	raw[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
	raw[Mesh.ARRAY_NORMAL] = from[Mesh.ARRAY_NORMAL]
	raw[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
	if raw[Mesh.ARRAY_INDEX] == null:
		raw[Mesh.ARRAY_INDEX] = PackedInt32Array(range((raw[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, raw)
	return result
