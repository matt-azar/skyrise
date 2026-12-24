class_name HospitalNightRadio
extends Prop
## The night room's radio: a switch, and a needle to move along the dial. Between the
## stations there is the usual rushing, which is also somebody's favorite program.

const DIAL := Vector3(0, 0.43, 0.158)
const HALF := 0.17 ## How far the needle goes each way, in meters.
const REACH := 0.2 ## How near a station the needle has to be, where the dial runs from -1 to 1.
## Where on the dial, and a loop or the lines of a program.
const STATIONS: Array[Array] = [
	[-0.72, "loop_hotel_radio_music"], [-0.24, ""], [0.25, "loop_hospital_night_lullaby"], [0.72, "loop_hotel_lib_band"],
]
const LINES := 6

var on := false
var tuned := 0.25

var _station: PropStation
var _switch: Interactable
var _needle: Node3D
var _knobs: Array[Node3D] = []
var _dial: MeshInstance3D
var _dark_dial: MeshInstance3D
var _music: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _playing := -1
var _next := 0
var _pause := 0.0


func _ready() -> void:
	remember()
	_dark_dial = HospitalNight.picture(self, "panels", HospitalNight.PANELS.dial, Vector2(0.4, 0.11), DIAL)
	_dial = HospitalNight.picture(self, "panels", HospitalNight.PANELS.dial, Vector2(0.4, 0.11), DIAL + Vector3(0, 0, 0.0004), self, 0.9)
	_needle = pivot(DIAL + Vector3(0, 0, 0.003))
	box(Vector3(0.0028, 0.1, 0.0015), Vector3.ZERO, "#c02018 g0.7", _needle)
	for side: float in [-1.0, 1.0]:
		var knob := pivot(Vector3(side * 0.145, 0.315, 0.158))
		cylinder(0.024, 0.024, Vector3(0, 0, 0.012), "#efe6cc r0.3", knob).rotation.x = PI / 2.0
		box(Vector3(0.003, 0.016, 0.002), Vector3(0, 0.011, 0.025), "#17307f r0.4", knob)
		_knobs.append(knob)
	_music = loop(STATIONS[0][1], DIAL, -12.0, 13.0)
	_hiss = loop("loop_hotel_static", DIAL, -26.0, 9.0)
	_voice = Voice.add_to(self, DIAL, -7.0)
	_voice.earshot = 6.0
	_switch = handle("", Vector3(0.12, 0.12, 0.1), Vector3(-0.145, 0.315, 0.18), func(_player: Player) -> void:
		sound("switch", DIAL, -14.0)
		_set_on(not on))
	_station = station("Tune the radio", "[A] [D]  Turn the dial      [E]  On or off      [Q]  Step away", Vector3(0.44, 0.22, 0.09), Vector3(0.06, 0.4, 0.17), Vector3(0, 0.56, 0.72), Vector3(0, 0.38, 0.1))
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		if not on:
			_set_on(true))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			_set_on(not on)
			sound("switch", DIAL, -14.0)
		elif event.is_action_pressed(&"extra"):
			_station.leave())
	Hospital.listen_to(self, "loop_hospital_night_lullaby", "Very small people, playing very carefully.")
	_set_on(on)


func capture() -> Variant:
	return {"on": on, "tuned": tuned}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	tuned = clampf(float(from.get("tuned", tuned)), -1.0, 1.0)
	_set_on(bool(from.get("on", on)))


## The station the needle is on, or -1.
func nearest() -> int:
	for i: int in STATIONS.size():
		if absf(tuned - float(STATIONS[i][0])) < REACH:
			return i
	return -1


func _set_on(now: bool) -> void:
	on = now
	_switch.prompt = "Turn off the radio" if now else "Turn on the radio"
	_dial.visible = now
	_knobs[0].rotation.z = -0.9 if now else 0.9
	set_process(now)
	_playing = -1
	_music.stop()
	_voice.quiet()
	if now:
		_hiss.play()
		_tune()
	else:
		_hiss.stop()
	_place_needle()


func _process(delta: float) -> void:
	var turn := _station.stick().x
	if turn != 0.0:
		tuned = clampf(tuned + turn * delta * 0.45, -1.0, 1.0)
		_place_needle()
		_tune()
	if _playing >= 0 and String(STATIONS[_playing][1]).is_empty() and not _voice.is_speaking():
		_pause -= delta
		if _pause <= 0.0:
			_voice.speak("hospital_night/radio_%d" % (_next + 1))
			_next = (_next + 1) % LINES
			_pause = 4.0


func _place_needle() -> void:
	_needle.position.x = tuned * HALF
	_knobs[1].rotation.z = -tuned * 2.4


func _tune() -> void:
	var here := nearest()
	var clear := 0.0 if here < 0 else 1.0 - absf(tuned - float(STATIONS[here][0])) / REACH
	_hiss.volume_db = lerpf(-20.0, -40.0, clear)
	_music.volume_db = lerpf(-26.0, -11.0, sqrt(clear))
	_voice.volume_db = lerpf(-20.0, -6.0, sqrt(clear))
	if here == _playing:
		return
	_playing = here
	_music.stop()
	if _voice.is_speaking():
		_voice.quiet()
	_pause = 0.6
	if here >= 0 and not String(STATIONS[here][1]).is_empty():
		_music.stream = Sounds.stream(STATIONS[here][1])
		_music.play()
