class_name SuburbBlankDoor
extends Prop
## A door at the end of a passage, where the other house has its way behind the
## sky. This one opens on boards.

var is_open := false

var _hinge: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.07, 2.1, 0.04), Vector3(side * 0.46, 1.05, 0.02), "#f3f0e7 r0.5")
	box(Vector3(0.99, 0.07, 0.04), Vector3(0, 2.085, 0.02), "#f3f0e7 r0.5")
	for i: int in 6:
		box(Vector3(0.136, 2.04, 0.006), Vector3((i - 2.5) * 0.14, 1.02, 0.003), ["#a98a63 r0.9", "#9c7e59 r0.9", "#b2946c r0.9"][i * 5 % 3])
	words("NOT THIS ONE", 0.1, Vector3(0, 1.45, 0.008), Color("#1d1d1f"), "sign")
	_hinge = pivot(Vector3(-0.42, 0, 0.03))
	rounded(Vector3(0.83, 2.03, 0.035), 0.006, Vector3(0.42, 1.02, 0), "#efebdf r0.45", _hinge)
	for side: float in [-1.0, 1.0]:
		ball(0.028, Vector3(0.75, 1.0, side * 0.05), "brass", _hinge)
	_handle = handle("", Vector3(0.84, 2.0, 0.08), Vector3(0.42, 1.0, 0), func(_player: Player) -> void: swing(not is_open), _hinge)
	swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	swing(bool(state), true)


func swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close door" if now else "Open door"
	var turn := deg_to_rad(-88.0) if now else 0.0
	if instant:
		_hinge.rotation.y = turn
		return
	sound("door_open" if now else "door_close", Vector3(0, 1, 0), -9.0)
	create_tween().tween_property(_hinge, ^"rotation:y", turn, 0.7).set_trans(Tween.TRANS_CUBIC)
