extends Prop
## The radio Dr. Halasz kept for music. Three stations, and one place between them.

const STATIONS: Array[String] = ["loop_lab_signals_radio_piano", "loop_lab_signals_radio_waltz", "loop_lab_signals_radio_late", ""]
const PLACES: Array[float] = [-0.07, -0.01, 0.055, 0.09]
const NAMES: Array[String] = ["a piano", "a waltz", "something late at night", "between stations"]

var on := false
var tuned := 0
var _speaker: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _needle: Node3D
var _knobs: Array[Node3D] = []
var _power: Interactable
var _dial: Interactable
var _glow: MeshInstance3D


func _ready() -> void:
	remember()
	_glow = part(LabSignalsKit.panel("radio"), Vector3(0.115, 0.185, 0.1085))
	_needle = pivot(Vector3(0.115, 0.185, 0.111))
	box(Vector3(0.002, 0.045, 0.002), Vector3(0, 0.008, 0), "#a81f6b r0.4", _needle)
	for x: float in [0.045, 0.185]:
		_knobs.append(LabSignalsKit.knob(self, Vector3(x, 0.075, 0.108), 0.022, self, "#5a2f1c r0.3"))
	_speaker = loop(STATIONS[0], Vector3(-0.12, 0.13, 0.1), -9.0, 13.0)
	_hiss = loop("loop_lab_signals_sky", Vector3(-0.12, 0.13, 0.1), -26.0, 6.0)
	_power = handle("", Vector3(0.09, 0.09, 0.09), Vector3(0.045, 0.075, 0.13), func(_player: Player) -> void:
		on = not on
		sound("lab_signals_switch", Vector3(0.05, 0.08, 0.1), -10.0, 0.8)
		_show())
	_power.name = "Power"
	_dial = handle("", Vector3(0.09, 0.09, 0.09), Vector3(0.185, 0.075, 0.13), func(_player: Player) -> void:
		tuned = (tuned + 1) % STATIONS.size()
		sound("lab_signals_detent", Vector3(0.18, 0.08, 0.1), -10.0)
		_show())
	_dial.name = "Dial"
	_show()


func _show() -> void:
	_power.prompt = "Turn the radio off" if on else "Turn the radio on"
	_dial.prompt = "Tune: %s" % NAMES[tuned]
	_needle.position.x = 0.115 + PLACES[tuned]
	_knobs[0].rotation.z = -0.9 if on else 0.9
	_knobs[1].rotation.z = 1.2 - tuned * 0.8
	var music := on and not STATIONS[tuned].is_empty()
	if is_inside_tree():
		if music:
			_speaker.stream = Sounds.stream(STATIONS[tuned])
			_speaker.play()
		else:
			_speaker.stop()
		_hiss.playing = on
	_hiss.volume_db = -26.0 if music else -15.0
	var lamp_paint := LabSignalsKit.picture("panels")
	if on:
		var warm := lamp_paint.duplicate() as StandardMaterial3D
		warm.emission_energy_multiplier = 0.9
		_glow.set_surface_override_material(0, warm)
	else:
		_glow.set_surface_override_material(0, lamp_paint)


func capture() -> Variant:
	return {"on": on, "tuned": tuned}


func restore(state: Variant) -> void:
	on = bool(state.get("on", false))
	tuned = clampi(int(state.get("tuned", 0)), 0, STATIONS.size() - 1)
	_show()
