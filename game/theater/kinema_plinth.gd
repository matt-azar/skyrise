extends Prop
## The place kept for a machine that has not been invented. It is empty, and a
## little warm.

const TOP := 0.96

var _hum: AudioStreamPlayer3D
var _touches := 0


func _ready() -> void:
	handle("Touch the plinth", Vector3(0.52, 0.12, 0.52), Vector3(0, TOP, 0), _touch)
	_hum = loop("loop_projector", Vector3(0, 0.4, 0), -34.0, 2.2) # Only from very near.
	_hum.pitch_scale = 0.4
	lamp(Vector3(0, 1.9, 0.2), Color(1.0, 0.88, 0.7), 0.6, 1.7)
	Blocks.light_from_probes(self)


func _touch(_by: Player) -> void:
	_touches += 1
	sound("tile", Vector3(0, TOP, 0), -22.0, 0.5)
	if _touches == 3:
		_hum.play()
		Captions.say(self, "Something inside has started.")
		fact("empty_plinth")
	elif _touches < 3:
		Captions.say(self, "It is warm.")
	else:
		_hum.stop()
		_touches = 0
		Captions.say(self, "It has stopped.")
