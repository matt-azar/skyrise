class_name HauntedAtticPhonograph
extends HauntedAtticProp
## Josiah's dictating machine. It plays wax cylinders by clockwork: a waltz,
## his own advice, and one that nobody labeled.

const RECORDS: Array[Dictionary] = [
	{"title": "a waltz", "label": "Waltz", "wax": "#6a4a2a r0.4"},
	{"title": "Mr. Merrow, dictating", "label": "J. Merrow", "wax": "#8a6a44 r0.4"},
	{"title": "the cylinder with no label", "label": "", "wax": "#1a1614 r0.3"},
]
const MANDREL := Vector3(0.02, 0.27, 0.02)

var playing := -1

var _drum: Node3D
var _wax: MeshInstance3D
var _arm: Node3D
var _music: AudioStreamPlayer3D
var _voice: Voice
var _stop: Interactable
var _left := 0.0
var _boxes: Array[Interactable] = []
var _said := 0


func _ready() -> void:
	_drum = pivot(MANDREL)
	_drum.rotation.z = PI / 2.0
	cylinder(0.02, 0.24, Vector3.ZERO, "haunted_silver", _drum)
	_wax = cylinder(0.028, 0.11, Vector3(0, 0.01, 0), RECORDS[0].wax, _drum)
	_arm = pivot(Vector3(0.07, 0.31, -0.03))
	cylinder(0.02, 0.02, Vector3(0, -0.005, 0.045), "haunted_brass", _arm)
	tube([Vector3(0, 0, 0.045), Vector3(0, 0.03, 0.02), Vector3(0, 0.05, -0.04)], 0.008, "haunted_brass", _arm)
	# A morning-glory horn, open toward the room.
	var horn := pivot(Vector3(0, 0.05, -0.04), _arm)
	horn.rotation.x = 1.02
	lathe([Vector2(0.008, 0), Vector2(0.014, 0.12), Vector2(0.026, 0.26), Vector2(0.055, 0.4), Vector2(0.11, 0.49), Vector2(0.19, 0.53), Vector2(0.186, 0.532), Vector2(0.105, 0.496), Vector2(0.05, 0.405), Vector2(0.02, 0.26)],
			Vector3.ZERO, "#5c1f2c r0.35 m0.4", horn)
	lathe([Vector2(0.185, 0.526), Vector2(0.195, 0.53), Vector2(0.188, 0.537)], Vector3.ZERO, "haunted_brass", horn)
	for i: int in RECORDS.size():
		var at := Vector3(-0.3 + i * 0.1, 0, 0.2)
		cylinder(0.034, 0.12, at + Vector3(0, 0.06, 0), ["#7a2a34 r0.8", "#2a4a3e r0.8", "#5a5048 r0.8"][i])
		cylinder(0.036, 0.018, at + Vector3(0, 0.122, 0), "#c9b48a r0.8")
		words(RECORDS[i].label, 0.014, at + Vector3(0, 0.075, 0.0355), Color("e8d8b0"), "serif")
		_boxes.append(handle("Play " + String(RECORDS[i].title), Vector3(0.09, 0.15, 0.09), at + Vector3(0, 0.07, 0), func(_by: Player) -> void: play(i)))
	_stop = handle("Lift the needle", Vector3(0.3, 0.16, 0.22), MANDREL + Vector3(0, 0.02, 0.03), func(_by: Player) -> void: stop())
	_music = loop("loop_haunted_attic_cylinder", Vector3(0, 0.55, 0.3), -4.0, 18.0)
	_voice = Voice.add_to(self, Vector3(0, 0.55, 0.3))
	allow(_stop, false)
	set_process(false)


func play(which: int) -> void:
	stop()
	playing = which
	_wax.material_override = Blocks.material(RECORDS[which].wax)
	sound("hotel_needle", MANDREL, -12.0, 1.2)
	allow(_stop, true)
	_arm.position.x = 0.07
	match which:
		0:
			_music.play()
			_left = 60.0
		1:
			_voice.speak("haunted_attic/record_josiah" if _said % 2 == 0 else "haunted_attic/record_josiah_2")
			_said += 1
			_left = 18.0
		2:
			sound("haunted_attic_horn", Vector3(0, 0.55, 0.3), -2.0)
			_left = 13.0
			Captions.say(self, "An elevator. Footsteps, coming up to a table.", 6.0)
	fact("haunted_attic_phonograph")
	set_process(true)


func stop() -> void:
	if playing < 0:
		return
	if playing == 2 and _left < 3.0:
		Captions.say(self, "The date scratched on the wax is this evening's.")
	playing = -1
	_music.stop()
	_voice.quiet()
	allow(_stop, false)
	set_process(false)


func _process(delta: float) -> void:
	_drum.rotation.x -= delta * 9.0
	_arm.position.x = maxf(_arm.position.x - delta * 0.0018, -0.04)
	_left -= delta
	if _left <= 0.0:
		stop()
