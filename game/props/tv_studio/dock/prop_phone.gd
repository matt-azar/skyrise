extends Prop
## A prop telephone. It is not connected to anything.

var _receiver: Node3D
var _rest: Transform3D
var _handle: Interactable
var _is_up := false


func _ready() -> void:
	const SHELL := "#c9652a"
	TelephoneParts.body(self, "dial", SHELL)
	_receiver = pivot(TelephoneParts.REST.origin)
	TelephoneParts.handset(_receiver, SHELL)
	_rest = _receiver.transform
	_handle = handle("Pick up the phone", Vector3(0.28, 0.22, 0.26), Vector3(0, 0.1, 0), func(_by: Player) -> void:
		if _is_up:
			_hang_up()
		else:
			_lift())
	handle("Read the tag", Vector3(0.1, 0.06, 0.06), Vector3(0.14, 0.03, 0.08), func(_by: Player) -> void:
		Captions.say(self, "PROP. NOT CONNECTED."))
	box(Vector3(0.07, 0.002, 0.035), Vector3(0.14, 0.003, 0.08), "#e8dcae r0.9")


func _lift() -> void:
	_is_up = true
	_handle.prompt = "Hang up"
	sound("tv_attic_phone_up", Vector3.UP * 0.1, -4.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.from_euler(Vector3(0.5, 0.35, 0.9)), Vector3(0.06, 0.32, 0.1)), 0.3).set_trans(Tween.TRANS_SINE)


func _hang_up() -> void:
	_is_up = false
	_handle.prompt = "Pick up the phone"
	sound("tv_attic_phone_up", Vector3.UP * 0.1, -5.0, 0.85)
	create_tween().tween_property(_receiver, "transform", _rest, 0.25).set_trans(Tween.TRANS_SINE)
