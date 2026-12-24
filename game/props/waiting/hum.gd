extends Prop
## A place's own sound. When the counter closes for the night, some of it stops.

@export var tone := ""
@export var volume := -14.0
@export var reach := 16.0
## How much of it goes once the hall is at rest.
@export var rests := 0.0

var _speaker: AudioStreamPlayer3D
var _loud := 1.0


func _ready() -> void:
	_speaker = loop(tone, Vector3.ZERO, volume, reach)
	_speaker.unit_size = reach * 0.45
	_speaker.autoplay = true
	set_process(rests > 0.0)


func _process(delta: float) -> void:
	var bureau := WaitingBureau.of(self)
	var wanted := 1.0 - rests if bureau != null and bureau.is_quiet else 1.0
	if not is_equal_approx(_loud, wanted):
		_loud = move_toward(_loud, wanted, delta / 6.0)
		_speaker.volume_linear = db_to_linear(volume) * _loud
