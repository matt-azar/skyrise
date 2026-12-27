extends Prop
## Something with a sculpted door that swings: a locker, the drying oven, the vacuum chamber.

@export var file := "locker"
## Where the door hangs. Its left edge, unless the angle is positive.
@export var hinge := Vector3(-0.283, 1.01, 0.25)
## Whether the door's model starts at its hinge. Otherwise it is where it belongs when shut.
@export var from_hinge := false
@export var angle := -105.0
@export var title := "the locker"
## Where a stone lies inside, and how big it is.
@export var stone_at := Vector3.ZERO
@export var stone_size := 0.0

var is_open := false

var _hinge: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_hinge = pivot(hinge)
	var mesh := MoonLabParts.of(file, "Door")
	var at := Vector3.ZERO if from_hinge else -hinge
	part(mesh, at, _hinge)
	var bounds := mesh.get_aabb()
	_handle = handle("", bounds.size + Vector3(0, 0, 0.03), at + bounds.get_center(), func(_player: Player) -> void: _swing(not is_open), _hinge)
	_swing(false, true)
	if stone_size > 0.0:
		FloorManager.when_complete(_lay_stone)


func _lay_stone() -> void:
	var rocks := MoonLabRocks.of(self)
	if rocks == null:
		return
	var stone := rocks.stone(1, stone_size)
	stone.position = stone_at
	stone.rotation.y = 0.7
	add_child(stone)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = ("Close " if now else "Open ") + title
	var turn := deg_to_rad(angle) if now else 0.0
	if instant:
		_hinge.rotation.y = turn
		return
	sound("door_open" if now else "door_close", hinge, -14.0, 1.3)
	create_tween().tween_property(_hinge, ^"rotation:y", turn, 0.5 if file != "chamber" else 0.9).set_trans(Tween.TRANS_SINE)
