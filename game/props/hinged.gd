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
	if ("wood" in material or "walnut" in material or "oak" in material) and door.x > 0.28 and door.y > 0.28:
		# A raised field, as a joiner leaves on a wooden door.
		rounded(Vector3(door.x - 0.12, door.y - 0.12, 0.012), 0.005, middle + Vector3(0, 0, door.z / 2.0), material, _hinge)
	if drops:
		rounded(Vector3(door.x * 0.7, 0.02, 0.025), 0.008, middle + Vector3(0, door.y * 0.38, door.z / 2.0 + 0.02), "chrome", _hinge)
		for x: float in [-0.31, 0.31]:
			rounded(Vector3(0.022, 0.03, 0.028), 0.006, middle + Vector3(x * door.x, door.y * 0.38, door.z / 2.0 + 0.01), "chrome", _hinge)
		if "oven" in title and door.x > 0.4 and door.y > 0.3:
			_oven_window(middle + Vector3(0, -door.y * 0.08, door.z / 2.0))
	else:
		_pull(minf(door.y * 0.35, 0.3), middle + Vector3(-side * (door.x / 2.0 - 0.045), 0, door.z / 2.0))
	_handle = handle("", door + Vector3(0, 0, 0.05), middle, func(_player: Player) -> void: _swing(not is_open), _hinge)
	_swing(false, true)


## A dark window in a bright frame, so an oven door reads as one.
func _oven_window(face: Vector3) -> void:
	var wide := door.x * 0.62
	var high := door.y * 0.42
	rounded(Vector3(wide, high, 0.004), 0.002, face, "#050505 r0.05", _hinge)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(wide + 0.024, 0.012, 0.01), 0.004, face + Vector3(0, side * (high / 2.0 + 0.006), 0), "chrome", _hinge)
		rounded(Vector3(0.012, high, 0.01), 0.004, face + Vector3(side * (wide / 2.0 + 0.006), 0, 0), "chrome", _hinge)


## A round bar that stands off the door on two posts, each with a collar against the wood.
func _pull(long: float, foot: Vector3) -> void:
	var chrome := Blocks.material("chrome")
	var half := long / 2.0
	var bow := minf(0.014, half * 0.4)
	part(Shapes.tube(PackedVector3Array([Vector3(0, -half, 0), Vector3(0, -half, 0.022), Vector3(0, -half + bow, 0.032), Vector3(0, half - bow, 0.032), Vector3(0, half, 0.022), Vector3(0, half, 0)]), 0.006, chrome, 8), foot, _hinge)
	for end: float in [-half, half]:
		part(Shapes.tube(PackedVector3Array([Vector3(0, end, 0), Vector3(0, end, 0.005)]), 0.011, chrome, 10), foot, _hinge)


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
