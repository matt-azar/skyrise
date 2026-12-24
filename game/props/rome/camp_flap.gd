class_name RomeCampFlap
extends Prop
## The door of Brutus's tent: two curtains, tied back or let down. They only stop
## the light, and the generals' voices.

const DOOR := Vector3(0, 1.1, 0.02)

var shut := false

var _open: Array[MeshInstance3D] = []
var _down: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _voice: Voice
var _said := false


func _ready() -> void:
	for side: String in ["left", "right"]:
		_open.append(RomeCampKit.cloth(self, "flap_" + side, Vector3(0, 0, 0.02)))
		_down.append(RomeCampKit.cloth(self, "flap_%s_shut" % side, Vector3(0, 0, 0.02)))
		_open[-1].name = "Open" + side.capitalize()
	for x: float in [-0.86, 0.86]:
		_handles.append(handle("", Vector3(0.34, 1.0, 0.36), Vector3(x, 1.25, 0.02), _toggle))
	_voice = Voice.add_to(self, Vector3(0, 1.6, -0.5))
	remember()
	_show(false)


func _toggle(player: Player) -> void:
	_show(not shut)
	sound("rome_camp_flap", DOOR, -4.0, 0.95 if shut else 1.05)
	if shut and not _said and to_local(player.global_position).z < 0.0:
		_said = true
		_voice.speak("rome_camp_tent/conference")


func _show(now: bool) -> void:
	shut = now
	for i: int in 2:
		_open[i].visible = not now
		_down[i].visible = now
		_handles[i].prompt = "Tie back the door" if now else "Let down the door"


func capture() -> Dictionary:
	return {"shut": shut}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("shut", shut)))
