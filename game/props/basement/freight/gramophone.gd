extends Prop
## A gramophone among the oversize goods. Wind it and it plays, slower and slower.

const Pieces := preload("res://game/props/mall/pieces.gd")
const TUNE := "loop_hotel_waltz"

var _disc: Node3D
var _crank: Node3D
var _speaker: AudioStreamPlayer3D
var _wound := 0.0


func _ready() -> void:
	_disc = pivot(Vector3(0, 0.287, 0.02))
	part(Pieces.of("horn_gramophone", "Record"), Vector3.ZERO, _disc)
	_crank = pivot(Vector3(0.21, 0.16, 0.05))
	part(Pieces.of("horn_gramophone", "Crank"), Vector3.ZERO, _crank)
	_speaker = loop(TUNE, Vector3(0, 0.75, 0.2), -7.0, 30.0)
	handle("Wind the gramophone", Vector3(0.6, 0.95, 0.6), Vector3(0, 0.5, 0), func(_player: Player) -> void:
		if _wound > 12.0:
			_wound = 0.0
			return
		_wound = 48.0
		sound("hotel_wind", _crank.position, -8.0)
		_crank.create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x + TAU * 3.0, 1.8)
		_speaker.play())


func _process(delta: float) -> void:
	if _wound <= 0.0:
		if _speaker.playing:
			_speaker.stop()
		return
	_wound -= delta
	var pace := clampf(_wound / 12.0, 0.0, 1.0)
	_speaker.pitch_scale = lerpf(0.45, 0.94, pace) # It never quite reaches the right speed.
	_disc.rotation.y -= delta * 8.0 * maxf(pace, 0.15)
