extends Prop
## The office phone. It has a dial tone, and now and then a caller.

const Kit := preload("res://game/props/mall/magic/kit.gd")

var ringing := false

var _receiver: Node3D
var _bell: AudioStreamPlayer3D
var _voice: Voice
var _handle: Interactable
var _lamp: MeshInstance3D
var _off := false
var _idle := 0


func _ready() -> void:
	add_to_group(&"mall_magic_phone")
	var join := Kit.Join.new()
	join.rounded(Vector3(0.2, 0.05, 0.21), 0.012, Vector3(0, 0.026, 0), "#e2bda4 r0.4")
	for i: int in 12:
		join.rounded(Vector3(0.02, 0.008, 0.016), 0.003, Vector3(0.02 + (i % 3) * 0.028, 0.054, -0.05 + (i / 3) * 0.024), "#f6ead8 r0.5")
	part(join.done(), Vector3.ZERO)
	_lamp = ball(0.008, Vector3(0.05, 0.053, 0.07), "#401010 r0.3")
	_receiver = pivot(Vector3(-0.055, 0.066, 0))
	var ear := Kit.Join.new()
	ear.rounded(Vector3(0.042, 0.028, 0.2), 0.012, Vector3(0, 0.012, 0), "#e2bda4 r0.4")
	for side: float in [-1.0, 1.0]:
		ear.rounded(Vector3(0.05, 0.03, 0.052), 0.012, Vector3(0, -0.002, side * 0.078), "#e2bda4 r0.4")
	part(ear.done(), Vector3.ZERO, _receiver)
	_bell = loop("loop_mall_magic_phone", Vector3.ZERO, -6.0, 26.0)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0), -4.0)
	_handle = handle("Pick up the phone", Vector3(0.24, 0.14, 0.26), Vector3(0, 0.06, 0), func(_player: Player) -> void: _lift(not _off))


func start_ringing() -> void:
	if ringing or _off:
		return
	ringing = true
	_bell.play()
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#ff3020 g3"))
	_handle.prompt = "Answer the phone"
	await get_tree().create_timer(45.0, false).timeout
	_stop_ringing()


func _stop_ringing() -> void:
	ringing = false
	_bell.stop()
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#401010 r0.3"))
	if not _off:
		_handle.prompt = "Pick up the phone"


func _lift(up: bool) -> void:
	_off = up
	var called := ringing
	_stop_ringing()
	sound("click", Vector3.ZERO, -8.0)
	_handle.prompt = "Hang up" if up else "Pick up the phone"
	var tween := create_tween().set_parallel()
	tween.tween_property(_receiver, "position", Vector3(-0.02, 0.36, 0.1) if up else Vector3(-0.055, 0.066, 0), 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_receiver, "rotation", Vector3(0.9, 0.3, 0.2) if up else Vector3.ZERO, 0.3)
	if not up:
		_voice.quiet()
	elif called:
		_voice.speak("mall_magic/phone_report")
	else:
		_voice.speak("mall_magic/phone_%d" % (_idle % 3))
		_idle += 1
