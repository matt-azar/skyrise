extends Prop
## A push-button desk phone. Some of them ring now and then, and there is
## somebody on the line. Otherwise it is only a dial tone.

const REST := Vector2(50.0, 130.0)
const RINGS := 5
const NEAR := 12.0

static var _someone_rings := false

## Voice lines that callers say, one for each call. Without any it never rings.
@export var calls: Array = []
## A line heard on picking it up when it is not ringing.
@export var waiting := ""
@export var shell := "#d9cfb8 r0.35"

var ringing := false

var _receiver: Node3D
var _handle: Interactable
var _voice: Voice
var _tone: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _wait := 0.0
var _rung := 0
var _next := 0
var _off := false


func _ready() -> void:
	_receiver = pivot(Vector3(0, 0.098, -0.045))
	rounded(Vector3(0.2, 0.024, 0.032), 0.011, Vector3(0, 0.022, 0), shell, _receiver)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.052, 0.034, 0.05), 0.014, Vector3(side * 0.082, 0, 0), shell, _receiver)
	tube([Vector3(-0.1, 0.09, -0.04), Vector3(-0.15, 0.03, -0.02), Vector3(-0.16, 0.008, 0.04), Vector3(-0.12, 0.012, 0.09), Vector3(-0.08, 0.02, 0.06)], 0.005, shell)
	_lamp = box(Vector3(0.012, 0.004, 0.012), Vector3(0.075, 0.073, 0.05), "#4a1410 r0.3")
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0), 1.0)
	_voice.earshot = 4.0
	_tone = loop("loop_tv_dial", Vector3(0, 0.2, 0), -20.0, 3.0)
	_handle = handle("Pick up the phone", Vector3(0.26, 0.2, 0.26), Vector3(0, 0.1, 0), _use)
	_next = absi(hash(str(global_position.snapped(Vector3.ONE * 0.1)))) % maxi(calls.size(), 1)
	_wait = randf_range(REST.x, REST.y) * 0.5


func _exit_tree() -> void:
	if ringing:
		_someone_rings = false


## Starts ringing, if no other phone is.
func ring() -> void:
	if calls.is_empty() or _off or ringing or _someone_rings:
		return
	ringing = true
	_someone_rings = true
	_rung = 0
	_wait = 0.0
	_handle.prompt = "Answer the phone"


func _use(_player: Player) -> void:
	if _off:
		_hang_up()
		return
	_off = true
	sound("tv_handset", Vector3.ZERO, -6.0)
	_lift(true)
	_handle.prompt = "Hang up"
	if ringing:
		_stop_ringing()
		_voice.speak("tv_news/" + String(calls[_next % calls.size()]))
		_next += 1
		fact("tv_phone")
	elif not waiting.is_empty():
		_voice.speak("tv_news/" + waiting)
	else:
		_tone.play()


func _hang_up() -> void:
	_off = false
	_voice.quiet()
	_tone.stop()
	sound("tv_handset", Vector3.ZERO, -8.0, 0.9)
	_lift(false)
	_handle.prompt = "Pick up the phone"
	_wait = randf_range(REST.x, REST.y)


func _stop_ringing() -> void:
	ringing = false
	_someone_rings = false
	_light(false)


func _lift(up: bool) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_receiver, "position", Vector3(0.02, 0.24, 0.04) if up else Vector3(0, 0.098, -0.045), 0.25)
	tween.tween_property(_receiver, "rotation", Vector3(0.5, 0.35, 0.5) if up else Vector3.ZERO, 0.25)


func _light(lit: bool) -> void:
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a2a g3" if lit else "#4a1410 r0.3"))


func _process(delta: float) -> void:
	if _off:
		var listener := get_viewport().get_camera_3d()
		if listener != null and listener.global_position.distance_to(global_position) > 3.4:
			_hang_up() # Nobody walks off with a phone at their ear.
		elif not _voice.is_speaking() and not _tone.playing:
			_tone.play()
		return
	if calls.is_empty():
		return
	_wait -= delta
	if ringing:
		_receiver.rotation.z = sin(Time.get_ticks_msec() * 0.09) * 0.012 if _wait > 2.2 else 0.0
		_light(_wait > 2.2)
		if _wait <= 0.0:
			_rung += 1
			if _rung > RINGS:
				_stop_ringing()
				_handle.prompt = "Pick up the phone"
				_wait = randf_range(REST.x, REST.y)
				return
			_wait = 4.0
			sound("tv_ring", Vector3.ZERO, -8.0)
	elif _wait <= 0.0:
		var eye := get_viewport().get_camera_3d()
		if eye != null and eye.global_position.distance_to(global_position) < NEAR:
			ring()
		_wait = maxf(_wait, 8.0) if not ringing else 0.0
