extends HauntedLabBones
## The teaching skeleton, in his glass case. The door opens and he shakes hands. He is
## built like his colleague in the Merrow House, and after a lecture he, too, nods off.

const SAYINGS := ["A firm grip. He was a tailor.", "He holds on a moment longer than is usual.", "A tag at his wrist: MR. AMOS LIGHT. LENT BY HIMSELF, 1889."]
const DOOR := Vector3(0.72, 1.92, 0.024)

var is_open := false

var _hinge: Node3D
var _latch: Interactable
var _hand_of: Interactable


func _ready() -> void:
	remember()
	_build()
	for node: Node in get_children(): # Smaller than the case, and standing on its floor.
		if node is Node3D and not (node is CollisionObject3D or node is CollisionShape3D) and node.name != &"Model":
			(node as Node3D).position.y += 0.17
	_hat.hide()
	_hinge = pivot(Vector3(-DOOR.x / 2.0, 1.13, 0.318))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.04, DOOR.y, 0.024), Vector3(DOOR.x / 2.0 + side * (DOOR.x / 2.0 - 0.02), 0, 0), "hospital_oak", _hinge)
		box(Vector3(DOOR.x, 0.04, 0.024), Vector3(DOOR.x / 2.0, side * (DOOR.y / 2.0 - 0.02), 0), "hospital_oak", _hinge)
	box(Vector3(DOOR.x - 0.07, DOOR.y - 0.07, 0.004), Vector3(DOOR.x / 2.0, 0, 0), "glass", _hinge)
	ball(0.013, Vector3(DOOR.x - 0.02, 0, 0.022), "#b58a3e r0.25 m0.9", _hinge)
	_latch = handle("", Vector3(0.14, 0.5, 0.1), Vector3(DOOR.x - 0.05, 0, 0.02), func(_by: Player) -> void: _swing(not is_open), _hinge)
	_hand_of = handle("Shake hands", Vector3(0.24, 0.34, 0.3), Vector3(-0.24, 0.95, 0.1), _greet)
	var plate := words("MR. LIGHT", 0.032, Vector3(0, 0.08, 0.3365), Color("2a1c08"), "serif_bold")
	plate.visibility_range_end = 6.0
	_now.assign((POSES.values()[0] as Array).map(func(value: int) -> float: return float(value)))
	_apply(_now)
	_swing(false, true)
	FloorManager.when_complete(func() -> void:
		var house := HospitalTheater.of(self)
		var hospital := Hospital.of(self)
		if house != null and hospital != null:
			house.lecture_changed.connect(func() -> void:
				if house.step == "asleep":
					hospital.when_unseen(self, Vector3(0, 1.6, 0), _nod_off)
				elif house.step == "" and _now[1] > 20.0:
					hospital.when_unseen(self, Vector3(0, 1.6, 0), func() -> void: _apply(POSES.values()[0]))))


func _nod_off() -> void:
	var asleep: Array = (POSES.values()[0] as Array).duplicate()
	asleep[0] = 14
	asleep[1] = 32
	_apply(asleep)


func _greet(by: Player) -> void:
	_shake(by)
	Captions.say(self, SAYINGS[randi() % SAYINGS.size()])


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_latch.prompt = "Close the case" if now else "Open the case"
	_hand_of.collision_layer = Interactable.LAYER if now else 0
	var turn := -1.75 if now else 0.0
	if instant:
		_hinge.rotation.y = turn
		return
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 1.3, 0.3), -14.0, 1.1)
	create_tween().tween_property(_hinge, ^"rotation:y", turn, 0.7).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
