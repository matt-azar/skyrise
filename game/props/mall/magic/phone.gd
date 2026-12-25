extends Prop
## The office phone. It plays the mall's recorded messages.

const Pieces := preload("res://game/props/mall/pieces.gd")
const REST := Vector3(0, 0.118, -0.052)

var _receiver: Node3D
var _voice: Voice
var _handle: Interactable
var _off := false
var _idle := 0


func _ready() -> void:
	part(Pieces.of("mall_phone", "Peach"), Vector3.ZERO)
	_receiver = pivot(REST)
	part(Pieces.of("mall_phone", "PeachReceiver"), Vector3.ZERO, _receiver)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0), -4.0)
	_handle = handle("Pick up the phone", Vector3(0.24, 0.14, 0.26), Vector3(0, 0.06, 0), func(_player: Player) -> void: _lift(not _off))


func _lift(up: bool) -> void:
	_off = up
	sound("click", Vector3.ZERO, -8.0)
	_handle.prompt = "Hang up" if up else "Pick up the phone"
	var tween := create_tween().set_parallel()
	tween.tween_property(_receiver, "position", Vector3(-0.02, 0.36, 0.1) if up else REST, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_receiver, "rotation", Vector3(0.9, 0.3, 0.2) if up else Vector3.ZERO, 0.3)
	if not up:
		_voice.quiet()
	else:
		_voice.speak("mall_magic/phone_%d" % (_idle % 3))
		_idle += 1
