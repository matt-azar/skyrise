class_name HauntedWalkPhone
extends HauntedProp
## The telephone on the long walk. It rings until it is answered or passed.

var _is_ringing := false
var _was_answered := false
var _bell: AudioStreamPlayer3D
var _handle: Interactable
var _voice: Voice
var _receiver: Node3D


func _ready() -> void:
	_bell = loop("loop_phone_ring", Vector3(0, 0.1, 0), -15.0, 16.0)
	_receiver = pivot(Vector3(0.055, 0.2, 0))
	lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.026, 0.01), Vector2(0.012, 0.03), Vector2(0.01, 0.09), Vector2(0.016, 0.1), Vector2(0, 0.105)], Vector3(0, -0.05, 0), "#121114 r0.3", _receiver)
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0), -4.0)
	_handle = handle("Answer it", Vector3(0.22, 0.36, 0.2), Vector3(0.02, 0.17, 0), _on_answered)


func ring(now: bool) -> void:
	now = now and not _was_answered
	if now == _is_ringing:
		return
	_is_ringing = now
	_handle.prompt = "Answer it" if now else "Listen"
	if now:
		_bell.play()
	else:
		_bell.stop()


## Ready for the next walk.
func stop() -> void:
	ring(false)
	_was_answered = false


func _on_answered(_player: Player) -> void:
	if _voice.is_speaking():
		return
	var first := not _was_answered
	_was_answered = true
	ring(false)
	sound("phone_lift", Vector3(0, 0.2, 0), -8.0)
	var tween := create_tween()
	tween.tween_property(_receiver, "position", Vector3(0.1, 0.27, 0.08), 0.3)
	_voice.speak("haunted_corridor/phone_1" if first else "haunted_corridor/phone_2")
	await _voice.said
	if is_inside_tree():
		create_tween().tween_property(_receiver, "position", Vector3(0.055, 0.2, 0), 0.3)
		sound("phone_hang", Vector3(0, 0.2, 0), -8.0)
