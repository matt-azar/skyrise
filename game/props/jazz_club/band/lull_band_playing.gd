class_name LullBandPlaying
extends Node3D
## Sitting in: turns the keys of a station into music that fits, for one instrument. The
## letter and number keys rise from low to high and are always right for the chord. Tab makes
## them the real notes of a piano instead. It also runs the sheet on the player's stand.

## The player made a sound. Whoever owns the instrument may move its keys.
signal sounded(note: int, force: float)
signal silenced(note: int)

const ROWS: Array[Array] = [
	[KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH],
	[KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON],
	[KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P],
	[KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0],
]
const UP := 4 # Places that each row starts above the one below it.
const DRUM_KEYS: Dictionary[Key, int] = {
	KEY_SPACE: 36, KEY_Z: 36, KEY_X: 38, KEY_C: 37, KEY_V: 40, KEY_B: 35,
	KEY_A: 42, KEY_S: 51, KEY_D: 53, KEY_F: 49, KEY_G: 44, KEY_H: 46,
	KEY_Q: 50, KEY_W: 47, KEY_E: 43, KEY_R: 39, KEY_T: 41,
}
const CHORDAL: Array[StringName] = [&"piano", &"guitar"]
## Short runs that fit anywhere: [beat, place above where the hand is, beats, force].
const LICKS: Array[Array] = [
	[[0.0, 0, 0.6, 0.6], [0.63, 1, 0.3, 0.5], [1.0, 2, 0.6, 0.7], [1.63, 3, 0.3, 0.5], [2.0, 5, 0.9, 0.85], [3.0, 4, 0.5, 0.6], [3.63, 2, 0.9, 0.7]],
	[[0.0, 6, 0.9, 0.8], [1.0, 5, 0.5, 0.6], [1.63, 3, 0.3, 0.5], [2.0, 4, 0.6, 0.7], [2.63, 2, 0.3, 0.5], [3.0, 0, 1.2, 0.75]],
	[[0.63, 4, 0.3, 0.55], [1.0, 4, 0.3, 0.7], [1.63, 4, 0.3, 0.55], [2.0, 6, 0.6, 0.9], [2.63, 4, 0.3, 0.6], [3.0, 3, 0.4, 0.6], [3.63, 1, 1.0, 0.75]],
	[[0.0, 0, 0.32, 0.5], [0.33, 1, 0.32, 0.55], [0.66, 2, 0.32, 0.6], [1.0, 3, 0.32, 0.6], [1.33, 4, 0.32, 0.65], [1.66, 5, 0.32, 0.7], [2.0, 7, 1.6, 0.9]],
]
const WALKS: Array[Array] = [
	[[0.0, 0, 0.9, 0.7], [1.0, 1, 0.9, 0.6], [2.0, 2, 0.9, 0.7], [3.0, 3, 0.9, 0.6]],
	[[0.0, 4, 0.9, 0.7], [1.0, 3, 0.9, 0.6], [2.0, 2, 0.6, 0.7], [2.63, 2, 0.3, 0.5], [3.0, 1, 0.9, 0.6]],
	[[0.0, 0, 0.9, 0.8], [1.0, 0, 0.3, 0.5], [1.63, 2, 0.3, 0.6], [2.0, 4, 0.9, 0.8], [3.0, 2, 0.9, 0.6]],
]
## For the drums the second number is the drum.
const FILLS: Array[Array] = [
	[[0.0, 38, 0.1, 0.6], [0.33, 38, 0.1, 0.4], [0.66, 38, 0.1, 0.5], [1.0, 50, 0.1, 0.7], [1.33, 50, 0.1, 0.5], [1.66, 47, 0.1, 0.6], [2.0, 47, 0.1, 0.7], [2.33, 43, 0.1, 0.6], [2.66, 43, 0.1, 0.7], [3.0, 36, 0.1, 0.9], [3.0, 49, 0.1, 0.9]],
	[[0.0, 40, 0.1, 0.8], [0.63, 36, 0.1, 0.7], [1.0, 40, 0.1, 0.8], [1.63, 43, 0.1, 0.7], [2.0, 38, 0.1, 0.7], [2.25, 38, 0.1, 0.4], [2.5, 38, 0.1, 0.5], [2.75, 38, 0.1, 0.6], [3.0, 50, 0.1, 0.8], [3.63, 36, 0.1, 0.9], [3.63, 49, 0.1, 0.9]],
	[[0.0, 51, 0.1, 0.6], [0.5, 38, 0.1, 0.3], [0.66, 38, 0.1, 0.5], [1.0, 43, 0.1, 0.8], [1.63, 47, 0.1, 0.6], [2.0, 43, 0.1, 0.8], [2.63, 50, 0.1, 0.6], [3.0, 38, 0.1, 0.9], [3.0, 36, 0.1, 0.8]],
]
const NAMES: Dictionary[StringName, String] = {
	&"piano": "piano", &"bass": "bass", &"drums": "drums", &"guitar": "guitar", &"trumpet": "trumpet", &"tenor": "tenor", &"clarinet": "clarinet", &"trombone": "trombone",
}
const REST_TEMPO := 120.0 # When no tune is being played.

var part := &"trumpet"
var station: PropStation
var sheet: LullBandSheet
## Real notes instead of the ones that fit. For the drums: they keep time by themselves.
var free := false
var bottom := 48 # The C that Z plays then.
## Whoever moves the keys sounds the notes, as the piano's own keys do. It gets the note and the force.
var sound_through: Callable
var stop_through: Callable

var _down: Dictionary[Key, Array] = {} # The notes each key holds.
var _due: Array[Array] = [] # [beat, note place or drum, beats, force, is_start]
var _ends: Array[Array] = [] # [beat, note]
var _hand := 0
var _own := 0.0 # Beats, while no tune is played.
var _timed := -1.0
var _last := -1.0
var _lick := 0
var _look := 0.0


static func make(part_: StringName, station_: PropStation, sheet_: LullBandSheet) -> LullBandPlaying:
	var made := LullBandPlaying.new()
	made.part = part_
	made.station = station_
	made.sheet = sheet_
	return made


func _ready() -> void:
	bottom = {&"bass": 24, &"trombone": 36, &"tenor": 36, &"guitar": 36, &"piano": 48}.get(part, 48)
	_hand = UP
	station.pressed.connect(_on_input)
	station.began.connect(_sit)
	station.finished.connect(_rise)
	if sheet != null:
		sheet.part = part


func band() -> LullBand:
	return LullBand.of(self)


func hint() -> String:
	if part == &"drums":
		return "[Space] Kick   [X] Snare   [S] Ride   [F] Crash   [Q W E] Toms   [Shift] Harder   [Enter] A fill   [Tab] Keep time for me"
	if free:
		return "[Z] to [/] and [Q] to [P]  Real notes      [Left] [Right] Octave      [Shift] Bend      [Tab] Notes that fit"
	return "Letters and numbers play notes that fit      [Shift] %s      [Space] %s      [Enter] A lick      [Backspace] Ask for a solo      [Tab] Real notes" % [
			"Chord" if part in CHORDAL else "Bend", "Pedal" if part == &"piano" else "Louder"]


func _sit() -> void:
	var with := band()
	if with != null:
		with.sit_in(part)
	station.say_hint(hint())
	_own = 0.0
	_timed = -1.0


func _rise() -> void:
	for key: Key in _down.keys():
		_release(key)
	for end: Array in _ends:
		_stop(end[1])
	_ends.clear()
	_due.clear()
	var with := band()
	if with != null:
		if part == &"piano":
			with.pedal(part, false)
		if with.sitting == part:
			with.get_up()


func _on_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var code := key.physical_keycode
	if not key.pressed:
		if code == KEY_SPACE and part == &"piano" and band() != null:
			band().pedal(part, false)
		_release(code)
		return
	match code:
		KEY_TAB:
			free = not free
			_due.clear()
			_timed = -1.0
			station.say_hint(hint())
		KEY_ENTER, KEY_KP_ENTER:
			_enter()
		KEY_BACKSPACE:
			if band() != null and band().wave():
				Captions.say(self, "The next one is yours.", 2.5)
		KEY_LEFT when free:
			bottom = maxi(bottom - 12, 24)
		KEY_RIGHT when free:
			bottom = mini(bottom + 12, 72)
		KEY_SPACE when part == &"piano" and band() != null:
			band().pedal(part, true)
		_:
			_strike(code, key.shift_pressed)


func _enter() -> void:
	var with := band()
	if with != null and not with.playing:
		if not with.counting:
			with.count_in(with.up_next())
		return
	var from := ceilf(now() * 2.0) / 2.0
	var book := FILLS if part == &"drums" else WALKS if part == &"bass" else LICKS
	_lick = (_lick + randi_range(1, book.size() - 1)) % book.size()
	_due = _due.filter(func(note: Array) -> bool: return part == &"drums" and free and note[1] in [51, 44])
	var base := 0 if part == &"bass" else clampi(_hand, 2, 12)
	for note: Array in book[_lick]:
		_due.append([from + float(note[0]), int(note[1]) + (0 if part == &"drums" else base), note[2], note[3]])


## Beats, of the tune or of a clock of one's own.
func now() -> float:
	var with := band()
	return with.beat_now() if with != null and with.playing else _own


func _strike(code: Key, shift: bool) -> void:
	if _down.has(code):
		return
	var force := randf_range(0.56, 0.66)
	if part == &"drums":
		if DRUM_KEYS.has(code):
			_down[code] = [DRUM_KEYS[code]]
			_start(DRUM_KEYS[code], 0.95 if shift else force)
		return
	if part != &"piano" and Input.is_physical_key_pressed(KEY_SPACE):
		force = 0.95
	var notes: Array[int] = []
	if free:
		var note := -1
		if code in PianoStation.LOWER:
			note = bottom + PianoStation.LOWER.find(code)
		elif code in PianoStation.UPPER:
			note = bottom + 12 + PianoStation.UPPER.find(code)
		var reach := LullTunes.REACH[part]
		if note < reach.x or note > reach.y:
			return
		notes.append(note)
	else:
		var step := step_for(code)
		if step < 0:
			return
		_hand = step
		var with := band()
		var chord := with.chord_now() if with != null else LullTunes.chord("Eb6")
		for up: int in ([0, 2, 4] if shift and part in CHORDAL else [0]):
			var note := LullTunes.ladder_note(part, step + up, chord)
			if note not in notes:
				notes.append(note)
	_down[code] = notes
	for note: int in notes:
		_start(note, force, 1.6 if shift and part not in CHORDAL else 0.0)
	if shift and part not in CHORDAL:
		_down[code].append(-1) # Falls off when it is let go.


## How far up the easy notes a key is, or -1.
func step_for(code: Key) -> int:
	for row: int in ROWS.size():
		var at := ROWS[row].find(code)
		if at >= 0:
			return row * UP + at
	return -1


func _release(code: Key) -> void:
	if not _down.has(code):
		return
	var notes := _down[code]
	_down.erase(code)
	for note: int in notes:
		if note >= 0:
			_stop(note, 3.5 if -1 in notes else 0.0)


func _start(note: int, force: float, scoop := 0.0) -> void:
	if sound_through.is_valid():
		sound_through.call(note, force)
	else:
		_to_band(note, force, scoop)
	sounded.emit(note, force)
	_mark()


func _to_band(note: int, force: float, scoop := 0.0) -> void:
	var with := band()
	if with != null:
		with.sound_note(part, note, force, scoop)


func _stop(note: int, falling := 0.0) -> void:
	if stop_through.is_valid():
		stop_through.call(note)
	else:
		var with := band()
		if with != null:
			with.let_go(part, note, falling)
	silenced.emit(note)


func _mark() -> void:
	var with := band()
	if with == null or not with.playing:
		return
	Lull.mark(self, "sat_in")
	if with.sat_in_all(part):
		Lull.mark(self, "every_chair")


func _process(delta: float) -> void:
	if station.in_use():
		_own += delta * REST_TEMPO / 60.0
		var beat := now()
		if beat < _last - 1.0: # A new tune, or none.
			_timed = -1.0
			_due.clear()
			for end: Array in _ends:
				_stop(end[1])
			_ends.clear()
		_last = beat
		if part == &"drums" and free:
			_keep_time(beat)
		_run(beat)
	_look -= delta
	if sheet != null and _look <= 0.0:
		var near := station.in_use() or sheet.is_near()
		_look = 0.05 if station.in_use() else 0.25 if near else 1.0
		if near:
			sheet.refresh(band(), station.in_use(), free)


## Swing time on the ride and the hat, for a drummer who wants their hands free.
func _keep_time(beat: float) -> void:
	var next := maxf(_timed, ceilf(beat))
	while next < beat + 2.0:
		_due.append([next, 51, 0.1, 0.55])
		if int(next) % 2 == 1:
			_due.append([next, 44, 0.1, 0.6])
			_due.append([next + 0.64, 51, 0.1, 0.4])
		next += 1.0
	_timed = next


func _run(beat: float) -> void:
	for i: int in range(_ends.size() - 1, -1, -1):
		if beat >= float(_ends[i][0]):
			_stop(_ends[i][1])
			_ends.remove_at(i)
	for i: int in range(_due.size() - 1, -1, -1):
		var note := _due[i]
		if beat < float(note[0]):
			continue
		_due.remove_at(i)
		if beat - float(note[0]) > 0.6: # Too late to be music.
			continue
		var with := band()
		var sound := int(note[1])
		if part != &"drums":
			sound = LullTunes.ladder_note(part, sound, with.chord_now() if with != null else LullTunes.chord("Eb6"))
			_ends.append([float(note[0]) + float(note[2]), sound])
		_start(sound, note[3])
