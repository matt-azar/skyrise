class_name CathedralOrganRoll
extends RefCounted
## Plays the console by itself: a piece from the book, what the player recorded, or a piece to learn, where it
## waits at each note of the tune until the player finds the key.

enum Mode { REST, PLAY, HEAR, LEARN }

const FOLDER := "res://data/cathedral/organ_pieces/"
const PATIENCE := 2 # Wrong keys before the name of the right one is said.
const EARLY := 0.5 # The next note may be played once this part of the wait for it has gone by.

var mode := Mode.REST
var id := ""
var data: Dictionary = {}
var clock := 0.0
## The next note of the tune to learn.
var step := 0

var _console: CathedralOrganConsole
var _notes: Array = []
var _melody: Array = []
var _next := 0
var _ends: Array[Array] = [] # [second, division, note]
var _stops: Array = []
var _swell: Array = []
var _tape: Array = []
var _wrong := 0

static var _read: Dictionary[String, Dictionary] = {}


func _init(console: CathedralOrganConsole) -> void:
	_console = console


static func piece(wanted: String) -> Dictionary:
	if not _read.has(wanted):
		var path := FOLDER + wanted + ".json"
		_read[wanted] = Building.read_json(path) if FileAccess.file_exists(path) else {}
	return _read[wanted]


func play(wanted: String) -> bool:
	var found := piece(wanted)
	if found.is_empty():
		return false
	_start(Mode.PLAY, wanted, found, found.notes, -0.9)
	return true


## Only the part of a piece that is meant for it. False if there is none.
func learn(wanted: String) -> bool:
	var found := piece(wanted)
	if not found.has("learn"):
		return false
	_melody = found.learn.melody
	_start(Mode.LEARN, wanted, found, found.learn.rest, float(found.learn.melody[0][0]) - 0.01)
	if not _notes.is_empty() and float(_notes[0][0]) < clock: # The bass goes first.
		clock = float(_notes[0][0]) - 0.8
	return true


func learning_division() -> int:
	return int(data.learn.division)


## What the player recorded: [second, kind, ...]. The kinds are in CathedralOrganConsole.
func hear(tape: Array) -> bool:
	if tape.is_empty():
		return false
	_tape = tape
	_start(Mode.HEAR, "own", {}, [], -0.5)
	return true


func _start(now: Mode, wanted: String, found: Dictionary, notes: Array, from: float) -> void:
	stop()
	mode = now
	id = wanted
	data = found
	_notes = notes
	clock = from
	step = 0
	_next = 0
	_wrong = 0
	_stops = (found.get("stops", []) as Array).duplicate()
	_swell = (found.get("swell", []) as Array).duplicate()
	_registration()


func stop() -> void:
	if mode == Mode.REST:
		return
	mode = Mode.REST
	for end: Array in _ends:
		_console.release(end[1], end[2])
	_ends.clear()


func advance(delta: float) -> void:
	if mode == Mode.REST:
		return
	clock += delta
	if mode == Mode.HEAR:
		_advance_tape()
		return
	if mode == Mode.LEARN and step < _melody.size():
		clock = minf(clock, float(_melody[step][0]) - 0.001)
	_registration()
	_sound()
	var last := _next >= _notes.size() and _ends.is_empty()
	if last and (mode == Mode.PLAY or step >= _melody.size()):
		mode = Mode.REST
		_console.roll_ended()


func _sound() -> void:
	for i: int in range(_ends.size() - 1, -1, -1):
		if float(_ends[i][0]) <= clock:
			_console.release(_ends[i][1], _ends[i][2])
			_ends.remove_at(i)
	while _next < _notes.size() and float(_notes[_next][0]) <= clock:
		var note: Array = _notes[_next]
		_next += 1
		if float(note[0]) + float(note[1]) > clock and _console.press(int(note[3]), int(note[2])):
			_ends.append([float(note[0]) + float(note[1]), int(note[3]), int(note[2])])


func _registration() -> void:
	while not _stops.is_empty() and float(_stops[0][0]) <= maxf(clock + 0.12, 0.0): # The hand is there before the note.
		_console.draw_for_roll(_stops.pop_front()[1])
	while not _swell.is_empty() and float(_swell[0][0]) <= maxf(clock, 0.0):
		_console.glide_swell(float(_swell.pop_front()[1]))


func _advance_tape() -> void:
	while _next < _tape.size() and float(_tape[_next][0]) <= clock:
		var event: Array = _tape[_next]
		_next += 1
		match int(event[1]):
			CathedralOrganConsole.TAPE_DOWN:
				if _console.press(int(event[2]), int(event[3])):
					_ends.append([INF, int(event[2]), int(event[3])])
			CathedralOrganConsole.TAPE_UP:
				for i: int in range(_ends.size() - 1, -1, -1):
					if _ends[i][1] == int(event[2]) and _ends[i][2] == int(event[3]):
						_console.release(_ends[i][1], _ends[i][2])
						_ends.remove_at(i)
			CathedralOrganConsole.TAPE_STOPS:
				_console.draw_for_roll(event[2])
			CathedralOrganConsole.TAPE_SWELL:
				_console.glide_swell(float(event[2]))
	if _next >= _tape.size():
		stop()
		_console.roll_ended()


# --- Learning --------------------------------------------------------------------------------------------------

## The key to press next, and the one after it, or -1.
func wanted_note(ahead := 0) -> int:
	return int(_melody[step + ahead][2]) if mode == Mode.LEARN and step + ahead < _melody.size() else -1


## The player pressed a key. Any octave and any keyboard will do. True if it was the one.
func answer(note: int) -> bool:
	if mode != Mode.LEARN or step >= _melody.size():
		return false
	if posmod(note, 12) != posmod(wanted_note(), 12):
		_wrong += 1
		if _wrong > PATIENCE:
			_wrong = 0
			Captions.say(_console, "It is waiting for %s." % PianoVoice.note_name(wanted_note()).rstrip("0123456789").replace("#", " sharp"), 2.5)
		return false
	var due := float(_melody[step][0])
	var before := float(_melody[step - 1][0]) if step > 0 else due - 1.0
	if clock < lerpf(before, due, EARLY) and step > 0:
		return false
	_wrong = 0
	step += 1
	clock = due + 0.001
	_registration()
	_sound()
	return true
