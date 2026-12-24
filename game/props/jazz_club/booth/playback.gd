class_name LullBoothPlayback
extends Node3D
## Plays one of the booth's discs: the band's record of a tune, with the desk's knobs
## moving as they did while it was cut, from where the cutter went in to where it came out.

signal ended

const EXTRA := "jazz_booth_ninth" # The voice on the disc with no label.

var disc: Dictionary = {}
var playing := false

var _record: LullRecord
var _ninth: AudioStreamPlayer3D
var _next := 0
var _mix: Array = []


func setup(new_disc: Dictionary, old := true) -> void:
	stop()
	disc = new_disc
	if _record != null:
		_record.queue_free()
	_record = LullRecord.new()
	add_child(_record)
	_record.setup(String(disc.tune), disc.get("takes", {}), old)
	_record.ended.connect(_finish)
	_mix = disc.get("mix", [])


func play() -> void:
	if _record == null:
		return
	playing = true
	_next = 0
	_record.play()
	_ride()
	if bool(disc.get("extra", false)):
		if _ninth == null:
			Sounds.set_up()
			_ninth = AudioStreamPlayer3D.new()
			_ninth.bus = Sounds.ROOM_BUS
			_ninth.unit_size = 3.0
			_ninth.max_distance = 18.0
			add_child(_ninth)
		_ninth.stream = Sounds.stream(EXTRA)
		_ninth.play()


func stop() -> void:
	playing = false
	if _record != null:
		_record.stop()
	if _ninth != null:
		_ninth.stop()


## How much of the disc has played, from 0 to 1.
func share() -> float:
	return clampf(_record.clock / 150.0, 0.0, 1.0) if _record != null and playing else 0.0


func _finish() -> void:
	if playing:
		stop()
		ended.emit()


func _process(_delta: float) -> void:
	if playing:
		_ride()


func _ride() -> void:
	while _next < _mix.size() and float(_mix[_next][0]) <= _record.clock + float(disc.get("from", 0.0)):
		_next += 1
