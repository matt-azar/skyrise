extends Prop
## A low cabinet full of records behind two doors. One record in it has no name.

const WIDTH := 0.76

## Has the unlabeled record at the end of its row.
@export var secret := false

var open: Array = [false, false]
var has_record := true

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _record: Node3D
var _pick: Interactable


func _ready() -> void:
	remember()
	if secret:
		add_to_group(PenthouseRecords.CABINET)
		_record = pivot(Vector3(0.1, 0.27, 0.13))
		_record.rotation = Vector3(deg_to_rad(82), deg_to_rad(14), 0)
		_record.add_child(PenthouseRecords.sleeve("the_room"))
		_pick = handle("Take the record with no name", Vector3(0.3, 0.3, 0.08), Vector3(0.1, 0.27, 0.15), _take)
	for side: int in 2:
		var out := -1.0 if side == 0 else 1.0
		var hinge := pivot(Vector3(out * (WIDTH + 0.005), 0.335, 0.222))
		_doors.append(hinge)
		var middle := Vector3(-out * WIDTH / 2.0, 0, 0)
		rounded(Vector3(WIDTH - 0.008, 0.525, 0.022), 0.005, middle, "pent_walnut", hinge)
		for i: int in 3: # Three nested brass steps, half on each door.
			var wide := 0.6 - i * 0.18
			var high := 0.4 - i * 0.11
			var edge := -out * (WIDTH - 0.012)
			box(Vector3(wide, 0.005, 0.004), Vector3(edge + out * wide / 2.0, high / 2.0, 0.012), "pent_brass", hinge)
			box(Vector3(wide, 0.005, 0.004), Vector3(edge + out * wide / 2.0, -high / 2.0, 0.012), "pent_brass", hinge)
			box(Vector3(0.005, high, 0.004), Vector3(edge + out * wide, 0, 0.012), "pent_brass", hinge)
		rounded(Vector3(0.016, 0.15, 0.028), 0.006, Vector3(-out * (WIDTH - 0.04), 0, 0.024), "pent_brass", hinge)
		_handles.append(handle("", Vector3(WIDTH, 0.5, 0.07), middle + Vector3(0, 0, 0.01), func(_player: Player) -> void:
			_swing(side, not bool(open[side])), hinge))
	_show()


func capture() -> Variant:
	return {"open": open, "record": has_record}


func restore(state: Variant) -> void:
	open = [bool(state.open[0]), bool(state.open[1])]
	has_record = state.record
	_show()


## Called when nobody knows where the record went.
func get_back() -> void:
	has_record = true
	_show()


func _process(_delta: float) -> void:
	if secret and Engine.get_process_frames() % 8 == 0 and PenthouseRecords.is_near(self):
		_describe()


func _describe() -> void:
	if not secret:
		return
	var carried := PenthouseRecords.carried(self) if is_inside_tree() else ""
	_record.visible = has_record
	_pick.enabled = bool(open[1]) and (has_record or carried == "the_room")
	_pick.prompt = "Take the record with no name" if has_record else "Put it back"


func _take(player: Player) -> void:
	if not has_record:
		Hands.of(player).discard()
	else:
		Hands.of(player).take(PenthouseRecords.held("the_room"))
	has_record = not has_record
	sound("page", Vector3(0.1, 0.3, 0.2), -10.0, 0.7)
	_describe()


func _swing(side: int, now: bool) -> void:
	open[side] = now
	_handles[side].prompt = "Close the door" if now else "Open the door"
	sound("door_open" if now else "door_close", _doors[side].position, -16.0, 1.5)
	create_tween().tween_property(_doors[side], "rotation:y", _angle(side), 0.5).set_trans(Tween.TRANS_SINE)
	_describe()


func _angle(side: int) -> float:
	return deg_to_rad(108.0) * (-1.0 if side == 0 else 1.0) if bool(open[side]) else 0.0


func _show() -> void:
	for side: int in 2:
		_doors[side].rotation.y = _angle(side)
		_handles[side].prompt = "Close the door" if open[side] else "Open the door"
	_describe()
