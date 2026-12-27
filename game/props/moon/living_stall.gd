extends Prop
## The door of the toilet stall. The origin is on the floor in the middle of the doorway, and it opens toward +Z.

var _open := false
var _hinge: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-0.4925, 0.99, 0))
	part(MoonLivingKit.piece("stall_door", "leaf"), Vector3.ZERO, _hinge)
	_use = handle("Open the door", Vector3(0.97, 1.88, 0.06), Vector3(0.4925, 0, 0), func(_player: Player) -> void:
		sound("cupboard_close" if _open else "cupboard_open", Vector3(0, 1, 0), -7.0, 0.7)
		_turn(not _open), _hinge)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	_turn(bool(state), true)


func _turn(now: bool, at_once := false) -> void:
	_open = now
	_use.prompt = "Close the door" if now else "Open the door"
	if at_once:
		_hinge.rotation.y = -1.62 if now else 0.0
	else:
		MoonLivingKit.swing(_hinge, "y", -1.62 if now else 0.0, 0.7)
