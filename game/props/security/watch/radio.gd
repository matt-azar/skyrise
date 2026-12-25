extends Prop
## The two-way radio. Nine channels, and other rooms on some of them.

const CHANNELS := 9
const LINES := {1: "front_desk", 2: "garage", 4: "weather", 5: "workshop", 7: "pool", 8: "elevator"}
const ANSWERS := {1: "front_desk_back", 5: "workshop_back", 7: "pool_back"}
const HINT := "[A] [D]  Channel     [Space]  Hold to talk     Channel %d"

var channel := 1
var heard: Array[int] = []

var _station: PropStation
var _voice: Voice
var _static: AudioStreamPlayer3D
var _figure: Label3D
var _knob: Node3D
var _light: MeshInstance3D
var _mike: Node3D
var _talking := false
var _waited := 0


func _ready() -> void:
	remember()
	box(Vector3(0.09, 0.07, 0.004), Vector3(0.06, 0.18, 0.105), "#0b0f0e r0.3")
	_figure = words("1", 0.055, Vector3(0.06, 0.18, 0.109), Color("ffb45a"), "terminal")
	_knob = pivot(Vector3(0.18, 0.18, 0.105))
	cylinder(0.025, 0.024, Vector3(0, 0, 0.012), "#d9d0b6 r0.35", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.003), Vector3(0, 0.012, 0.025), "#a03020 r0.4", _knob)
	_light = ball(0.009, Vector3(0.06, 0.09, 0.106), "#3a1512 r0.4")
	words("TALK", 0.016, Vector3(0.1, 0.09, 0.106), Color("d9d0b6"), "sign")
	_mike = pivot(Vector3(0.38, 0.035, 0.12))
	rounded(Vector3(0.065, 0.09, 0.035), 0.012, Vector3.ZERO, "#1b1e1d r0.4", _mike).rotation.x = -PI / 2.0
	tube([Vector3(0.27, 0.05, 0.05), Vector3(0.32, 0.01, 0.12), Vector3(0.36, 0.01, 0.06), Vector3(0.38, 0.02, 0.08)], 0.004, "#1b1e1d r0.5")
	_voice = Voice.add_to(self, Vector3(-0.14, 0.14, 0.12), -4.0)
	_voice.earshot = 5.0
	_static = loop("loop_security_watch_static", Vector3(-0.14, 0.14, 0.1), -26.0, 6.0)
	_station = station("Use the two-way radio", "", Vector3(0.6, 0.3, 0.36), Vector3(0, 0.14, 0), Vector3(0.05, 0.4, 0.62), Vector3(0.05, 0.12, 0.05))
	_station.began.connect(func() -> void:
		_static.play()
		_tune(channel))
	_station.finished.connect(func() -> void:
		_static.stop()
		_waited += 1
		_talk(false)
		_voice.quiet())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0 and not _talking:
			_tune(posmod(channel - 1 + step, CHANNELS) + 1))
	set_process(false)
	_station.began.connect(set_process.bind(true))
	_station.finished.connect(set_process.bind(false))


func _tune(to: int) -> void:
	channel = to
	_figure.text = str(channel)
	_knob.rotation.z = -(channel - 1) * 0.55
	_station.say_hint(HINT % channel)
	_voice.quiet()
	sound("click", _knob.position, -10.0)
	_waited += 1
	var turn := _waited
	await get_tree().create_timer(1.3, false).timeout
	if turn != _waited or not _station.in_use() or not LINES.has(channel):
		return
	_speak(String(LINES[channel]))
	if channel not in heard:
		heard.append(channel)


func _speak(line: String) -> void:
	sound("security_watch_squelch", _voice.position, -12.0)
	_voice.speak("security_watch/" + line)


func _process(_delta: float) -> void:
	if _station.is_held() != _talking:
		_talk(_station.is_held())


func _talk(now: bool) -> void:
	if now == _talking:
		return
	_talking = now
	_light.mesh.surface_set_material(0, Blocks.material("#ff4a30 g3" if now else "#3a1512 r0.4"))
	sound("security_watch_squelch", _voice.position, -12.0, 1.3)
	if now:
		_voice.quiet()
		_static.stop()
		return
	if not _station.in_use():
		return
	_static.play()
	_waited += 1
	var turn := _waited
	await get_tree().create_timer(1.6, false).timeout
	if turn == _waited and _station.in_use():
		if ANSWERS.has(channel):
			_speak(String(ANSWERS[channel]))
		else:
			_station.say_hint("Nobody answers.     " + HINT % channel)


func capture() -> Dictionary:
	return {"channel": channel, "heard": heard.duplicate()}


func restore(state: Dictionary) -> void:
	channel = clampi(int(state.get("channel", 1)), 1, CHANNELS)
	heard.assign((state.get("heard", []) as Array).map(func(each: Variant) -> int: return int(each)))
	_figure.text = str(channel)
