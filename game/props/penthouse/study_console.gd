extends Prop
## A low cabinet with two doors. One side keeps wire for the recorder, and the
## other a bottle and two glasses.

const DOOR := Vector3(0.77, 0.44, 0.02)

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = [false, false]


func _ready() -> void:
	remember()
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var hinge := pivot(Vector3(side * 0.785, 0.47, 0.2))
		var middle := Vector3(-side * DOOR.x / 2.0, 0, 0)
		rounded(DOOR, 0.005, middle, "pent_walnut", hinge)
		for ring: int in 3: # Setbacks, drawn in brass.
			var size := Vector2(0.6 - ring * 0.12, 0.34 - ring * 0.08)
			box(Vector3(size.x, 0.004, 0.003), middle + Vector3(0, size.y / 2.0, 0.0105), "pent_brass", hinge)
			for edge: float in [-1.0, 1.0]:
				box(Vector3(0.004, size.y / 2.0 + 0.17, 0.003), middle + Vector3(edge * size.x / 2.0, size.y / 4.0 - 0.085, 0.0105), "pent_brass", hinge)
		rounded(Vector3(0.014, 0.12, 0.022), 0.005, middle + Vector3(-side * 0.35, 0, 0.02), "pent_brass", hinge)
		_doors.append(hinge)
		_handles.append(handle("Open the cabinet", DOOR + Vector3(0, 0, 0.04), middle, func(_player: Player) -> void: _swing(i, not _open[i]), hinge))


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in 2:
		_swing(i, bool(state[i]), true)


func _swing(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the cabinet" if now else "Open the cabinet"
	var turn := (-1.9 if i == 0 else 1.9) if now else 0.0
	if instant:
		_doors[i].rotation.y = turn
		return
	sound("door_open" if now else "door_close", _doors[i].position, -15.0, 1.5)
	create_tween().tween_property(_doors[i], "rotation:y", turn, 0.5).set_trans(Tween.TRANS_SINE)
