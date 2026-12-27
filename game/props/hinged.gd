extends Prop
## A cupboard, fridge or locker whose door swings open. The still parts are the
## prop's boxes. The door is made here, hinged on its left unless `right`.

@export var door := Vector3(0.6, 0.8, 0.03)
@export var at := Vector3(0, 0.5, 0.3)
@export var material := "#8a8c8e r0.4"
@export var right := false
@export var title := "door"
@export var angle := 105.0
## Swings down from its lower edge, like an oven.
@export var drops := false

var is_open := false

var _hinge: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var side := 1.0 if right else -1.0
	_hinge = pivot(at + (Vector3(0, -door.y / 2.0, 0) if drops else Vector3(side * door.x / 2.0, 0, 0)))
	var middle := Vector3(0, door.y / 2.0, 0) if drops else Vector3(-side * door.x / 2.0, 0, 0)
	rounded(door, minf(door.z * 0.3, 0.01), middle, material, _hinge)
	if drops:
		rounded(Vector3(door.x * 0.7, 0.02, 0.025), 0.008, middle + Vector3(0, door.y * 0.38, door.z / 2.0 + 0.02), "chrome", _hinge)
	else:
		rounded(Vector3(0.02, minf(door.y * 0.35, 0.3), 0.025), 0.008, middle + Vector3(-side * (door.x / 2.0 - 0.045), 0, door.z / 2.0 + 0.02), "chrome", _hinge)
	_handle = handle("", door + Vector3(0, 0, 0.05), middle, func(_player: Player) -> void: _swing(not is_open), _hinge)
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = ("Close " if now else "Open ") + title
	var turn := deg_to_rad(angle) if now else 0.0
	var axis := "rotation:x" if drops else "rotation:y"
	if not drops:
		turn *= 1.0 if right else -1.0
	if instant:
		_hinge.set_indexed(NodePath(axis), turn)
		return
	sound("door_open" if now else "door_close", at, -14.0, 1.3)
	create_tween().tween_property(_hinge, axis, turn, 0.45).set_trans(Tween.TRANS_SINE)


## A framed panel and two hinges on a door that swings sideways, for cupboards
## that would be a plain slab without them.
func dress_door(trim: String, inset := 0.05) -> void:
	var side := 1.0 if right else -1.0
	var middle := Vector3(-side * door.x / 2.0, 0, door.z / 2.0 + 0.004)
	var wide := door.x - inset * 2.0
	var high := door.y - inset * 2.0
	for y: float in [-high / 2.0, high / 2.0]:
		rounded(Vector3(wide + 0.016, 0.016, 0.01), 0.004, middle + Vector3(0, y, 0), trim, _hinge)
	for x: float in [-wide / 2.0, wide / 2.0]:
		rounded(Vector3(0.016, high - 0.016, 0.01), 0.004, middle + Vector3(x, 0, 0), trim, _hinge)
	for y: float in [-0.34, 0.34]:
		cylinder(0.008, 0.07, Vector3(-side * 0.004, door.y * y, door.z / 2.0), "chrome", _hinge)
