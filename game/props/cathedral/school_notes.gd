class_name CathedralSchoolNotes
extends Node3D
## Many notes at once from one speaker: sung, bowed, blown or struck. A recording is
## bent to the pitch asked for.

const FALL := 0.18 # Seconds for a stopped note to die away.
const REST := 6.0
const SUNG_LOW := 57
const SUNG_STEP := 3
const SUNG_HIGH := 78

var volume_db := 0.0

var _speaker: AudioStreamPlayer3D
var _out: AudioStreamPlaybackPolyphonic
## Seconds left, or INF, by stream id.
var _left: Dictionary[int, float] = {}
var _loud: Dictionary[int, float] = {}
var _quiet := 0.0


func _ready() -> void:
	set_process(false)


## Plays one of the recordings `made_at`, given as {midi number: sound}. Returns an id for `stop`.
func play(recordings: Dictionary, note: int, seconds := INF, volume := 0.0) -> int:
	var best := -100
	for own: int in recordings:
		if absi(own - note) < absi(best - note):
			best = own
	_wake()
	var loud := volume_db + volume
	var id := _out.play_stream(Sounds.stream(recordings[best]), 0.0, loud, pow(2.0, (note - best) / 12.0),
			AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
	if id != AudioStreamPlaybackPolyphonic.INVALID_ID:
		_left[id] = seconds
		_loud[id] = loud
	return id


## The boys of the choir sing "ah".
func sing(note: int, seconds := 1.4, volume := 0.0) -> int:
	var own := {}
	for at: int in range(SUNG_LOW, SUNG_HIGH + 1, SUNG_STEP):
		own[at] = "cathedral_school_ah_%d" % at
	return play(own, note, seconds, volume)


func stop(id: int) -> void:
	if _left.has(id):
		_left[id] = minf(_left[id], 0.0)


func hush() -> void:
	for id: int in _left:
		stop(id)


func sounding() -> int:
	return _left.values().filter(func(left: float) -> bool: return left > 0.0).size()


func _wake() -> void:
	_quiet = 0.0
	if _speaker == null:
		Sounds.set_up()
		_speaker = AudioStreamPlayer3D.new()
		var many := AudioStreamPolyphonic.new()
		many.polyphony = 24
		_speaker.stream = many
		_speaker.bus = Sounds.ROOM_BUS
		_speaker.unit_size = 5.0
		_speaker.max_distance = 34.0
		add_child(_speaker)
	if not _speaker.playing:
		_speaker.play()
		_out = _speaker.get_stream_playback() as AudioStreamPlaybackPolyphonic
	set_process(true)


func _process(delta: float) -> void:
	for id: int in _left.keys():
		_left[id] -= delta
		if _left[id] <= -FALL or not _out.is_stream_playing(id):
			_out.stop_stream(id)
			_left.erase(id)
			_loud.erase(id)
		elif _left[id] < 0.0:
			_out.set_stream_volume(id, _loud[id] + 45.0 * _left[id] / FALL)
	_quiet = _quiet + delta if _left.is_empty() else 0.0
	if _quiet > REST:
		_speaker.stop()
		set_process(false)


func _exit_tree() -> void:
	if _speaker != null:
		_speaker.stop()
	_out = null
	_left.clear()
	set_process(false)
