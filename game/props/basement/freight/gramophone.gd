extends Prop
## A gramophone among the oversize goods. Wind it and it plays, slower and slower.

const TUNE := "loop_hotel_waltz"

var _disc: Node3D
var _crank: Node3D
var _speaker: AudioStreamPlayer3D
var _wound := 0.0


func _ready() -> void:
	_disc = pivot(Vector3(0, 0.3, 0.02))
	var disc := FreightMesh.new()
	disc.look(0.0, 0.25).cyl(0.13, 0.006, Vector3.ZERO, "#141313", Vector3.ZERO, 24).look(0.0, 0.7).cyl(0.045, 0.007, Vector3.ZERO, "#a63a2c", Vector3.ZERO, 14).box(Vector3(0.05, 0.0075, 0.008), Vector3(0, 0, 0.02), "#d8d0bc")
	part(disc.mesh(), Vector3.ZERO, _disc)
	_crank = pivot(Vector3(0.21, 0.16, 0.05))
	tube([Vector3.ZERO, Vector3(0.06, 0, 0), Vector3(0.06, 0.08, 0), Vector3(0.11, 0.08, 0)], 0.007, "#a9abad r0.3 m0.8", _crank)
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
