extends Prop
## A place that a sound comes from, such as a drip behind the ferns. Nothing to
## see. Good ones: loop_greenhouse_drips, loop_greenhouse_trickle,
## loop_greenhouse_leaves and loop_greenhouse_night.

@export var sound_id := "loop_greenhouse_drips"
@export var volume_db := -10.0
@export var reach := 9.0
## How high above the origin.
@export var height := 1.0
## "" for always, or "day" or "night".
@export var only := ""

var _speaker: AudioStreamPlayer3D


func _ready() -> void:
	_speaker = loop(sound_id, Vector3(0, height, 0), volume_db, reach)
	var garden := Garden.of(self)
	garden.changed.connect(func(key: StringName) -> void:
		if key == &"night":
			_listen(bool(garden.value(key, false))))
	_listen(bool(garden.value(&"night", false)))


func is_playing() -> bool:
	return _speaker.playing


func _listen(night: bool) -> void:
	var wanted := only.is_empty() or (only == "night") == night
	if wanted and not _speaker.playing:
		_speaker.play(randf_range(0.0, 4.0)) # So that two of them never keep time.
	elif not wanted:
		_speaker.stop()
