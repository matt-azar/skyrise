extends Prop
## The sounds of the orchard before day.

var _air: AudioStreamPlayer3D
var _near := false


func _ready() -> void:
	_air = loop("loop_rome_brutus_night", Vector3(0, 2.0, 0), -9.0, 13.0)
	_air.unit_size = 6.0


func _process(_delta: float) -> void:
	var near := RomeBrutusModels.player_near(self, 13.0)
	if near != _near:
		_near = near
		if near:
			_air.play()
		else:
			_air.stop()
