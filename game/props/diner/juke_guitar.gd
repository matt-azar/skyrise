class_name DinerJukeGuitar
extends DinerJukeStrings
## A cherry hollow-body and its amplifier. Space strums along with the record, and the other keys are chords to try.

const HINT := "[Space]  Strum along      [A] [W] [D] [S]  Other chords      [Q]  Lick      [F]  Volume"
const JEWEL := Vector3(-0.02, 0.5, 0.086)
## How far above the chord that is playing: the same, the fourth, the fifth, and the sad one.
const CHORDS: Dictionary[StringName, int] = {&"fire": 0, &"left": 0, &"forward": 5, &"right": 7, &"back": 9}

var on := true
var last_chord := -99
var _light: MeshInstance3D


func _ready() -> void:
	remember()
	_find_box()
	_light = ball(0.012, JEWEL, "#ff4a30 g2.5")
	words("Meteor", 0.05, Vector3(-0.26, 0.525, 0.086), Color("7a1f24"), "script").visibility_range_end = 8.0
	var place := station("Play the guitar", HINT, Vector3(0.46, 1.1, 0.4), Vector3(0.36, 0.62, 0.12), Vector3(0.3, 1.45, 1.0), Vector3(0.2, 0.62, 0.1))
	place.field_of_view = 58.0
	place.pressed.connect(_on_pressed)
	handle("Switch the amplifier", Vector3(0.6, 0.56, 0.3), Vector3(-0.26, 0.3, -0.05), func(_player: Player) -> void: switch(not on))


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func switch(to: bool) -> void:
	on = to
	sound("click", JEWEL, -8.0)
	_show()


func _show() -> void:
	_light.mesh.surface_set_material(0, Blocks.material("#ff4a30 g2.5" if on else "#4a1a14 r0.2"))


## Loud from the amplifier, or a whisper from the strings when it is off.
func play(action: StringName) -> void:
	var from := Vector3(-0.26, 0.25, 0.1) if on else Vector3(0.36, 0.5, 0.2)
	var loud := -2.0 if on else -22.0
	var chord := chord_now()
	if action == &"extra":
		pluck("guitar_lick", root_step(chord), from, loud)
		return
	last_chord = root_step(chord) + CHORDS[action]
	if last_chord > 6:
		last_chord -= 12
	var minor := action == &"back" or DinerJukeRecords.is_minor(chord)
	pluck("guitar_minor" if minor else "guitar", last_chord, from, loud)


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(Hands.USE):
		switch(not on)
		return
	for action: StringName in [&"fire", &"left", &"right", &"forward", &"back", &"extra"]:
		if event.is_action_pressed(action):
			play(action)
			return
