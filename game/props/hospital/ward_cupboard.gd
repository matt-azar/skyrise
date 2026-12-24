extends Prop
## The linen cupboard: two doors, folded things and the hot-water bottles.

const DOOR := Vector3(0.5, 1.72, 0.022)
const FRONT := 0.235

var is_open := false

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _bottle: Interactable
var _holding := ""


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * DOOR.x, 0.98, FRONT))
		part(HotelParts.shared("hospital_ward_cupboard_door", func() -> Array:
			return [HotelParts.box(DOOR.x - 0.006, DOOR.y, DOOR.z, 0, -DOOR.y / 2.0, 0, "#ece9de r0.22", 0.006), HotelParts.box(DOOR.x - 0.1, DOOR.y - 0.12, 0.006, 0, -DOOR.y / 2.0 + 0.06, DOOR.z / 2.0, "#e4dfd0 r0.25", 0.003)]),
			Vector3(-side * DOOR.x / 2.0, 0, 0), hinge)
		rounded(Vector3(0.018, 0.14, 0.024), 0.007, Vector3(-side * (DOOR.x - 0.05), 0.02, 0.026), "#b9bcbc r0.28 m0.85", hinge)
		_doors.append(hinge)
		_handles.append(handle("", Vector3(DOOR.x - 0.02, DOOR.y, 0.05), Vector3(-side * DOOR.x / 2.0, 0, 0), func(_player: Player) -> void: _swing(not is_open), hinge))
	words("LINEN", 0.055, Vector3(0.25, 0.62, 0.016), Color("17307f"), "sign", _doors[0])
	_bottle = handle("Take a hot-water bottle", Vector3(0.42, 0.26, 0.3), Vector3(-0.24, 1.0, 0.02), func(player: Player) -> void:
		sound("hotel_sheets", Vector3(0, 1, 0), -16.0, 1.3)
		if _holding == "ward_bottle":
			Hands.of(player).discard()
			return
		Hands.of(player).take(HospitalWardBed.make_bottle(false))
		Captions.say(self, "Empty. The hot tap is over by the other wall.", 3.0))
	handle("Straighten the blankets", Vector3(0.9, 0.3, 0.3), Vector3(0, 0.62, 0.02), func(_player: Player) -> void:
		sound("hotel_sheets", Vector3(0, 0.6, 0), -12.0)
		Captions.say(self, "They were straight. Now they are straight and somebody has looked at them."))
	Blocks.light_from_probes(self)
	_swing(false, true)
	FloorManager.when_complete(func() -> void:
		var ward := HospitalWard.of(self)
		if ward != null:
			ward.carrying.connect(func(id: String) -> void:
				_holding = id
				_bottle.prompt = "Put back the hot-water bottle" if id == "ward_bottle" else "Take a hot-water bottle"))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	for i: int in 2:
		_handles[i].prompt = "Close the cupboard" if now else "Open the linen cupboard"
		var turn := deg_to_rad(112.0) * (-1.0 if i == 0 else 1.0) if now else 0.0
		if instant:
			_doors[i].rotation.y = turn
		else:
			create_tween().tween_property(_doors[i], ^"rotation:y", turn, 0.6 + i * 0.08).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("cupboard_open" if now else "cupboard_close", Vector3(0, 1, 0.2), -10.0, 0.9)
