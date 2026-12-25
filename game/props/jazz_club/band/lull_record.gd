class_name LullRecord
extends Node3D
## Plays one of the band's tunes from anywhere, as a gramophone would: every part from one
## place, with what the player played in place of the parts they had. `old` makes it sound
## like a record that has been played a great deal.

signal ended

const BUS := &"LullRecord"
const TOGETHER_DB := -9.0 # Eight parts from one place.

var clock := 0.0
var playing := false
var volume_db := 0.0

var _tune := ""
var _about: Dictionary = {}
var _takes: Dictionary = {}
var _old := false
var _speaker: AudioStreamPlayer3D
var _all: AudioStreamSynchronized
var _live: Dictionary[StringName, LullNotes] = {}
var _next: Dictionary[StringName, int] = {}
var _held: Array[Array] = [] # [beat, part, note]
var _crackle: AudioStreamPlayer3D


func setup(tune_id: String, takes: Dictionary, old: bool) -> void:
	stop()
	_tune = tune_id
	_about = LullTunes.of(tune_id)
	_takes = takes
	_old = old
	clock = 0.0


## Starts at `from`, in seconds, such as to join the band partway through.
func play(from := 0.0) -> void:
	if _about.is_empty():
		return
	stop()
	if _speaker == null:
		_set_up()
	_speaker.bus = BUS if _old else Sounds.ROOM_BUS
	_all = AudioStreamSynchronized.new()
	_all.stream_count = LullBand.PARTS.size()
	for i: int in LullBand.PARTS.size():
		_all.set_sync_stream(i, LullTunes.stream(_tune, LullBand.PARTS[i]))
	_speaker.stream = _all
	_next.clear()
	for id: String in _takes:
		var part := StringName(id)
		if part not in LullBand.PARTS or (_takes[id] as Array).size() < 2:
			continue
		var notes: Array = _takes[id]
		var first := 1
		while first < notes.size() and float(notes[first][0]) < LullTunes.beat_at(_about, from):
			first += 1
		_next[part] = first if from > 0.0 else 1
		if not _live.has(part):
			_live[part] = LullNotes.make(part)
			add_child(_live[part])
		_live[part].volume_db = volume_db + TOGETHER_DB
		_live[part].warm_up()
	clock = from
	playing = true
	_mix(LullTunes.beat_at(_about, from))
	_speaker.volume_db = volume_db + TOGETHER_DB
	_speaker.play(from)
	if _old:
		_crackle.play()
	set_process(true)


func set_volume(db: float) -> void:
	volume_db = db
	if _speaker != null:
		_speaker.volume_db = db + TOGETHER_DB
	for part: StringName in _live:
		_live[part].volume_db = db + TOGETHER_DB


func stop() -> void:
	playing = false
	set_process(false)
	if _speaker != null:
		_speaker.stop()
		_crackle.stop()
	for held: Array in _held:
		_live[held[1]].let_go(held[2])
	_held.clear()


func _ready() -> void:
	set_process(false)


func _set_up() -> void:
	Sounds.set_up()
	if AudioServer.get_bus_index(BUS) < 0: # A horn, a needle and forty years.
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.set_bus_send(bus, Sounds.ROOM_BUS)
		var low := AudioEffectHighPassFilter.new()
		low.cutoff_hz = 260.0
		var high := AudioEffectLowPassFilter.new()
		high.cutoff_hz = 3400.0
		var horn := AudioEffectDistortion.new()
		horn.mode = AudioEffectDistortion.MODE_OVERDRIVE
		horn.drive = 0.12
		horn.post_gain = 2.0
		for effect: AudioEffect in [low, high, horn]:
			AudioServer.add_bus_effect(bus, effect)
	_speaker = _make_speaker(null)
	_crackle = _make_speaker(Sounds.stream("loop_jazz_band_crackle"))
	_crackle.volume_db = -20.0


func _make_speaker(stream_: AudioStream) -> AudioStreamPlayer3D:
	var made := AudioStreamPlayer3D.new()
	made.stream = stream_
	made.bus = Sounds.ROOM_BUS
	made.unit_size = 4.0
	made.max_distance = 30.0
	add_child(made)
	return made


## Leaves out each part while the player had it.
func _mix(now: float) -> void:
	for i: int in LullBand.PARTS.size():
		var part := LullBand.PARTS[i]
		var theirs := false
		if _next.has(part):
			var had: Array = _takes[String(part)][0]
			theirs = now >= float(had[0]) - 0.05 and now < float(had[1])
		_all.set_sync_stream_volume(i, -60.0 if theirs else 0.0)


func _process(delta: float) -> void:
	clock += delta
	if _speaker.playing:
		var heard := _speaker.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(heard - clock) < 0.3:
			clock += clampf((heard - clock) * minf(delta * 4.0, 1.0), -delta * 0.25, delta * 0.25)
	var now := LullTunes.beat_at(_about, clock)
	_mix(now)
	for i: int in range(_held.size() - 1, -1, -1):
		if now >= float(_held[i][0]):
			_live[_held[i][1]].let_go(_held[i][2])
			_held.remove_at(i)
	for part: StringName in _next:
		var notes: Array = _takes[String(part)]
		while _next[part] < notes.size() and float(notes[_next[part]][0]) <= now:
			var note: Array = notes[_next[part]]
			_next[part] += 1
			_live[part].strike(int(note[1]), float(note[2]))
			_held.append([float(note[0]) + float(note[3]), part, int(note[1])])
	if clock >= float(_about.seconds):
		stop()
		ended.emit()


func _exit_tree() -> void:
	stop()
