class_name HauntedWalkPhone
extends HauntedProp
## The telephone on the long walk. The kitchen is on the line.

var _was_answered := false
var _voice: Voice
var _receiver: Node3D


func _ready() -> void:
	_receiver = pivot(Vector3(0.055, 0.2, 0))
	lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.026, 0.01), Vector2(0.012, 0.03), Vector2(0.01, 0.09), Vector2(0.016, 0.1), Vector2(0, 0.105)], Vector3(0, -0.05, 0), "#121114 r0.3", _receiver)
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0), -4.0)
	handle("Pick up the telephone", Vector3(0.22, 0.36, 0.2), Vector3(0.02, 0.17, 0), _on_answered)


## Ready for the next walk.
func stop() -> void:
	_was_answered = false


func _on_answered(_player: Player) -> void:
	if _voice.is_speaking():
		return
	var first := not _was_answered
	_was_answered = true
	sound("phone_lift", Vector3(0, 0.2, 0), -8.0)
	var tween := create_tween()
	tween.tween_property(_receiver, "position", Vector3(0.1, 0.27, 0.08), 0.3)
	_voice.speak("haunted_corridor/phone_1" if first else "haunted_corridor/phone_2")
	await _voice.said
	if is_inside_tree():
		create_tween().tween_property(_receiver, "position", Vector3(0.055, 0.2, 0), 0.3)
		sound("phone_hang", Vector3(0, 0.2, 0), -8.0)
