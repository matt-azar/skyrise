extends Prop
## A fume hood. Its glass front slides up, and the blower runs while it is open.

const SHUT := 0.96
const LIFT := 0.44

var is_open := false

var _sash: Node3D
var _handle: Interactable
var _fan: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_sash = pivot(Vector3(0, SHUT, 0.28))
	part(MoonLabParts.of("hood", "Sash"), Vector3.ZERO, _sash)
	_handle = handle("Raise the glass", Vector3(1.3, 0.55, 0.06), Vector3(0, 0.28, 0.01), func(_player: Player) -> void: _slide(not is_open), _sash)
	_fan = loop("loop_moon_suits_fan", Vector3(0, 2.1, 0), -20.0, 6.0)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_slide(bool(state), true)


func _slide(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Lower the glass" if now else "Raise the glass"
	if now:
		_fan.play()
	else:
		_fan.stop()
	var goal := SHUT + (LIFT if now else 0.0)
	if instant:
		_sash.position.y = goal
		return
	sound("moon_lab_drawer", Vector3(0, 1.3, 0.3), -10.0, 0.8)
	create_tween().tween_property(_sash, ^"position:y", goal, 0.7).set_trans(Tween.TRANS_SINE)
