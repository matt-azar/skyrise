class_name LullNotes
extends Node3D
## One instrument of the band, sounding live: a recorded note for every third key, bent for
## the ones between. The drums have a sound for each number in KIT, and the piano its own.

const MOST := 24
const REST := 8.0 # Seconds of quiet before the speaker is put away.
const REACH_DB := 26.0 # Between the softest note and the loudest.
## Drums by the numbers MIDI gives them.
const KIT: Dictionary[int, String] = {
	36: "kick", 38: "snare", 37: "side_stick", 40: "rim", 43: "tom_low", 47: "tom_mid", 50: "tom_high",
	42: "hat", 44: "hat_foot", 46: "hat_splash", 51: "ride", 53: "ride_bell", 49: "crash", 39: "brush_1", 41: "sweep", 35: "snare_soft",
}
const FADES: Dictionary[StringName, float] = {&"bass": 0.14, &"guitar": 0.16, &"voice": 0.22, &"drums": 0.5}

## Loaded recordings, by part and then by the note recorded. Shared, as they are the same everywhere.
static var _recorded: Dictionary[StringName, Dictionary] = {}

var part := &"trumpet"
var volume_db := 0.0

var _speaker: AudioStreamPlayer3D
var _sounding: AudioStreamPlaybackPolyphonic
var _piano: PianoVoice
var _ids: Dictionary[int, Array] = {} # note: [stream id, volume, pitch scale, age, scoop]
var _dying: Array[Array] = [] # [stream id, volume, seconds left, seconds in all, pitch scale, fall]
var _quiet := 0.0


static func make(part_: StringName) -> LullNotes:
	var made := LullNotes.new()
	made.part = part_
	return made


func _ready() -> void:
	set_process(false)
	if part == &"piano":
		_piano = PianoVoice.new()
		_piano.kind = "grand"
		_piano.volume_db = volume_db
		add_child(_piano)


## Loads the recordings, so that the first note is not late.
func warm_up() -> void:
	if _piano != null:
		_piano.warm_up()
	else:
		_load(part)


static func _load(id: StringName) -> Dictionary:
	if _recorded.has(id):
		return _recorded[id]
	var found := {}
	if id == &"drums":
		for number: int in KIT:
			found[number] = load("%shit_%s.ogg" % [LullTunes.SOUNDS, KIT[number]])
	else:
		for note: int in range(24, 100):
			var path := "%snote_%s_%d.ogg" % [LullTunes.SOUNDS, id, note]
			if ResourceLoader.exists(path):
				found[note] = load(path)
	_recorded[id] = found
	return found


func pedal(down: bool) -> void:
	if _piano != null:
		_piano.pedal = down


## `force` runs from 0 to 1. `scoop` is how many semitones below the note it starts.
func strike(note: int, force := 0.6, scoop := 0.0) -> void:
	if _piano != null:
		_piano.volume_db = volume_db
		_piano.strike(note, force)
		return
	var samples := _load(part)
	if samples.is_empty():
		return
	var own := note if samples.has(note) else 0
	if own == 0:
		if part == &"drums":
			return
		for key: int in samples:
			if own == 0 or absi(key - note) < absi(own - note):
				own = key
	_wake()
	if part != &"drums":
		if _ids.has(note):
			_let_die(note, 0.03, 0.0)
		if part not in [&"guitar", &"voice"]: # One note at a time, as a horn or a bass has.
			for other: int in _ids.keys():
				_let_die(other, 0.045, 0.0)
	var loud := volume_db + lerpf(-REACH_DB, 0.0, sqrt(clampf(force, 0.0, 1.0)))
	var pitch := pow(2.0, (note - own) / 12.0)
	var id := _sounding.play_stream(samples[own], 0.0, loud, pitch * pow(2.0, -scoop / 12.0), AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
	if id != AudioStreamPlaybackPolyphonic.INVALID_ID:
		_ids[note if part != &"drums" else -id] = [id, loud, pitch, 0.0, scoop]


func let_go(note: int, falling := 0.0) -> void:
	if _piano != null:
		_piano.let_go(note)
	elif part != &"drums" and _ids.has(note):
		_let_die(note, FADES.get(part, 0.09) + (0.22 if falling > 0.0 else 0.0), falling)


func hush() -> void:
	if _piano != null:
		_piano.hush()
	for note: int in _ids.keys():
		_let_die(note, 0.1, 0.0)


func sounding() -> int:
	return _piano.sounding() if _piano != null else _ids.size()


func _let_die(note: int, seconds: float, falling: float) -> void:
	var it := _ids[note]
	_dying.append([it[0], it[1], seconds, seconds, it[2], falling])
	_ids.erase(note)


func _wake() -> void:
	_quiet = 0.0
	if _speaker == null:
		Sounds.set_up()
		_speaker = AudioStreamPlayer3D.new()
		var many := AudioStreamPolyphonic.new()
		many.polyphony = MOST
		_speaker.stream = many
		_speaker.bus = Sounds.ROOM_BUS
		_speaker.unit_size = LullBand.UNIT
		_speaker.max_distance = LullBand.FAR
		add_child(_speaker)
	if not _speaker.playing:
		_speaker.play()
		_sounding = _speaker.get_stream_playback() as AudioStreamPlaybackPolyphonic
	set_process(true)


func _process(delta: float) -> void:
	for it: Array in _dying:
		it[2] -= delta
		if it[2] <= 0.0:
			_sounding.stop_stream(it[0])
			continue
		var left: float = it[2] / it[3]
		_sounding.set_stream_volume(it[0], float(it[1]) - 40.0 * (1.0 - left))
		if float(it[5]) > 0.0:
			_sounding.set_stream_pitch_scale(it[0], float(it[4]) * pow(2.0, -float(it[5]) * (1.0 - left) / 12.0))
	_dying = _dying.filter(func(it: Array) -> bool: return it[2] > 0.0)
	for note: int in _ids.keys():
		var it := _ids[note]
		it[3] += delta
		if not _sounding.is_stream_playing(it[0]):
			_ids.erase(note)
		elif float(it[4]) > 0.0 and float(it[3]) < 0.4:
			_sounding.set_stream_pitch_scale(it[0], float(it[2]) * pow(2.0, -float(it[4]) * maxf(1.0 - float(it[3]) / 0.16, 0.0) / 12.0))
	_quiet = 0.0 if not (_ids.is_empty() and _dying.is_empty()) else _quiet + delta
	if _quiet > REST:
		_speaker.stop()
		set_process(false)


func _exit_tree() -> void:
	if _speaker != null:
		_speaker.stop()
	_sounding = null
	_ids.clear()
	_dying.clear()
	set_process(false)
