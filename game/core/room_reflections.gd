class_name RoomReflections
## Keeps the rooms' reflections cheap. Godot draws each one when its room first comes
## into view, all six sides in one frame and with nothing hidden behind walls or
## floors. That held up the frame for tens of milliseconds.
##
## So a reflection sees only its own storey, and nothing too small to make out in it.

## How far a reflection sees past its room, in meters, and how plain things are in it.
const REACH := 14.0
const PLAINNESS := 6.0
## Things smaller than this are left out, in meters.
const SMALLEST := 0.25
## One render layer for each storey, from this bit up. Cameras stop at 20 layers, so
## only reflections notice these.
const FIRST_BIT := 20
const MOST_STOREYS := 12
const CITY := 1 << 1 ## The layer the city is on.
## A storey starts this far under its floor, so the slab belongs to it.
const SLAB := 0.1


## How high each storey of a floor starts, in the world.
static func heights(floor_id: String, bottom: float) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for storey: int in mini(Building.storeys(floor_id).size(), MOST_STOREYS):
		found.append(bottom + Building.lift(floor_id, storey) - SLAB)
	return found


## Marks everything in a piece of the floor with the storeys it is on.
static func mark(piece: Node, storeys: PackedFloat32Array) -> void:
	_mark(piece as VisualInstance3D, storeys)
	for node: Node in piece.find_children("*", "VisualInstance3D", true, false):
		_mark(node as VisualInstance3D, storeys)


static func lighten(reflection: ReflectionProbe, storeys: PackedFloat32Array) -> void:
	reflection.max_distance = minf(reflection.max_distance, maxf(reflection.size.length() * 0.5 + 1.0, REACH))
	reflection.mesh_lod_threshold = PLAINNESS
	# A little less than the room, whose walls run into the slabs above and below.
	var middle := reflection.global_position.y
	var half := maxf(reflection.size.y * 0.5 - 0.5, 0.1)
	reflection.cull_mask = CITY | _layers(middle - half, middle + half, storeys)


static func _mark(thing: VisualInstance3D, storeys: PackedFloat32Array) -> void:
	# Whatever is on a layer of its own is hidden from most things on purpose.
	if thing == null or thing.layers & 1 == 0:
		return
	var box := thing.global_transform * thing.get_aabb()
	if thing is Light3D or box.get_longest_axis_size() >= SMALLEST:
		thing.layers |= _layers(box.position.y + 0.02, box.end.y - 0.02, storeys)


static func _layers(low: float, high: float, storeys: PackedFloat32Array) -> int:
	var layers := 0
	for i: int in storeys.size():
		var is_under := i > 0 and high < storeys[i]
		var is_over := i + 1 < storeys.size() and low >= storeys[i + 1]
		if not is_under and not is_over:
			layers |= 1 << (FIRST_BIT + i)
	return layers
