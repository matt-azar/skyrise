class_name HauntedLabPhonograph
extends Prop
## Dr. Merrow's spoken notebook, on five wax cylinders.

const COUNT := 5
const DRUM := Vector3(-0.02, 0.235, 0.02)

var cylinder_on := 0
var playing := false

var _drum: Node3D
var _arm: Node3D
var _voice: Voice
var _play: Interactable
var _hiss: AudioStreamPlayer3D
var _tubes: Array[Node3D] = []


func _ready() -> void:
	_drum = pivot(DRUM)
	var wax := cylinder(0.036, 0.13, Vector3.ZERO, "#4a3626 r0.35", _drum)
	wax.rotation.z = PI / 2.0
	for i: int in 6:
		cylinder(0.0368, 0.0015, Vector3(-0.05 + i * 0.02, 0, 0), "#33241a r0.3", _drum).rotation.z = PI / 2.0
	_arm = pivot(DRUM + Vector3(0, 0.12, -0.02))
	box(Vector3(0.012, 0.1, 0.012), Vector3(0, -0.035, 0.012), "haunted_brass", _arm)
	cylinder(0.024, 0.012, Vector3(0, -0.07, 0.014), "haunted_brass", _arm)
	for i: int in COUNT: # The other cylinders stand in cardboard tubes.
		var holder := pivot(Vector3(-0.2 + i * 0.075, 0.0, 0.2))
		cylinder(0.03, 0.13, Vector3(0, 0.065, 0), "#8a6a48 r0.9", holder)
		cylinder(0.031, 0.024, Vector3(0, 0.125, 0), "#5a2028 r0.7", holder)
		words(str(i + 1), 0.04, Vector3(0, 0.06, 0.0305), Color("20160e"), "serif_bold", holder)
		handle("Play cylinder %d" % (i + 1), Vector3(0.07, 0.15, 0.08), Vector3(0, 0.075, 0), start.bind(i), holder)
		_tubes.append(holder)
	_voice = Voice.add_to(self, Vector3(0.1, 0.6, 0.15), 2.0)
	_voice.said.connect(func(_id: String) -> void: stop())
	_hiss = loop("loop_penthouse_crackle", Vector3(0.1, 0.6, 0.15), -20.0, 8.0)
	_play = handle("Play the notebook", Vector3(0.42, 0.34, 0.24), Vector3(0, 0.18, -0.02), func(by: Player) -> void:
		if playing:
			stop()
		else:
			start(by, cylinder_on))


func start(_by: Player, which: int) -> void:
	cylinder_on = which
	playing = true
	_play.prompt = "Stop the cylinder"
	for i: int in COUNT:
		_tubes[i].position.y = 0.0 if i != which else 0.012
	sound("penthouse_needle_down", DRUM, -10.0)
	_hiss.play()
	_voice.speak("haunted_lab/note_%d" % (which + 1))
	fact("haunted_lab_cylinder_%d" % (which + 1))


func stop() -> void:
	if not playing:
		return
	playing = false
	_hiss.stop()
	if _voice.is_speaking():
		_voice.quiet()
	sound("penthouse_needle_up", DRUM, -12.0)
	cylinder_on = (cylinder_on + 1) % COUNT
	_play.prompt = "Play the next cylinder"


func _process(delta: float) -> void:
	if playing:
		_drum.rotation.x += delta * 14.0
		_arm.position.x = lerpf(_arm.position.x, DRUM.x + 0.045, delta * 0.12)
	elif _arm.position.x > DRUM.x - 0.045:
		_arm.position.x = move_toward(_arm.position.x, DRUM.x - 0.045, delta * 0.3)
