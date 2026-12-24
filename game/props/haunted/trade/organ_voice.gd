class_name HauntedOrganVoice
extends PianoVoice
## The reeds of the chapel organ. Unlike strings they sound for as long as a key
## is held, as loud as the wind lets them. Stops choose which reeds speak.

const REEDS := "res://art/sounds/haunted_trade_%s_%d.ogg"
const LOWEST := 24
const HIGHEST := 100
const APART := 4
const SILENT := -60.0

## The ranks that speak, as [recording, semitones away, loudness in dB].
var drawn: Array[Array] = []
var tremulant := false
## The wind in the bellows, from 0 to 1.
var wind := 1.0

var _recordings: Dictionary[String, AudioStream] = {}
## Stream, loudness, how open it is, and how open it should be, by note.
var _speaking: Dictionary[int, Array] = {}
var _closing: Array[Array] = []
var _clock := 0.0


func warm_up() -> void:
	if not _recordings.is_empty():
		return
	for rank: String in ["reed", "flute"]:
		for note: int in range(LOWEST, HIGHEST + 1, APART):
			var stream := load(REEDS % [rank, note]) as AudioStreamOggVorbis
			stream.loop = true
			_recordings["%s%d" % [rank, note]] = stream


func strike(note: int, _force := 0.6) -> void:
	_wake()
	let_go(note)
	var pipes: Array = []
	for rank: Array in drawn:
		var pitch := note + int(rank[1])
		var sample := clampi(LOWEST + roundi((pitch - LOWEST) / float(APART)) * APART, LOWEST, HIGHEST)
		var bend := pow(2.0, (pitch - sample) / 12.0)
		var id := _strings.play_stream(_recordings["%s%d" % [rank[0], sample]], 0.0, SILENT, bend, AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
		if id != AudioStreamPlaybackPolyphonic.INVALID_ID:
			pipes.append([id, float(rank[2]) + volume_db, 0.0, bend])
	if not pipes.is_empty():
		_speaking[note] = pipes


func let_go(note: int) -> void:
	if _speaking.has(note):
		_closing.append_array(_speaking[note])
		_speaking.erase(note)


func hush() -> void:
	for note: int in _speaking.keys():
		let_go(note)


func sounding() -> int:
	return _speaking.size()


func _process(delta: float) -> void:
	_clock += delta
	var shake := sin(_clock * 34.0) * 1.6 if tremulant else 0.0
	var weak := -26.0 * pow(1.0 - clampf(wind, 0.0, 1.0), 2.0) if wind > 0.02 else SILENT
	for pipes: Array in _speaking.values():
		for pipe: Array in pipes:
			pipe[2] = minf(float(pipe[2]) + delta / 0.09, 1.0)
			_strings.set_stream_volume(pipe[0], float(pipe[1]) + weak + shake - 34.0 * pow(1.0 - float(pipe[2]), 2.0))
			_strings.set_stream_pitch_scale(pipe[0], float(pipe[3]) * (1.0 - 0.03 * pow(1.0 - wind, 3.0)))
	for pipe: Array in _closing:
		pipe[2] = float(pipe[2]) - delta / 0.12
		if pipe[2] <= 0.0:
			_strings.stop_stream(pipe[0])
		else:
			_strings.set_stream_volume(pipe[0], float(pipe[1]) + weak - 34.0 * (1.0 - float(pipe[2])))
	_closing = _closing.filter(func(pipe: Array) -> bool: return pipe[2] > 0.0)
	_quiet = 0.0 if not (_speaking.is_empty() and _closing.is_empty()) else _quiet + delta
	if _quiet > REST:
		_speaker.stop()
		set_process(false)


func _exit_tree() -> void:
	super()
	_speaking.clear()
	_closing.clear()
