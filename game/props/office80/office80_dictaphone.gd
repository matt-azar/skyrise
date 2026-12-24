extends Prop
## Mr. Brandt's dictation machine and its rack of tapes. Put one in and listen
## to his letters. Miss Quill was supposed to type them.

const TAPES: Array[Dictionary] = [
	{"label": "SEPT 8   Tulsa", "prompt": "Tape, September 8", "lines": ["tape_1a", "tape_1b", "tape_1c"]},
	{"label": "SEPT 22   Carpet", "prompt": "Tape, September 22", "lines": ["tape_2a", "tape_2b", "tape_2c"]},
	{"label": "OCT 1   The temp", "prompt": "Tape, October 1", "lines": ["tape_3a", "tape_3b", "tape_3c", "tape_3d"]},
	{"label": "OCT 9   26-0417", "prompt": "Tape, October 9", "lines": ["tape_4a", "tape_4b", "tape_4c"]},
	{"label": "OCT 14   do not type", "prompt": "Tape, October 14", "lines": ["tape_5a", "tape_5b", "tape_5c", "tape_5d"]},
]
const MACHINE := -0.09
const FACE := Vector3(MACHINE, 0.0655, 0.0)
const TILT := -1.4312 # 82 degrees back from upright.
const WELL := Vector3(-0.012, 0.045, 0.0065)
const KEYS: Array[String] = ["Rewind", "Play", "Stop", "Eject"]

## The tape in the machine, from 0, or -1.
var loaded := -1
var is_playing := false

var _face: Node3D
var _keys: Array[MeshInstance3D] = []
var _tapes: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _handles: Array[Interactable] = []
var _reels: Array[Node3D] = []
var _needle: Node3D
var _cue: Office80Cue
var _hiss: AudioStreamPlayer3D
var _winding: AudioStreamPlayer3D
var _line := 0 # Where on the tape it is.
var _counter: Label3D
var _turns := 0.0


func _ready() -> void:
	remember()
	_face = pivot(FACE)
	_face.rotation.x = TILT
	_cue = Office80Cue.add_to(self, Voice.add_to(self, Vector3(MACHINE, 0.07, 0), -2.0))
	_cue.voice.earshot = 5.0
	_hiss = loop("loop_office80_cassette_run", Vector3(MACHINE, 0.05, 0), -22.0, 5.0)
	_winding = loop("loop_office80_rewind", Vector3(MACHINE, 0.05, 0), -14.0, 9.0)
	for i: int in 4:
		var spot := Vector3(-0.057 + i * 0.038, -0.092, 0.009)
		_keys.append(rounded(Vector3(0.034, 0.02, 0.012), 0.002, spot, "#c79a34 r0.45" if i == 1 else "#ece6d4 r0.5", _face))
		var key := handle(KEYS[i], Vector3(0.037, 0.032, 0.03), spot + Vector3(0, 0, 0.004), Callable(self, &"_on_" + KEYS[i].to_lower()), _face)
		key.used.connect(func(_player: Player) -> void: _push(i))
	Office80Print.add(_face, Vector3(0, 0, 0.0153), [["REW", 0.0075, -0.057, -0.0945], ["PLAY", 0.0075, -0.019, -0.0945],
			["STOP", 0.0075, 0.019, -0.0945], ["EJECT", 0.0075, 0.057, -0.0945]], "#2a2522 r0.8", "bold", 4.0)
	Office80Print.add(_face, Vector3(0, 0, 0.0052), [["CORVANE  DICTATOR", 0.0065, -0.074, -0.0165, "left"], ["LEVEL", 0.0045, 0.0555, -0.0535]], "#3a2c22 r0.8", "bold", 4.0)
	_counter = words("000", 0.0095, Vector3(0.0115, -0.0425, 0.0063), Color("f0e8d4"), "terminal", _face)
	_counter.visibility_range_end = 4.0
	_needle = pivot(Vector3(0.0555, -0.0475, 0.0062), _face)
	box(Vector3(0.0009, 0.018, 0.0006), Vector3(0, 0.009, 0), "#b02a18 r0.5", _needle)
	_needle.rotation.z = 0.8
	for x: float in [-0.0335, 0.0095]:
		var reel := pivot(Vector3(x, 0.047, 0.0155), _face)
		for i: int in 3:
			box(Vector3(0.0098, 0.0017, 0.0008), Vector3.ZERO, "#3a2c22 r0.6", reel).rotation.z = i * PI / 3.0
		_reels.append(reel)
	for i: int in TAPES.size():
		_add_tape(i)
	var mic := handle("Speak", Vector3(0.05, 0.05, 0.15), Vector3(MACHINE - 0.118, 0.055, 0.0), _on_speak)
	mic.name = "Microphone"
	var cord := Office80Cord.add_to(self, "2a2522")
	cord.bend(Vector3(MACHINE - 0.085, 0.02, -0.08), Vector3(MACHINE - 0.16, 0.0, -0.17), Vector3(MACHINE - 0.23, 0.0, -0.02), Vector3(MACHINE - 0.118, 0.036, 0.062))
	set_process(false)
	_show()


func _add_tape(i: int) -> void:
	var tape := pivot(Vector3(0.105, 0.0315 + i * -0.0005, 0.078 - i * 0.036))
	tape.position.y = 0.020 + (4 - (4 - i)) * 0.0085
	tape.rotation.x = -0.42
	rounded(Vector3(0.1, 0.063, 0.0095), 0.0018, Vector3(0, 0.0315, 0), "#2a2522 r0.4", tape)
	box(Vector3(0.09, 0.042, 0.0003), Vector3(0, 0.0375, 0.0049), ["#ece6d4 r0.9", "#ece6d4 r0.9", "#e8dfb4 r0.9", "#ece6d4 r0.9", "#d8b49a r0.9"][i], tape)
	box(Vector3(0.052, 0.013, 0.0003), Vector3(0, 0.0325, 0.0051), "#1c1815 r0.25", tape)
	var label := words(TAPES[i].label, 0.0125, Vector3(0, 0.0505, 0.0053), Color("26304a"), "hand", tape)
	label.visibility_range_end = 5.0
	_tapes.append(tape)
	_homes.append(tape.transform)
	var use := handle(TAPES[i].prompt, Vector3(0.104, 0.028, 0.03), Vector3(0, 0.056, 0.004), func(_player: Player) -> void: _choose(i), tape)
	use.name = "Tape%d" % (i + 1)
	_handles.append(use)


func capture() -> Variant:
	return loaded


func restore(state: Variant) -> void:
	_stop()
	if loaded >= 0:
		_tapes[loaded].transform = _homes[loaded]
	loaded = int(state)
	if loaded >= 0:
		_tapes[loaded].transform = _in_well()
	_show()


func _in_well() -> Transform3D:
	return _face.transform * Transform3D(Basis.IDENTITY, WELL + Vector3(0, -0.0315, 0))


func _choose(i: int) -> void:
	if i == loaded:
		_on_eject(null)
	else:
		load_tape(i)


func load_tape(i: int) -> void:
	_on_eject(null)
	loaded = i
	_line = 0
	_turns = 0.0
	_slide(_tapes[i], _in_well())
	sound("office80_tape_in", FACE, -4.0)
	_show()
	_cue.add([0.9, _start])


func _start() -> void:
	if loaded < 0:
		return
	is_playing = true
	Sounds.set_up()
	_hiss.play()
	set_process(true)
	fact("office80_dictaphone:%d" % (loaded + 1))
	if loaded == 4:
		Facts.put("office80.brandt_tape", true, ["office80"])
	var lines: Array = TAPES[loaded].lines
	if _line >= lines.size():
		_line = 0
	var steps: Array = [0.5]
	for i: int in range(_line, lines.size()):
		steps += [_reach.bind(i), lines[i], 0.5]
	_cue.add(steps + [_reach.bind(lines.size()), 0.8, _tape_stop, _stop])


func _reach(line: int) -> void:
	_line = line


func _on_play(_player: Player) -> void:
	if loaded < 0:
		Captions.say(self, "There is no tape in it.")
	elif not is_playing:
		_cue.stop()
		_start()


func _on_stop(_player: Player) -> void:
	if is_playing:
		_tape_stop()
	_stop()


func _on_rewind(_player: Player) -> void:
	_stop()
	if loaded < 0:
		return
	_line = 0
	_winding.play()
	set_process(true)
	_cue.add([1.1, _winding.stop, set_process.bind(false), _tape_stop])


func _on_eject(_player: Player) -> void:
	_stop()
	if loaded < 0:
		return
	sound("office80_tape_stop", FACE, -6.0)
	_slide(_tapes[loaded], _homes[loaded])
	loaded = -1
	_show()


## The microphone works, in its way.
func _on_speak(_player: Player) -> void:
	sound("office80_line_key", Vector3(MACHINE - 0.12, 0.05, 0), -6.0)
	if is_playing:
		_stop()
	Captions.say(self, "(You don't say anything. The needle moves anyway.)")
	var jump := create_tween()
	for angle: float in [0.1, 0.5, -0.4, 0.2, -0.6, 0.8]:
		jump.tween_property(_needle, "rotation:z", angle, 0.22)


func _stop() -> void:
	_cue.stop()
	_hiss.stop()
	_winding.stop()
	is_playing = false
	set_process(false)
	_needle.rotation.z = 0.8


func _tape_stop() -> void:
	sound("office80_tape_stop", FACE, -8.0)


func _slide(tape: Node3D, to: Transform3D) -> void:
	var from := tape.transform
	create_tween().tween_method(func(way: float) -> void:
		var now := from.interpolate_with(to, way)
		now.origin.y += sin(way * PI) * 0.07
		tape.transform = now, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _push(i: int) -> void:
	sound("office80_tape_key", FACE, -6.0)
	_keys[i].position.z = 0.005
	create_tween().tween_property(_keys[i], "position:z", 0.009, 0.12).set_delay(0.12)


func _show() -> void:
	for i: int in TAPES.size():
		_handles[i].prompt = "Take the tape out" if i == loaded else String(TAPES[i].prompt)
	for reel: Node3D in _reels:
		reel.visible = loaded >= 0


func _process(delta: float) -> void:
	var winding := _winding.playing
	for reel: Node3D in _reels:
		reel.rotate_z((16.0 if winding else -2.6) * delta)
	_turns = maxf(_turns + (-60.0 if winding else 1.4) * delta, 0.0)
	_counter.text = "%03d" % (int(_turns) % 1000)
	if is_playing:
		var talking := _cue.voice.is_speaking()
		var goal := 0.8 - (0.5 + 0.9 * absf(sin(Time.get_ticks_msec() * 0.009) * sin(Time.get_ticks_msec() * 0.0041)) if talking else 0.05)
		_needle.rotation.z = lerpf(_needle.rotation.z, goal, 1.0 - exp(-14.0 * delta))
