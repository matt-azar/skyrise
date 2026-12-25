class_name HauntedFrontRocker
extends Prop
## The rocking chair on the porch. It rocks while somebody sits in it.

var _model: Node3D
var _seat: Seat
var _size := 0.0
var _phase := 0.0
var _was := 0.0


func _ready() -> void:
	_model = find_child("*Rockingchair*", true, false) as Node3D
	_seat = find_children("*", "Seat", true, false)[0] as Seat


func _process(delta: float) -> void:
	if _model == null:
		return
	var wanted := 0.11 if _seat.sitter != null else 0.0
	_size = move_toward(_size, wanted, delta * 0.06)
	if _size <= 0.001:
		return
	_phase += delta * 2.5
	var turn := sin(_phase) * _size
	_model.rotation.x = turn
	_model.position = Vector3(0, absf(turn) * 0.02, turn * 0.36)
	if signf(turn) != signf(_was) and _size > 0.03:
		sound("haunted_front_creak", Vector3(0, 0.1, 0), -24.0, 1.5 if turn > 0.0 else 1.35)
	_was = turn
