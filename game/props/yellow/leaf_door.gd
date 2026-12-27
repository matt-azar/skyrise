class_name YellowDoor
extends YellowProp
## A door in the floor's own paint. Origin at the middle of its opening, facing +Z.

const THICK := 0.045
const SECONDS := 0.8

@export var width := 0.9
@export var height := 2.05
## Only opens from behind (-Z), and shuts itself again out of sight.
@export var one_way := false

var is_open := false

var _hinge: AnimatableBody3D
var _front: Interactable
var _back: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var frame := piece("doors/frame_90" if width < 0.92 else "doors/frame_95")
	if width >= 0.92: # Its inner faces would lie in those of the opening, and flicker.
		frame.scale = Vector3(1.0 - 0.003 / width, 1.0 - 0.0015 / height, 1.0)
	_hinge = make_leaf(Vector3(-width / 2.0, 0, 0.02 if one_way else 0.075), "yellow_oak")
	_back = handle("Open door", Vector3(width, height, 0.05), Vector3(width / 2.0, height / 2.0, -0.045), use_door, _hinge)
	if not one_way:
		_front = handle("Open door", Vector3(width, height, 0.05), Vector3(width / 2.0, height / 2.0, 0.045), use_door, _hinge)
	every(2.5, _shut_unseen)


func make_leaf(at: Vector3, material: String) -> AnimatableBody3D:
	var leaf := AnimatableBody3D.new()
	leaf.sync_to_physics = false
	leaf.position = at
	add_child(leaf)
	var size := Vector3(width - 0.008, height - 0.012, THICK)
	var middle := Vector3(width / 2.0, height / 2.0 + 0.004, 0)
	Blocks.add_shape(leaf, "Leaf", size, middle)
	part(Blocks.rounded_mesh(size, 0.003, material), middle, leaf)
	piece("doors/latch", Vector3(width - 0.0042, 1.0, 0), leaf)
	for high: float in [0.25, height / 2.0, height - 0.22]: # On the side that it opens to.
		piece("doors/hinge", Vector3(0.0, high, THICK / 2.0 + 0.0065), leaf)
	for side: float in ([-1.0] if one_way else [-1.0, 1.0]):
		var knob := piece("doors/knob", Vector3(width - 0.07, 1.0, side * THICK / 2.0), leaf)
		knob.rotation.y = PI if side < 0.0 else 0.0
	return leaf


func use_door(_by: Player) -> void:
	swing(not is_open)


func swing(opening: bool, instant := false) -> void:
	is_open = opening
	for side: Interactable in [_front, _back]:
		if side != null:
			side.prompt = "Close door" if opening else "Open door"
	if _tween != null:
		_tween.kill()
	_hinge.collision_layer = 0
	# Away from the wall it opens on, or out of the room.
	var angle := (-1.75 if not one_way else -1.6) if opening else 0.0
	if instant:
		_hinge.rotation.y = angle
		_settle()
		return
	sound("door_open" if opening else "door_close", Vector3.UP, -9.0, 0.92)
	_tween = create_tween()
	_tween.tween_property(_hinge, "rotation:y", angle, SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_settle)


## Solid again once nobody stands in its way.
func _settle() -> void:
	while is_inside_tree() and _is_blocked():
		await get_tree().create_timer(0.2, false, true).timeout
		if _tween != null and _tween.is_running():
			return
	_hinge.collision_layer = 1


func _is_blocked() -> bool:
	var walker := yellow().player() if yellow() != null else null
	if walker == null:
		return false
	var at := _hinge.to_local(walker.global_position)
	return absf(at.z) < 0.4 and at.x > -0.4 and at.x < width + 0.4


func _shut_unseen() -> void:
	if one_way and is_open and player_distance() > 2.2 and is_unseen(Vector3(0, 0.3, 0)) and is_unseen(Vector3(0, 1.8, 0)) \
			and is_unseen(Vector3(-0.4, 1.0, 0.8)) and is_unseen(Vector3(0.4, 1.0, 0)):
		swing(false, true)


func capture() -> Variant:
	return is_open and not one_way


func restore(state: Variant) -> void:
	swing(bool(state), true)
