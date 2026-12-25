class_name LibWallsCylinders
extends Prop
## Augusta's dictating machine and her four wax cylinders. The case and the horn
## come from data.

const COUNT := 4
const TITLES: Array[String] = ["1911", "1919", "1924", "Last"]
const DRUM := Vector3(-0.185, 0.892, 0.02)

var heard: Array = []

var _slots: Array[Node3D] = []
var _drum: Node3D
var _roll: Node3D
var _arm: Node3D
var _voice: Voice
var _hiss: AudioStreamPlayer3D
var _stop: Interactable
var _playing := -1
var _run := 0


func _ready() -> void:
	remember()
	_drum = pivot(DRUM)
	cylinder(0.016, 0.19, Vector3.ZERO, "lib_brass_loose", _drum).rotation.z = PI / 2.0
	_roll = cylinder(0.029, 0.13, Vector3.ZERO, "#2a1a12 r0.3", _drum)
	_roll.rotation.z = PI / 2.0
	_roll.hide()
	_arm = pivot(DRUM + Vector3(-0.055, 0.036, 0))
	cylinder(0.02, 0.012, Vector3(0, 0.014, 0), "lib_brass_loose", _arm)
	for i: int in COUNT:
		var slot := pivot(Vector3(0.115 + i * 0.072, 0.755, 0.06))
		cylinder(0.029, 0.105, Vector3(0, 0.0525, 0), "#2a1a12 r0.3", slot)
		cylinder(0.02, 0.106, Vector3(0, 0.053, 0), "#6a5a40 r0.9", slot)
		_slots.append(slot)
		words(TITLES[i], 0.0165, slot.position + Vector3(0, -0.0105, 0.0655), Color("f0e4c4"), "serif_bold").visibility_range_end = 5.0
		handle("Play the cylinder marked \"%s\"" % TITLES[i], Vector3(0.07, 0.15, 0.09), slot.position + Vector3(0, 0.05, 0.01), func(_player: Player) -> void: play(i))
	_voice = Voice.add_to(self, Vector3(-0.15, 1.25, 0.12), 2.0)
	_hiss = loop("loop_penthouse_study_hiss", Vector3(-0.15, 1.2, 0.1), -14.0, 7.0)
	_stop = handle("Stop the machine", Vector3(0.36, 0.24, 0.26), Vector3(-0.18, 0.86, 0), func(_player: Player) -> void:
		if _playing >= 0:
			stop()
		else:
			play(_next()))
	_stop.prompt = "Start the machine"
	set_process(false)


## The first one nobody has heard, or the first.
func _next() -> int:
	for i: int in COUNT:
		if i not in heard:
			return i
	return 0


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard.clear()
	for which: Variant in state as Array:
		heard.append(int(which))


func play(which: int) -> void:
	stop()
	_run += 1
	var mine := _run
	_playing = which
	_stop.prompt = "Stop the machine"
	_slots[which].hide()
	_roll.show()
	sound("penthouse_needle_down", DRUM, -10.0)
	_hiss.play()
	set_process(true)
	_arm.position.x = DRUM.x - 0.055
	await get_tree().create_timer(1.0, false).timeout
	if not is_inside_tree() or mine != _run:
		return
	_voice.speak("lib_walls/cylinder_%d" % (which + 1))
	if which not in heard:
		heard.append(which)
	fact("lib_walls_cylinder")
	while _voice.is_speaking():
		await get_tree().process_frame
		if not is_inside_tree() or mine != _run:
			return
	stop()


func stop() -> void:
	_run += 1
	if _playing < 0:
		return
	_slots[_playing].show()
	_playing = -1
	_voice.quiet()
	_hiss.stop()
	set_process(false)
	sound("penthouse_needle_up", DRUM, -12.0)
	_stop.prompt = "Start the machine"
	_roll.hide()


func _process(delta: float) -> void:
	_drum.rotate_x(delta * 11.0)
	_arm.position.x = minf(_arm.position.x + delta * 0.006, DRUM.x + 0.055)
