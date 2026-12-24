extends Prop
## A wooden radio with three stops on the dial: off, a dance band, and the
## weather for the upper floors.

const LINES := 5

var stop := 0

var _band: AudioStreamPlayer3D
var _static: AudioStreamPlayer3D
var _voice: Voice
var _needle: Node3D
var _glow: MeshInstance3D
var _handle: Interactable
var _next := 1


func _ready() -> void:
	remember()
	_band = loop("loop_hotel_lib_band", Vector3(0, 0.2, 0.1), -9.0, 13.0)
	_static = loop("loop_hotel_lib_static", Vector3(0, 0.2, 0.1), -26.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.1), -6.0)
	_voice.said.connect(func(_id: String) -> void: _speak_later())
	_glow = box(Vector3(0.16, 0.035, 0.002), Vector3(0, 0.105, 0.098), "#ffcf80 g1.4")
	_needle = pivot(Vector3(0, 0.105, 0.1))
	box(Vector3(0.002, 0.034, 0.002), Vector3.ZERO, "#a02020", _needle)
	for side: float in [-1.0, 1.0]:
		cylinder(0.017, 0.02, Vector3(side * 0.09, 0.05, 0.1), "hotel_gold").rotation.x = PI / 2.0
	_handle = handle("", Vector3(0.34, 0.38, 0.12), Vector3(0, 0.2, 0.07), func(_player: Player) -> void:
		sound("hotel_lib_dial" if stop != 2 else "switch", Vector3(0, 0.1, 0.1), -12.0)
		tune((stop + 1) % 3))
	tune(0)


func capture() -> Variant:
	return stop


func restore(state: Variant) -> void:
	tune(int(state))


func tune(to: int) -> void:
	stop = to
	_handle.prompt = ["Turn on the radio", "Turn the dial", "Turn off the radio"][to]
	_glow.visible = to > 0
	_needle.visible = to > 0
	create_tween().tween_property(_needle, "position:x", 0.045 if to == 2 else -0.04, 0.4)
	for speaker: AudioStreamPlayer3D in [_band, _static]:
		var wanted := to == 1 and speaker == _band or to == 2 and speaker == _static
		if wanted and is_inside_tree():
			speaker.play()
		else:
			speaker.stop()
	if to == 2:
		_speak_later(1.5)
	elif _voice.is_speaking():
		_voice.quiet()


func _speak_later(seconds := 4.0) -> void:
	await get_tree().create_timer(seconds, false).timeout
	if stop == 2 and not _voice.is_speaking():
		_voice.speak("hotel_library/radio_%d" % _next)
		_next = _next % LINES + 1
