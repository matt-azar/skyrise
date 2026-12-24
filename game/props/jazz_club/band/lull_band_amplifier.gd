class_name LullBandAmplifier
extends Prop
## The guitar's small amplifier. Off, the guitar is only as loud as its wood.

var on := true

var _light: MeshInstance3D
var _switch: Node3D
var _hum: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_light = ball(0.007, Vector3(-0.15, 0.432, 0.07), "#ff6a3c g3")
	_switch = pivot(Vector3(0.15, 0.43, 0.07))
	cylinder(0.0025, 0.018, Vector3(0, 0.004, 0), "#c9c8c4 r0.25 m1", _switch)
	_handle = handle("", Vector3(0.42, 0.1, 0.2), Vector3(0, 0.44, 0.03), func(_by: Player) -> void: _turn(not on, true))
	_hum = loop("loop_radio_hum", Vector3(0, 0.2, 0.1), -30.0, 4.0)
	FloorManager.when_complete(func() -> void: _turn(on))


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_turn(bool(state))


func _turn(now: bool, heard := false) -> void:
	on = now
	_light.visible = on
	_switch.rotation.x = -0.5 if on else 0.5
	_handle.prompt = "Turn the amplifier %s" % ("off" if on else "on")
	if on and is_inside_tree():
		_hum.play()
	else:
		_hum.stop()
	var band := LullBand.of(self)
	if band != null:
		band.amplified = on
	if heard:
		sound("bowling_dial_click", Vector3(0.15, 0.43, 0.07), -4.0, 0.8)
