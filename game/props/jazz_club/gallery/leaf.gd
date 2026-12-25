class_name LullGalleryLeaf
extends Node3D
## A door leaf for a stall or a booth. It turns freely through the player, and is
## solid only once it is still and nobody stands in it.

signal moved(open: bool)

var is_open := false
var size := Vector3.ONE

var _body: StaticBody3D
var _shape: CollisionShape3D
var _turned := 0.0
var _tween: Tween


## `size` stretches from the hinge along +X (or -X if it is negative).
func set_up(leaf: Vector3, open_turn: float) -> void:
	size = leaf
	_turned = open_turn
	_body = StaticBody3D.new()
	add_child(_body)
	_shape = CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = leaf.abs()
	_shape.shape = solid
	_shape.position = Vector3(leaf.x / 2.0, leaf.y / 2.0, 0)
	_body.add_child(_shape)


func swing(open: bool, instant := false, seconds := 0.5) -> void:
	is_open = open
	if _tween != null:
		_tween.kill()
	_shape.disabled = true
	if instant:
		rotation.y = _turned if open else 0.0
		_settle()
	else:
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_tween.tween_property(self, ^"rotation:y", _turned if open else 0.0, seconds)
		_tween.tween_callback(_settle)
	moved.emit(open)


func _settle() -> void:
	while is_inside_tree() and _is_blocked():
		await get_tree().create_timer(0.2, false).timeout
		if _tween != null and _tween.is_running():
			return
	if is_instance_valid(_shape):
		_shape.disabled = false


func _is_blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _shape.to_local(player.global_position)
	return absf(at.x) < absf(size.x) / 2.0 + 0.34 and absf(at.z) < 0.4 and absf(at.y) < 2.4
