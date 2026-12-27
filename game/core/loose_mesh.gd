class_name LooseMesh
extends Mesh
## A mesh that never goes to the graphics card, for joining shapes into one with
## `SurfaceTool.append_from`. Godot reads an ordinary mesh back from the card for
## that, which stops everything until the card has caught up.
##
## Its corners are always numbered. `append_from` drops a shape without numbers if
## another one in the same surface has them, and only some of our shapes do.

var _surfaces: Array[Array] = []


## Takes the arrays of one surface of triangles.
static func of(arrays: Array) -> LooseMesh:
	var made := LooseMesh.new()
	made._surfaces.append(arrays)
	return made


func _get_surface_count() -> int:
	return _surfaces.size()


func _surface_get_arrays(index: int) -> Array:
	if _has_numbers(index):
		return _surfaces[index]
	var numbered := _surfaces[index].duplicate()
	numbered[Mesh.ARRAY_INDEX] = PackedInt32Array(range(_surface_get_array_len(index)))
	return numbered


func _surface_get_primitive_type(_index: int) -> int:
	return Mesh.PRIMITIVE_TRIANGLES


func _surface_get_array_len(index: int) -> int:
	return (_surfaces[index][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


func _surface_get_array_index_len(index: int) -> int:
	if _has_numbers(index):
		return (_surfaces[index][Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	return _surface_get_array_len(index)


func _has_numbers(index: int) -> bool:
	var numbers: Variant = _surfaces[index][Mesh.ARRAY_INDEX]
	return numbers != null and not (numbers as PackedInt32Array).is_empty()


func _surface_get_material(_index: int) -> Material:
	return null
