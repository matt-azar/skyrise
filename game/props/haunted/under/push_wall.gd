class_name HauntedPushWall
extends Prop
## A wall hung on a counterweight. Lean on it, and it sinks into the floor.

const SIZE := Vector3(0.34, 2.3, 1.81)
const DEEP := 2.33

var is_open := false

var _slab: StaticBody3D
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	_slab = StaticBody3D.new()
	add_child(_slab)
	Blocks.add_shape(_slab, "Shape", SIZE, Vector3(0, SIZE.y / 2.0, 0))
	box(SIZE, Vector3(0, SIZE.y / 2.0, 0), "haunted_under_rubble", _slab)
	for side: float in [-1.0, 1.0]:
		for i: int in 5: # Finger marks from the last person.
			box(Vector3(0.004, 0.16, 0.014), Vector3(side * (SIZE.x / 2.0 + 0.001), 1.15 + 0.02 * sin(i * 1.4), (i - 2) * 0.035), "#1a1512 r1", _slab)
		_handles.append(handle("Push the wall", Vector3(0.1, 1.5, 1.4), Vector3(side * (SIZE.x / 2.0 + 0.04), 1.2, 0), func(_by: Player) -> void: _sink(true)))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_sink(bool(state), true)


func _sink(now: bool, at_once := false) -> void:
	is_open = now
	for one: Interactable in _handles:
		one.enabled = not now
		one.collision_layer = 0 if now else Interactable.LAYER
	if at_once:
		_slab.position.y = -DEEP if now else 0.0
		return
	sound("haunted_under_sink", Vector3(0, 0.5, 0), -1.0)
	fact("haunted_push_wall")
	var down := create_tween()
	down.tween_interval(0.25)
	down.tween_property(_slab, ^"position:y", -DEEP, 2.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 8.0, 3.0)
