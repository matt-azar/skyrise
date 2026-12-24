extends Prop
## The bulk eraser and the rewinder, side by side. People mix them up once.

const ERASER := Vector3(-0.5, 1.03, -0.05)
const SPINDLE := Vector3(0.4, 0.955, -0.05)

var _tape: Dictionary = {}
var _turning := false
var _disc: Node3D
var _tray: Interactable
var _lamp: MeshInstance3D
var _whirr: AudioStreamPlayer3D
var _busy := false


func _ready() -> void:
	add_to_group(SecurityTapes.MACHINES)
	remember()
	words("BULK ERASER", 0.034, Vector3(-0.5, 0.925, 0.167), Color("7a2a22"), "sign")
	words("REWIND", 0.028, Vector3(0.4, 0.88, 0.167), Color("26241f"), "sign")
	_lamp = ball(0.016, Vector3(-0.29, 1.025, 0.1), "#3a1512 r0.4")
	handle("Use the bulk eraser", Vector3(0.52, 0.3, 0.44), Vector3(-0.5, 0.96, -0.02), _erase).name = "Eraser"
	_tray = handle("Rewind a tape", Vector3(0.66, 0.26, 0.44), Vector3(0.4, 0.94, -0.02), _use_tray)
	_tray.name = "Rewinder"
	_disc = pivot(SPINDLE)
	cylinder(0.016, 0.03, SPINDLE + Vector3(0, 0.012, 0), "chrome")
	_whirr = loop("loop_security_tapes_run", SPINDLE, -8.0)


func tape_inside() -> String:
	return String(_tape.get("tape", ""))


func _erase(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.of(player).item
	var id := SecurityTapes.id_of(held)
	sound("security_tapes_erase", ERASER, -4.0)
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff4a30 g3"))
	if id.is_empty():
		Captions.say(self, "The bench hums. For a moment every pen in the drawer points north.")
	else:
		held.data["erased"] = true
		held.data["at"] = 0.0
		Captions.say(self, "Eight hours, gone in one second." if not SecurityTapes.cameras(self, id).is_empty() else "It was blank before. It is heavier now.")
	await get_tree().create_timer(1.2, false).timeout
	_lamp.mesh.surface_set_material(0, Blocks.material("#3a1512 r0.4"))
	_busy = false


func _use_tray(player: Player) -> void:
	if _turning:
		return
	if not _tape.is_empty():
		var out := SecurityTapes.held(self, tape_inside(), _tape)
		_tape = {}
		_show()
		sound("security_tapes_eject", SPINDLE, -8.0)
		Hands.of(player).take(out)
		return
	var held := Hands.of(player).item
	if SecurityTapes.id_of(held).is_empty():
		Captions.say(self, "It wants a tape.")
		return
	_tape = SecurityTapes.state_of(held)
	Hands.of(player).discard()
	_show()
	sound("security_tapes_load", SPINDLE, -8.0)
	_rewind()


func _rewind() -> void:
	var long := 0.8 + float(_tape.get("at", 0.0)) / SecurityTapes.NIGHT * 4.0
	_turning = true
	_tray.enabled = false
	_whirr.pitch_scale = 1.8
	_whirr.play()
	var spin := create_tween().set_trans(Tween.TRANS_QUAD)
	spin.tween_property(_disc, "rotation:y", _disc.rotation.y + long * 22.0, long).set_ease(Tween.EASE_IN_OUT)
	await spin.finished
	_whirr.stop()
	_tape["at"] = 0.0
	_turning = false
	_tray.enabled = true
	sound("security_tapes_stop", SPINDLE, -10.0, 1.4)
	Captions.say(self, "Back to 10 in the evening. Nothing has happened yet.")


func _show() -> void:
	for old: Node in _disc.get_children():
		old.queue_free()
	_tray.prompt = "Rewind a tape" if _tape.is_empty() else "Take the tape"
	if _tape.is_empty():
		return
	cylinder(0.145, 0.006, Vector3(0, 0.003, 0), "#8d968f r0.3 m0.7", _disc)
	cylinder(0.12, 0.018, Vector3(0, 0.014, 0), "#3a2a20 r0.4", _disc)
	cylinder(0.145, 0.003, Vector3(0, 0.025, 0), "#8d968f r0.3 m0.7 a0.5", _disc)
	box(Vector3(0.09, 0.002, 0.05), Vector3(0.05, 0.028, 0), "#e8e2cc r0.8", _disc)
	Blocks.light_from_probes(_disc)


func capture() -> Dictionary:
	return {"tape": _tape.duplicate()}


func restore(state: Dictionary) -> void:
	_tape = (state.get("tape", {}) as Dictionary).duplicate()
	_show()
