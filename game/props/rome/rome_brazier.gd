extends RomeFlame
## An iron basket of coals. It is always lit.

var _crackle: AudioStreamPlayer3D


func _init() -> void:
	at = Vector3(0, 0.74, 0)
	height = 0.5
	usable = false
	energy = 0.0


func _ready() -> void:
	super()
	_crackle = loop("loop_rome_fire", at, -16.0, 10.0)
	_crackle.autoplay = true
	_crackle.play()
