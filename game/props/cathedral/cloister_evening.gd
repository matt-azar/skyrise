extends Prop
## What comes in through the arches: a thin wind, the last birds, the city a long way down.

var _air: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	_air = loop("loop_cathedral_cloister_evening", Vector3.ZERO, -14.0, 16.0)
	_air.unit_size = 6.0


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = 0.5
	var near := CathedralCloister.near(self, 14.0)
	if near and not _air.playing:
		_air.play()
	elif not near and _air.playing:
		_air.stop()
