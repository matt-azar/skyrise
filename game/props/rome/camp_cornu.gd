class_name RomeCampCornu
extends Prop
## A long bronze horn bent into a ring. It has four notes. The hills have the same four.

const HINT := "[Space]  Hold to blow      [W] [S]  Tighten and slacken your lips      [Esc]  Put it back"
const NOTE_NAMES: Array[String] = ["the lowest", "the second", "the third", "the highest"]

var note := 1
var calls := 0
var answers := 0

var _station: PropStation
var _horn: Node3D
var _voices: Array[AudioStreamPlayer3D] = []
var _notes: Array[int] = []
var _silent := 0.0
var _late := -1.0
var _marks: Array[MeshInstance3D] = []


func _ready() -> void:
	_horn = pivot(Vector3(0, 1.62, 0.1))
	var path: Array[Vector3] = []
	for i: int in 33:
		var a := lerpf(-2.5, 2.15, i / 32.0)
		path.append(Vector3(sin(a) * 0.42, cos(a) * 0.42, 0))
	for i: int in 4: # It widens as it goes.
		tube(path.slice(i * 8, i * 8 + 9) as Array[Vector3], 0.011 + i * 0.0045, "#8a6a34 r0.3 m0.9", _horn)
	var bell := lathe([Vector2(0.026, 0), Vector2(0.032, 0.1), Vector2(0.055, 0.19), Vector2(0.105, 0.25), Vector2(0.1, 0.25), Vector2(0.05, 0.185), Vector2(0.0, 0.1)], path[32], "#9a783c r0.28 m0.9", _horn)
	bell.basis = Basis(Quaternion(Vector3.UP, (path[32] - path[31]).normalized()))
	lathe([Vector2(0.008, 0), Vector2(0.022, 0.03), Vector2(0.024, 0.036), Vector2(0, 0.02)], path[0], "#c6a45a r0.25 m0.9", _horn).basis = Basis(Quaternion(Vector3.UP, (path[0] - path[1]).normalized()))
	tube([path[4], path[27]], 0.011, RomeCampKit.WOOD, _horn)
	for i: int in 4:
		var mark := ball(0.011, Vector3(-0.09 + i * 0.06, 0.0, 0.03), "#5a4a2a r0.5", _horn)
		_marks.append(mark)
		_voices.append(loop("loop_rome_camp_horn_%d" % i, Vector3(0, 1.6, 0.2), -60.0, 40.0))
	_station = station("Blow the horn", HINT, Vector3(0.9, 0.9, 0.3), Vector3(0, 1.6, 0.12), Vector3(0.1, 1.66, 1.0), Vector3(0, 1.6, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"forward"):
			_set_note(note + 1)
		elif event.is_action_pressed(&"back"):
			_set_note(note - 1))
	_station.finished.connect(func() -> void:
		if calls >= 2:
			_late = 14.0)
	_set_note(1)


func _set_note(to: int) -> void:
	note = clampi(to, 0, 3)
	for i: int in 4:
		_marks[i].material_override = Blocks.material("#ffcf6e r0.4 g1.6" if i == note else "#5a4a2a r0.5")


func _process(delta: float) -> void:
	var blowing := _station.is_held()
	for i: int in 4:
		var goal := -3.0 if blowing and i == note else -60.0
		var voice := _voices[i]
		voice.volume_db = move_toward(voice.volume_db, goal, delta * (420.0 if goal > voice.volume_db else 190.0))
		if voice.volume_db > -58.0 and not voice.playing:
			voice.play(randf() * 0.5)
		elif voice.volume_db <= -59.0 and voice.playing:
			voice.stop()
	_horn.position.z = 0.1 + (randf() * 0.002 if blowing else 0.0)
	if blowing:
		if _notes.is_empty() or _notes[-1] != note:
			_notes.append(note)
		_silent = 0.0
	elif not _notes.is_empty():
		_silent += delta
		if _silent > 1.6:
			_answer(mini(_notes.size() - 1, 2))
			_notes.clear()
			calls += 1
	if _late > 0.0 and not _station.in_use():
		_late -= delta
		if _late <= 0.0: # Nobody blew that time.
			_answer(2)
			calls = 0


func _answer(which: int) -> void:
	answers += 1
	sound("rome_camp_answer_%d" % which, Vector3(0, 5, 14), 2.0)
	if answers == 1:
		Captions.say(self, "It is answered, from the hills. Not from ours.")
