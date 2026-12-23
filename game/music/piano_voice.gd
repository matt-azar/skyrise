class_name PianoVoice
extends Node3D
## The sound of a piano: a recording for every fourth key, bent by at most two
## semitones for the keys between.

const FOLDER := "res://art/sounds/piano/"
const LOW := 21
const HIGH := 108
const MOST := 48 # Notes at once.
const FALL := 0.16 # Seconds for a let-go string to die.
const REST := 12.0 # Seconds of quiet before the speaker is put away.

## "upright" or "grand".
var kind := "upright"
var volume_db := 0.0
## While down, let-go keys ring on.
var pedal := false:
	set(down):
		if pedal and not down:
			for note: int in _ringing.keys():
				if not _held.has(note):
					_damp(note)
		pedal = down

var _speaker: AudioStreamPlayer3D
var _strings: AudioStreamPlaybackPolyphonic
var _samples: Dictionary[int, AudioStream] = {}
## Stream ids and loudness of the strings that sound, by midi note.
var _ringing: Dictionary[int, Vector2] = {}
var _ids: Dictionary[int, int] = {}
var _held: Dictionary[int, bool] = {}
var _dying: Array[Array] = [] # [stream id, loudness, seconds left]
var _quiet := 0.0


static func note_name(note: int) -> String:
	return ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"][note % 12] + str(note / 12 - 1)


func _ready() -> void:
	set_process(false)


## Loads the recordings, so that the first note is not late.
func warm_up() -> void:
	if not _samples.is_empty():
		return
	for note: int in range(LOW, HIGH + 1):
		var path := "%s%s_%d.ogg" % [FOLDER, kind, note]
		if ResourceLoader.exists(path):
			_samples[note] = load(path) as AudioStream


## The recording used for a note: its own midi number.
func sample_for(note: int) -> int:
	warm_up()
	var best := -100
	for own: int in _samples:
		if absi(own - note) < absi(best - note):
			best = own
	return best


## `force` runs from 0 to 1.
func strike(note: int, force := 0.6) -> void:
	if note < LOW or note > HIGH:
		return
	_wake()
	if _ringing.has(note):
		_damp(note)
	var sample := sample_for(note)
	var loud := volume_db + lerpf(-26.0, 0.0, sqrt(clampf(force, 0.0, 1.0)))
	var id := _strings.play_stream(_samples[sample], 0.0, loud, pow(2.0, (note - sample) / 12.0),
			AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
	if id == AudioStreamPlaybackPolyphonic.INVALID_ID:
		return
	_ids[note] = id
	_ringing[note] = Vector2(loud, 0)
	_held[note] = true


func let_go(note: int) -> void:
	_held.erase(note)
	# The top strings of a piano have no dampers.
	if not pedal and note < 90:
		_damp(note)


func hush() -> void:
	_held.clear()
	pedal = false
	for note: int in _ringing.keys():
		_damp(note)


func sounding() -> int:
	return _ringing.size()


func _damp(note: int) -> void:
	if _ringing.has(note):
		_dying.append([_ids[note], _ringing[note].x, FALL])
		_ringing.erase(note)
		_ids.erase(note)


func _wake() -> void:
	_quiet = 0.0
	warm_up()
	if _speaker == null:
		Sounds.set_up()
		_speaker = AudioStreamPlayer3D.new()
		var strings := AudioStreamPolyphonic.new()
		strings.polyphony = MOST
		_speaker.stream = strings
		_speaker.bus = Sounds.ROOM_BUS
		_speaker.unit_size = 7.0
		_speaker.max_distance = 45.0
		add_child(_speaker)
	if not _speaker.playing:
		_speaker.play()
		_strings = _speaker.get_stream_playback() as AudioStreamPlaybackPolyphonic
	set_process(true)


func _process(delta: float) -> void:
	for string: Array in _dying:
		string[2] -= delta
		if string[2] <= 0.0:
			_strings.stop_stream(string[0])
		else:
			_strings.set_stream_volume(string[0], string[1] - 45.0 * (1.0 - string[2] / FALL))
	_dying = _dying.filter(func(string: Array) -> bool: return string[2] > 0.0)
	for note: int in _ringing.keys():
		if not _strings.is_stream_playing(_ids[note]): # Rang out by itself.
			_ringing.erase(note)
			_ids.erase(note)
	_quiet = 0.0 if not (_ringing.is_empty() and _dying.is_empty()) else _quiet + delta
	if _quiet > REST:
		_speaker.stop()
		set_process(false)


func _exit_tree() -> void:
	if _speaker != null:
		_speaker.stop()
	_strings = null
	_ringing.clear()
	_dying.clear()
	set_process(false)
