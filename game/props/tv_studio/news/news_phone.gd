extends Prop
## A push-button desk phone. On some of them somebody is waiting to be
## picked up, and the lamp is lit. After that there is only a dial tone.

## Voice lines that callers say, one for each call. They are heard in turn.
@export var calls: Array = []
@export var shell := "#d9cfb8 r0.35"

## How many of the calls have been heard.
var heard := 0

var _receiver: Node3D
var _handle: Interactable
var _voice: Voice
var _tone: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _off := false


func _ready() -> void:
	remember()
	_receiver = pivot(TelephoneParts.REST.origin)
	TelephoneParts.body(self, "keys", shell.get_slice(" ", 0))
	TelephoneParts.handset(_receiver, shell.get_slice(" ", 0))
	tube([Vector3(-0.088, 0.107, -0.04), Vector3(-0.15, 0.03, -0.02), Vector3(-0.16, 0.008, 0.04), Vector3(-0.12, 0.012, 0.09), Vector3(-0.08, 0.02, 0.06)], 0.005, shell)
	_lamp = box(Vector3(0.012, 0.004, 0.012), Vector3(0.062, 0.079, 0.018), "#4a1410 r0.3")
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0), 1.0)
	_voice.earshot = 4.0
	_tone = loop("loop_tv_dial", Vector3(0, 0.2, 0), -20.0, 3.0)
	_handle = handle("Pick up the phone", Vector3(0.26, 0.2, 0.26), Vector3(0, 0.1, 0), _use)
	_light(is_call_waiting())
	set_process(false)


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = int(state)
	_light(is_call_waiting())


func is_call_waiting() -> bool:
	return heard < calls.size()


func _use(_player: Player) -> void:
	if _off:
		_hang_up()
		return
	_off = true
	sound("tv_handset", Vector3.ZERO, -6.0)
	_lift(true)
	_handle.prompt = "Hang up"
	set_process(true)
	if is_call_waiting():
		_voice.speak("tv_news/" + String(calls[heard]))
		heard += 1
		_light(false)
		fact("tv_phone")
	else:
		_tone.play()


func _hang_up() -> void:
	_off = false
	_voice.quiet()
	_tone.stop()
	sound("tv_handset", Vector3.ZERO, -8.0, 0.9)
	_lift(false)
	_handle.prompt = "Pick up the phone"
	_light(is_call_waiting())
	set_process(false)


func _lift(up: bool) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_receiver, "position", Vector3(0.02, 0.24, 0.04) if up else TelephoneParts.REST.origin, 0.25)
	tween.tween_property(_receiver, "rotation", Vector3(0.5, 0.35, 0.5) if up else Vector3.ZERO, 0.25)


func _light(lit: bool) -> void:
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a2a g3" if lit else "#4a1410 r0.3"))


## Only while the receiver is up.
func _process(_delta: float) -> void:
	var listener := get_viewport().get_camera_3d()
	if listener != null and listener.global_position.distance_to(global_position) > 3.4:
		_hang_up() # Nobody walks off with a phone at their ear.
	elif not _voice.is_speaking() and not _tone.playing:
		_tone.play()
