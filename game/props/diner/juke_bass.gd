class_name DinerJukeBass
extends DinerJukeStrings
## The upright. Space plays the root of whatever chord the record is on, and the other keys walk around it.

const HINT := "[Space]  Root      [A]  Third      [W]  Fifth      [D]  Sixth      [S]  Octave      [Q]  Slap"
const NOTES: Dictionary[StringName, int] = {&"fire": 0, &"left": 4, &"forward": 7, &"right": 9, &"back": 12}

var last_note := -99
var _strings: Array[MeshInstance3D] = []


func _ready() -> void:
	_find_box()
	for i: int in 4: # Drawn over the still ones while they shake
		var x := (i - 1.5) * 0.017
		var string := part(Shapes.tube(PackedVector3Array([Vector3(x * 0.75, 1.93, 0.125), Vector3(x * 1.25, 0.69, 0.153)]), 0.0032, Blocks.material("#d8d4c8 r0.4 m0.6")), Vector3.ZERO)
		string.hide()
		_strings.append(string)
	var place := station("Play the bass", HINT, Vector3(0.7, 1.9, 0.4), Vector3(0, 1.0, 0), Vector3(0.42, 1.68, 0.62), Vector3(-0.02, 1.05, 0.08))
	place.field_of_view = 68.0
	place.pressed.connect(_on_pressed)


func play(action: StringName) -> void:
	if action == &"extra":
		sound(SOUND + "slap", Vector3(0, 1.0, 0.12), -5.0, 0.8)
		return
	var chord := chord_now()
	var up := NOTES[action]
	if action == &"left" and DinerJukeRecords.is_minor(chord):
		up = 3
	last_note = root_step(chord) + up
	pluck("bass", last_note, Vector3(0, 0.9, 0.12), 0.0)
	var string := _strings[clampi((last_note + 5) / 5, 0, 3)]
	string.show()
	var tween := create_tween()
	for i: int in 8:
		tween.tween_property(string, ^"position:x", (0.004 if i % 2 == 0 else -0.004) * (1.0 - i / 8.0), 0.035)
	tween.tween_callback(string.hide)


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	for action: StringName in [&"fire", &"left", &"right", &"forward", &"back", &"extra"]:
		if event.is_action_pressed(action):
			play(action)
			return
