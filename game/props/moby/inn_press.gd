extends Prop
## The linen press, with a sheet to every bed and one tablecloth, which is spoken for.

var is_open := false

var _doors: Array[Node3D] = []
var _handle: Interactable
var _looks := 0


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.545, 0.1, 0.262))
		part(HotelParts.shared("moby_inn_press_door", func() -> Array:
			return [HotelParts.box(0.54, 1.88, 0.022, 0, 0, 0, "moby_beam_loose"), HotelParts.box(0.36, 0.72, 0.012, 0, 0.12, 0.014, "#5a402a r0.6", 0.005), HotelParts.box(0.36, 0.78, 0.012, 0, 0.98, 0.014, "#5a402a r0.6", 0.005)]), Vector3(-side * 0.271, 0, 0), hinge)
		ball(0.017, Vector3(-side * 0.50, 0.95, 0.028), MobyInnParts.BRASS, hinge)
		_doors.append(hinge)
	_handle = handle("", Vector3(1.1, 1.9, 0.08), Vector3(0, 1.05, 0.29), func(_player: Player) -> void:
		_swing(not is_open)
		sound("creak", Vector3(0, 1.2, 0.3), -10.0, 0.9)
		if is_open:
			_looks += 1
			Captions.say(self, "“I’m sorry I can’t spare ye a tablecloth for a mattress.” There it is, the one tablecloth. It is a good one." if _looks % 2 == 1 else "Sheets, blankets, a warming pan. No feather beds. He was honest about that."))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the linen press" if now else "Open the linen press"
	for i: int in 2:
		var turn := (-1.75 if i == 0 else 1.75) if now else 0.0
		if instant:
			_doors[i].rotation.y = turn
		else:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_doors[i], "rotation:y", turn, 0.9)
