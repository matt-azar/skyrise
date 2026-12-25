extends Prop
## A glazed oak cabinet in the small museum. The glass door opens, and each thing has a
## card. What is in it stands in the prop's data, and the words in data/hospital/theater.json.

@export var holds := "listening"
@export var title := "LISTENING"

const DOOR := Vector3(1.16, 1.32, 0.03)

var is_open := false

var _hinge: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-DOOR.x / 2.0, 1.34, 0.205))
	var middle := Vector3(DOOR.x / 2.0, 0, 0)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.055, DOOR.y, 0.028), middle + Vector3(side * (DOOR.x / 2.0 - 0.0275), 0, 0), "hospital_oak", _hinge)
		box(Vector3(DOOR.x - 0.11, 0.055, 0.028), middle + Vector3(0, side * (DOOR.y / 2.0 - 0.0275), 0), "hospital_oak", _hinge)
	box(Vector3(DOOR.x - 0.1, DOOR.y - 0.1, 0.004), middle, "glass", _hinge)
	ball(0.014, middle + Vector3(DOOR.x / 2.0 - 0.028, -0.05, 0.028), "#b58a3e r0.25 m0.9", _hinge)
	_handle = handle("", Vector3(0.14, 0.4, 0.1), middle + Vector3(DOOR.x / 2.0 - 0.05, -0.05, 0.03), func(_by: Player) -> void: _swing(not is_open), _hinge)
	var sign_plate := words(title, 0.05, Vector3(0, 2.075, 0.216), Color("e0ab45"), "serif_bold")
	sign_plate.visibility_range_end = 12.0
	for card: Dictionary in Building.read_json("res://data/hospital/theater.json").cases[holds]:
		var at := Vector3(card.at[0], card.at[1], 0.145)
		var slip := box(Vector3(0.2, 0.05, 0.003), at + Vector3(0, 0.024, 0), "#e8dfc6 r0.95")
		slip.rotation.x = -0.35
		var label := words(String(card.name), 0.021, at + Vector3(0, 0.0245, 0.0025), Color("2a2622"), "serif")
		label.rotation.x = -0.35
		label.visibility_range_end = 4.5
		var text := String(card.text)
		handle("Read about: " + String(card.name).to_lower(), Vector3(0.27, 0.3, 0.2), at + Vector3(0, 0.14, -0.06), func(_by: Player) -> void:
			sound("page", at, -22.0, 1.2)
			Captions.say(self, text))
	_swing(false, true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the cabinet" if now else "Open the cabinet"
	var turn := -1.9 if now else 0.0
	if instant:
		_hinge.rotation.y = turn
		return
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 1.3, 0.2), -14.0, 1.2)
	create_tween().tween_property(_hinge, ^"rotation:y", turn, 0.6).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
