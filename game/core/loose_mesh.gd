class_name LooseMesh
extends Mesh
## A mesh that never goes to the graphics card, for joining shapes into one with
## `SurfaceTool.append_from`. Godot reads an ordinary mesh back from the card for
## that, which stops everything until the card has caught up.

var _surfaces: Array[Array] = []


## Takes the arrays of one surface of triangles.
static func of(arrays: Array) -> LooseMesh:
	var made := LooseMesh.new()
	made._surfaces.append(arrays)
	return made


func _get_surface_count() -> int:
	return _surfaces.size()


func _surface_get_arrays(index: int) -> Array:
	return _surfaces[index]


func _surface_get_primitive_type(_index: int) -> int:
	return Mesh.PRIMITIVE_TRIANGLES


func _surface_get_array_len(index: int) -> int:
	return (_surfaces[index][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


func _surface_get_array_index_len(index: int) -> int:
	var indices: Variant = _surfaces[index][Mesh.ARRAY_INDEX]
	return (indices as PackedInt32Array).size() if indices != null else 0


func _surface_get_material(_index: int) -> Material:
	return null
