extends Node3D
## One plant from PenthouseGreens. Outdoors it moves with the wind.

@export var kind := "ball"
@export var seed_number := 1
@export var wind := 1.0
## How far away a wall is on each side, in meters, or 0 for open space. Leaves
## that would go through it are pressed flat instead.
@export var north := 0.0
@export var south := 0.0
@export var west := 0.0


func prepare() -> void: # See FloorManager._read.
	PenthouseGreens.grow(kind, seed_number, wind)


func _ready() -> void:
	var plant := MeshInstance3D.new()
	plant.mesh = PenthouseGreens.grow(kind, seed_number, wind)
	if north + south + west > 0.0:
		plant.mesh = _pressed(plant.mesh)
	plant.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Too small to see from the far end, but whole across a room.
	plant.visibility_range_end = 45.0
	add_child(plant)


func _pressed(grown: Mesh) -> ArrayMesh:
	var arrays := Shapes.arrays_of(grown)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var low := Vector2(-west if west > 0.0 else -INF, -north if north > 0.0 else -INF) / scale.x
	var high := south / scale.x if south > 0.0 else INF
	for i: int in points.size():
		points[i].x = maxf(points[i].x, low.x)
		points[i].z = clampf(points[i].z, low.y, high)
	arrays[Mesh.ARRAY_VERTEX] = points
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0, grown.surface_get_material(0))
	return result
