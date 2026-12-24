extends Prop
## The canteen's radio. It has a dance band, the weather for visitors, and something else.

const STATIONS: Array[String] = ["The dance band", "The weather, for visitors", "Something else"]

var on := false
var station_number := 0

var _music: AudioStreamPlayer3D
var _static: AudioStreamPlayer3D
var _voice: Voice
var _needle: Node3D
var _dial: MeshInstance3D
var _switch: Interactable
var _knobs: Array[Node3D] = []
var _wait := 0.0
var _said := 0


func _ready() -> void:
	remember()
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.38, 0.23, 0.17), 0.035, "#6b3f2a r0.25"), Vector3(0, 0.12, 0)], [LabTalksKit.soft(Vector3(0.34, 0.1, 0.01), 0.004, "#b59a68 r0.95"), Vector3(0, 0.165, 0.083)],
		[LabTalksKit.box(Vector3(0.34, 0.004, 0.006), "brass"), Vector3(0, 0.108, 0.088)], [LabTalksKit.pipe(0.02, 0.01, LabTalksKit.RUBBER, 8), Vector3(-0.14, 0.004, 0.05)], [LabTalksKit.pipe(0.02, 0.01, LabTalksKit.RUBBER, 8), Vector3(0.14, 0.004, 0.05)]]), Vector3.ZERO)
	for i: int in 7:
		box(Vector3(0.33, 0.003, 0.004), Vector3(0, 0.128 + i * 0.0125, 0.0895), "#8a6f44 r0.7")
	_dial = part(LabTalksKit.printed("radio", 0.056), Vector3(0, 0.068, 0.0865))
	_needle = pivot(Vector3(0, 0.068, 0.0885))
	box(Vector3(0.0015, 0.05, 0.001), Vector3.ZERO, "#ff5a3a g1", _needle)
	for side: float in [-1.0, 1.0]:
		var knob := pivot(Vector3(side * 0.145, 0.068, 0.0865))
		part(LabTalksKit.knob(0.032), Vector3.ZERO, knob)
		_knobs.append(knob)
	_switch = handle("", Vector3(0.1, 0.1, 0.08), Vector3(-0.145, 0.07, 0.11), func(_player: Player) -> void:
		sound("lab_talks_switch", Vector3(-0.145, 0.07, 0.09), -10.0)
		on = not on
		_show())
	handle("Turn the dial", Vector3(0.17, 0.1, 0.08), Vector3(0.1, 0.07, 0.11), func(_player: Player) -> void:
		station_number = (station_number + 1) % STATIONS.size()
		sound("lab_talks_stopwatch", Vector3(0.145, 0.07, 0.09), -14.0, 0.7)
		if on:
			Captions.say(self, STATIONS[station_number] + ".", 1.6)
		_show())
	_music = loop("loop_lab_talks_radio", Vector3(0, 0.15, 0.08), -9.0, 13.0)
	_static = loop("loop_lab_talks_static", Vector3(0, 0.15, 0.08), -20.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 0.15, 0.08), -3.0)
	_voice.earshot = 6.0
	_show()


func capture() -> Variant:
	return {"on": on, "station": station_number}


func restore(state: Variant) -> void:
	on = bool(state.get("on", false))
	station_number = clampi(int(state.get("station", 0)), 0, STATIONS.size() - 1)
	_show()


func _show() -> void:
	_switch.prompt = "Turn off the radio" if on else "Turn on the radio"
	_needle.position.x = [-0.108, 0.0, 0.108][station_number]
	_knobs[0].rotation.z = -0.8 if on else 0.8
	_knobs[1].rotation.z = 0.9 - station_number * 0.9
	_needle.visible = on
	if _voice.is_speaking():
		_voice.quiet()
	_wait = 1.2 if station_number == 1 else 6.0
	for speaker: AudioStreamPlayer3D in [_music, _static]:
		speaker.stop()
	if on and is_inside_tree():
		_static.volume_db = -14.0 if station_number == 2 else -30.0
		_static.play()
		if station_number == 0:
			_music.play()
	set_process(on and station_number > 0)


func _process(delta: float) -> void:
	if LabTalksKit.distance(self) > 8.0 or _voice.is_speaking():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if station_number == 1:
		_voice.speak("lab_talks/a_weather_%d" % (1 + _said % 3))
		_said += 1
		_wait = 5.0 if _said % 3 == 0 else 0.8
	else:
		_wait = randf_range(9.0, 17.0)
		sound("lab_talks_visitor_%d" % randi_range(1, 3), Vector3(0, 0.15, 0.08), -13.0)
