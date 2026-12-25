class_name LullBoothRemote
extends Prop
## The box with a line to the radio station. Throw the switch and the operator answers, and
## what the stage does goes out over the air.

var is_open := false

var _switch: Node3D
var _handle: Interactable
var _lamps: Array[MeshInstance3D] = []
var _voice: Voice
var _needle: Node3D
var _band: LullBand
var _waiting := 0.0
var _said := false
var _hiss: AudioStreamPlayer3D


func _ready() -> void:
	words("LINE 44   TO THE NETWORK", 0.019, Vector3(0, 0.195, 0.125), Color("241b18"), "typed")
	for i: int in 3:
		_lamps.append(ball(0.011, Vector3(-0.12 + i * 0.12, 0.115, 0.122), "#3a2417 r0.3"))
		words(["READY", "ON AIR", "FAULT"][i], 0.014, Vector3(-0.12 + i * 0.12, 0.082, 0.1215), Color("d9c49a"), "sign")
	cylinder(0.052, 0.006, Vector3(0.1, -0.0, 0.122), "#c77a55 r0.3 m0.9").rotation.x = PI / 2.0
	cylinder(0.047, 0.007, Vector3(0.1, -0.0, 0.1225), "#efe6cc r0.5 g0.25").rotation.x = PI / 2.0
	_needle = pivot(Vector3(0.1, -0.025, 0.127))
	box(Vector3(0.002, 0.055, 0.001), Vector3(0, 0.026, 0), "#a8321f r0.5", _needle)
	rounded(Vector3(0.05, 0.09, 0.01), 0.004, Vector3(-0.1, 0.0, 0.124), "#17130f r0.24")
	_switch = pivot(Vector3(-0.1, 0.0, 0.128))
	cylinder(0.006, 0.055, Vector3(0, 0.0, 0.026), "#c9c8c4 r0.25 m1", _switch).rotation.x = PI / 2.0
	ball(0.013, Vector3(0, 0, 0.055), "#d9694f r0.4", _switch)
	_handle = handle("", Vector3(0.42, 0.5, 0.16), Vector3(0, 0, 0.09), func(_by: Player) -> void: throw(not is_open))
	_voice = Voice.add_to(self, Vector3(-0.08, -0.17, 0.14))
	_hiss = loop("loop_jazz_booth_line", Vector3(-0.08, -0.17, 0.14), -30.0, 5.0)
	_show()
	FloorManager.when_complete(func() -> void: _band = LullBand.of(self))


func throw(now: bool) -> void:
	is_open = now
	_said = false
	_waiting = 0.0
	sound("jazz_booth_switch", _switch.position, -6.0)
	LullBoothSign.light(self, &"line", now)
	_voice.quiet()
	_voice.speak("jazz_booth/op_ready" if now else "jazz_booth/op_off")
	if now:
		_hiss.play()
		fact("jazz_booth_on_air")
	else:
		_hiss.stop()
	_show()


func _show() -> void:
	_handle.prompt = "Close the line" if is_open else "Open the line to the radio station"
	_switch.rotation.x = -0.5 if is_open else 0.5
	_lamps[0].set_surface_override_material(0, Blocks.material("#ffb050 r0.3 g1.6" if not is_open else "#3a2417 r0.3"))
	_lamps[1].set_surface_override_material(0, Blocks.material("#ff4a30 r0.3 g2.4" if is_open else "#3a1410 r0.3"))
	_needle.rotation.z = 0.7


func _process(delta: float) -> void:
	if not is_open:
		return
	var on := _band != null and _band.playing
	var desk := LullBoothConsole.near(self)
	_needle.rotation.z = lerpf(_needle.rotation.z, 0.7 - 1.4 * (desk.needle if desk != null else 0.0), 0.3)
	if _said or _voice.is_speaking():
		return
	_waiting += delta
	if _waiting > 9.0:
		_said = true
		_voice.speak("jazz_booth/op_music" if on else "jazz_booth/op_quiet")
