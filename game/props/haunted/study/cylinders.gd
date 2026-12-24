class_name HauntedStudyCylinders
extends HauntedProp
## Adelaide's dictating machine and her five wax cylinders. Pick one from the
## rack and it plays. The case and the horn come from data.

const COUNT := 5
const TITLES: Array[String] = ["March 1927", "May 1928", "Nov. 1928", "Strongbox", "1931"]
const DRUM := Vector3(-0.02, 0.235, 0.02)

var heard: Array = []

var _slots: Array[Node3D] = []
var _drum: Node3D
var _arm: Node3D
var _voice: Voice
var _hiss: AudioStreamPlayer3D
var _stop: Interactable
var _playing := -1
var _run := 0


func _ready() -> void:
	remember()
	_drum = pivot(DRUM)
	cylinder(0.02, 0.2, Vector3.ZERO, "haunted_brass", _drum).rotation.z = PI / 2.0
	var roll := cylinder(0.031, 0.13, Vector3.ZERO, "#1a1310 r0.3", _drum)
	roll.name = "Roll"
	roll.rotation.z = PI / 2.0
	roll.hide()
	_arm = pivot(DRUM + Vector3(-0.055, 0.04, 0))
	cylinder(0.022, 0.012, Vector3(0, 0.016, 0), "haunted_brass", _arm)
	box(Vector3(0.004, 0.02, 0.004), Vector3(0, 0.002, 0), "chrome", _arm)
	for i: int in COUNT:
		var slot := pivot(Vector3(0.33 + i * 0.078, 0.02, 0.02))
		cylinder(0.031, 0.11, Vector3(0, 0.055, 0), "#1a1310 r0.3", slot)
		cylinder(0.022, 0.111, Vector3(0, 0.0555, 0), "#5a4a34 r0.9", slot)
		_slots.append(slot)
		var tag := rounded(Vector3(0.074, 0.036, 0.003), 0.001, slot.position + Vector3(0, 0.03, 0.05), "#e2d6b4 r0.95")
		tag.rotation.x = -0.3
		var label := words(TITLES[i], 0.0092, slot.position + Vector3(0, 0.031, 0.0525), Color("2a2622"), "hand")
		label.rotation.x = -0.3
		handle("Play the cylinder marked \"%s\"" % TITLES[i], Vector3(0.076, 0.15, 0.09), slot.position + Vector3(0, 0.06, 0.01), func(_player: Player) -> void: play_cylinder(i))
	_voice = Voice.add_to(self, Vector3(-0.1, 0.45, 0.2), 1.0)
	_hiss = loop("loop_penthouse_study_hiss", Vector3(-0.1, 0.4, 0.2), -12.0, 8.0)
	_stop = handle("Play them all", Vector3(0.36, 0.2, 0.28), Vector3(-0.02, 0.2, 0.0), func(_player: Player) -> void:
		if _playing >= 0:
			stop()
		else:
			_play_all())
	set_process(false)


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = (state as Array).duplicate()


func play_cylinder(which: int) -> void:
	stop()
	_run += 1
	await _play(which, _run)
	if is_inside_tree() and _playing == which:
		stop()


func _play_all() -> void:
	stop()
	_run += 1
	var mine := _run
	for i: int in COUNT:
		await _play(i, mine)
		if not is_inside_tree() or mine != _run:
			return
	stop()


func _play(which: int, mine: int) -> void:
	_playing = which
	_stop.prompt = "Stop the machine"
	for i: int in COUNT:
		_slots[i].visible = i != which
	(_drum.get_node(^"Roll") as Node3D).show()
	sound("penthouse_needle_down", DRUM, -8.0)
	_hiss.play()
	set_process(true)
	_arm.position.x = DRUM.x - 0.055
	await get_tree().create_timer(1.0, false).timeout
	if not is_inside_tree() or mine != _run:
		return
	_voice.speak("haunted_study/cylinder_%d" % (which + 1))
	if which not in heard:
		heard.append(which)
	fact("haunted_study_cylinder")
	while _voice.is_speaking():
		await get_tree().process_frame
		if not is_inside_tree() or mine != _run:
			return


func stop() -> void:
	_run += 1
	if _playing < 0:
		return
	_playing = -1
	_voice.quiet()
	_hiss.stop()
	set_process(false)
	sound("penthouse_needle_up", DRUM, -10.0)
	_stop.prompt = "Play them all"
	(_drum.get_node(^"Roll") as Node3D).hide()
	for slot: Node3D in _slots:
		slot.show()


func _process(delta: float) -> void:
	_drum.rotate_x(delta * 11.0)
	_arm.position.x = minf(_arm.position.x + delta * 0.007, DRUM.x + 0.055)
