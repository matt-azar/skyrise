@tool
class_name Door
extends Node3D
## A hinged door that fills an opening in a wall. Its origin is the centre of
## the opening at floor level and it faces +Z.

const THICKNESS := 0.045
const OPEN_ANGLE := deg_to_rad(95.0)
const SECONDS := 0.7
const JAMB := 0.035 ## How thick the frame of a door with a model is.
const MODEL_GAP := 0.003 ## Between that frame and its leaf.

@export var width := 0.95
@export var height := 2.1
@export var material := "wood"
## A finished door instead of the plain one, from the opening's "style" in the
## floor's data. Its "Leaf" starts at the hinge and its "Frame" stands in the
## middle of the opening. Both are stretched to fit.
@export var model: PackedScene

var is_open := false
var opens_with := "door_open" ## Its sounds.
var closes_with := "door_close"
var has_handles := true
var _hinge: AnimatableBody3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position.x = -width / 2.0 + _jamb()
	add_child(_hinge)
	var size := Vector3(width - 0.01 - 2.0 * _jamb(), height - 0.015 - _jamb(), THICKNESS)
	var middle := Vector3(width / 2.0 - _jamb(), (height - _jamb()) / 2.0, 0)
	if model != null:
		_wear_model()
		Blocks.add_shape(_hinge, "LeafShape", size, middle)
	else:
		Blocks.add_box(_hinge, "Leaf", size, middle, material)
	for side: float in ([-1.0, 1.0] if has_handles and model == null else []):
		Blocks.add_mesh(_hinge, "Handle", Blocks.box_mesh(Vector3(0.13, 0.02, 0.03), "metal"),
				Vector3(width - 0.12, 1.02, side * 0.05))
	Blocks.light_from_probes(self)
	if Engine.is_editor_hint():
		return
	add_to_group(FloorManager.PERSIST)
	_handle = Interactable.new()
	_hinge.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", size + Vector3(0, 0, 0.03), middle)
	_handle.used.connect(_on_used)
	_show()


## How far a frame reaches into the opening.
func _jamb() -> float:
	return JAMB if model != null else 0.0


## Puts the model's leaf on the hinge and its frame around the opening.
func _wear_model() -> void:
	var made := model.instantiate()
	var leaf := made.get_node(^"Leaf") as MeshInstance3D
	var frame := made.get_node(^"Frame") as MeshInstance3D
	var end := leaf.mesh.get_aabb().end # Tells what opening it was made for.
	var fit := Vector3(width / (end.x + 2.0 * JAMB + MODEL_GAP), height / (end.y + JAMB + MODEL_GAP), 1.0)
	for pair: Array in [[leaf, _hinge, Vector3((width - 2.0 * JAMB) / (end.x + MODEL_GAP), fit.y, 1.0)], [frame, self, fit]]:
		var piece := pair[0] as MeshInstance3D
		made.remove_child(piece)
		piece.owner = null
		(pair[1] as Node3D).add_child(piece)
		piece.scale = pair[2]
	made.free()


## Opens away from `from`, or toward +Z if it is not given. If something stands in
## the way there and the other side is free, it opens to that side.
func open(from: Variant = null, instant := false) -> void:
	var angle := -OPEN_ANGLE
	if from is Vector3 and to_local(from).z > 0.0:
		angle = OPEN_ANGLE
	if _hits_something(angle) and not _hits_something(-angle):
		angle = -angle
	_swing(true, angle, instant)


func close(instant := false) -> void:
	_swing(false, 0.0, instant)


func capture() -> Variant:
	return _hinge.rotation.y if is_open else 0.0


func restore(state: Variant) -> void:
	var angle := float(state)
	_swing(not is_zero_approx(angle), signf(angle) * OPEN_ANGLE, true)


## Whether the leaf would meet furniture or a wall on its way to an angle.
func _hits_something(angle: float) -> bool:
	if not is_inside_tree():
		return false
	var leaf := BoxShape3D.new()
	leaf.size = Vector3(width - 0.16 - 2.0 * _jamb(), height - 0.16, 0.03) # Clear of the frame and the floor.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = leaf
	query.collision_mask = 1
	query.exclude = [_hinge.get_rid()]
	var player := get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	if player != null: # The leaf passes through the player.
		query.exclude += [player.get_rid()]
	var hinge := global_transform.translated_local(Vector3(-width / 2.0 + _jamb(), 0, 0))
	for part: float in [0.2, 0.4, 0.6, 0.8, 1.0]:
		query.transform = hinge * Transform3D(Basis(Vector3.UP, angle * part), Vector3.ZERO)
		query.transform = query.transform.translated_local(Vector3(width / 2.0 - _jamb() + 0.02, height / 2.0 + 0.03, 0))
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return true
	return false


func _on_used(player: Player) -> void:
	if is_open:
		close()
		return
	if FloorManager.is_coming(self): # There is nothing behind it yet.
		await FloorManager.completed(self)
		if is_open:
			return
	open(player.global_position)


func _swing(opening: bool, angle: float, instant: bool) -> void:
	is_open = opening
	_show()
	if _tween != null:
		_tween.kill()
	# A moving door passes through the player instead of trapping them.
	_hinge.collision_layer = 0
	if instant:
		_hinge.rotation.y = angle
		_settle()
		return
	if opening:
		Sounds.play(self, opens_with, Vector3(0, 1, 0), -9.0)
	_tween = create_tween()
	_tween.tween_property(_hinge, "rotation:y", angle, SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if not opening:
		_tween.tween_callback(func() -> void: Sounds.play(self, closes_with, Vector3(0, 1, 0), -8.0))
	_tween.tween_callback(_settle)


## Becomes solid again once nobody is standing in it.
func _settle() -> void:
	while is_inside_tree() and _blocked():
		await get_tree().create_timer(0.2, false, true).timeout
		if _tween != null and _tween.is_running():
			return
	_hinge.collision_layer = 1


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return absf(at.z) < 0.36 and at.x > -0.36 and at.x < width + 0.36 and absf(at.y) < 2.0


func _show() -> void:
	if _handle != null:
		_handle.prompt = "Close door" if is_open else "Open door"
