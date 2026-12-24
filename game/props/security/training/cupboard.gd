extends Prop
## The classroom's supply cupboard, behind two doors.

const DOOR := Vector3(0.535, 1.8, 0.022)

var is_open := false

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _look: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.545, 0.97, 0.222))
		var middle := Vector3(-side * DOOR.x / 2.0, 0, 0)
		rounded(DOOR, 0.004, middle, "#7a4e2e r0.45", hinge)
		rounded(Vector3(0.38, 1.5, 0.008), 0.003, middle + Vector3(0, 0, 0.012), "#8a6038 r0.45", hinge)
		ball(0.016, middle + Vector3(-side * 0.225, -0.05, 0.03), "brass", hinge)
		_doors.append(hinge)
		_handles.append(handle("", DOOR + Vector3(0, 0, 0.04), middle, func(_player: Player) -> void:
			is_open = not is_open
			sound("security_training_lid", Vector3(0, 1, 0.2), -8.0, 0.8)
			_show(0.45), hinge))
	_look = handle("Look inside", Vector3(1.0, 1.7, 0.2), Vector3(0, 0.98, -0.05), func(_player: Player) -> void:
		Captions.say(self, ["Chalk, forms, a spare moon and the attendance registers. They go back further than the building.",
				"Form 9: Request To Look At Camera 9. The whole pad is unused.", "A box marked CHAIRS, MISSING. It is much too small."].pick_random()))
	_show()


func _show(seconds := 0.0) -> void:
	_look.enabled = is_open
	for i: int in 2:
		_handles[i].prompt = "Shut the cupboard" if is_open else "Open the cupboard"
		var turn := (0.0 if not is_open else 1.75) * (-1.0 if i == 0 else 1.0)
		if seconds > 0.0:
			create_tween().tween_property(_doors[i], "rotation:y", turn, seconds).set_trans(Tween.TRANS_SINE)
		else:
			_doors[i].rotation.y = turn


func capture() -> bool:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show()
