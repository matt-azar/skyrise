class_name LullBoothPlayback
extends Node3D
## Plays one of the booth's discs on any machine: the band's record of a tune, with the
## desk's knobs moving as they did while it was cut, from where the cutter went in to where
## it came out. A gramophone elsewhere may add one: `setup(held.data)` and `play()`.

signal ended

var disc: Dictionary = {}
var playing := false

var _record: LullBoothRecord


func setup(new_disc: Dictionary, old := true) -> void:
	stop()
	disc = new_disc
	if _record != null:
		_record.queue_free()
	_record = LullBoothRecord.new()
	add_child(_record)
	_record.setup_disc(disc, old)


func play() -> void:
	if _record == null:
		return
	_record.play()
	playing = _record.playing


func stop() -> void:
	playing = false
	if _record != null:
		_record.stop()


## How far across the disc the needle is, from 0 to 1.
func share() -> float:
	if not playing:
		return 0.0
	var from := float(disc.get("from", 0.0))
	return clampf((_record.clock - from) / maxf(_record.whole() - from, 1.0), 0.0, 1.0)


func _process(_delta: float) -> void:
	if playing and (not _record.playing or _record.clock >= _record.end()):
		stop()
		ended.emit()
