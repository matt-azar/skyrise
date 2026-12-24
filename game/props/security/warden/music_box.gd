extends Prop
## A small music box by the bed. It stops when it has run down, or when nobody
## is near enough to hear it.

const SECONDS := 44.0
const HEARD := 12.0

var _lid: Node3D
var _drum: Node3D
var _tune: AudioStreamPlayer3D
var _handle: Interactable
var _left := 0.0


func _ready() -> void:
	rounded(Vector3(0.13, 0.05, 0.09), 0.006, Vector3(0, 0.025, 0), "pent_walnut")
	box(Vector3(0.114, 0.002, 0.074), Vector3(0, 0.051, 0), "#5a2a22 r0.95")
	_drum = pivot(Vector3(0.01, 0.052, 0))
	cylinder(0.011, 0.07, Vector3.ZERO, "hotel_brass", _drum).rotation.z = PI / 2.0
	for i: int in 16:
		var turn := i * 2.4
		ball(0.0016, Vector3(-0.03 + i * 0.004, cos(turn) * 0.0115, sin(turn) * 0.0115), "#efe0a8 r0.3 m0.8", _drum)
	_lid = pivot(Vector3(0, 0.051, -0.045))
	rounded(Vector3(0.13, 0.016, 0.09), 0.005, Vector3(0, 0.008, 0.045), "pent_walnut", _lid)
	box(Vector3(0.05, 0.001, 0.03), Vector3(0, 0.0165, 0.045), "hotel_brass", _lid)
	_tune = loop("loop_security_warden_music_box", Vector3(0, 0.06, 0), -8.0, HEARD)
	_handle = handle("Open the music box", Vector3(0.17, 0.15, 0.14), Vector3(0, 0.06, 0), func(_player: Player) -> void: _open(_left <= 0.0))
	set_process(false)


func _open(now: bool) -> void:
	_left = SECONDS if now else 0.0
	_handle.prompt = "Close the music box" if now else "Open the music box"
	if now:
		_tune.play()
	else:
		_tune.stop()
	sound("click", Vector3.ZERO, -14.0, 1.2)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", -1.7 if now else 0.0, 0.4)
	set_process(now)


func _process(delta: float) -> void:
	_left -= delta
	_drum.rotation.x += delta * 0.8
	_tune.pitch_scale = clampf(_left / 5.0, 0.55, 1.0) # It slows as the spring runs out.
	if _left <= 0.0 or get_viewport().get_camera_3d().global_position.distance_to(global_position) > HEARD:
		_open(false)
