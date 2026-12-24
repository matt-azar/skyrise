extends Prop
## A valve radio. Between the stations there is only static, and the stations
## have not noticed that nobody is listening.

const LOW := 54.0
const HIGH := 160.0
const WIDTH := 0.27 # How far the pointer travels.
const HINT := "[A] [D]  Turn the dial      [Space]  %s      [Esc]  Step away"
## Spoken stations say their lines in order, with a pause between.
const TALK: Dictionary[String, Array] = {
	"count": ["count_1", "count_2", "count_3", "count_4", "count_5", "count_6", "count_7", "count_8", "count_9"],
	"weather": ["weather_1", "weather_2", "weather_3", "weather_4", "weather_5", "weather_6"],
}
const STATIONS: Dictionary[String, float] = {"count": 66.0, "band": 88.0, "weather": 112.0, "carrier": 131.0, "here": 149.0}

var on := false
var dial := 74.0

var _line: Dictionary = {"count": 0, "weather": 0}
var _wait := 1.0
var _warm := 0.0 # Valves take a moment.
var _static: AudioStreamPlayer3D
var _band: AudioStreamPlayer3D
var _carrier: AudioStreamPlayer3D
var _here: AudioStreamPlayer3D
var _voice: Voice
var _pointer: Node3D
var _tuner: Node3D
var _switch: Node3D
var _glow: StandardMaterial3D
var _switch_handle: Interactable
var _station: PropStation


func _ready() -> void:
	remember()
	var at := Vector3(0, 0.2, 0.1)
	_static = loop("loop_penthouse_static", at, 0.0, 16.0)
	_band = loop("loop_penthouse_band", at, 0.0, 16.0)
	_carrier = loop("loop_penthouse_carrier", at, 0.0, 16.0)
	_here = loop("loop_penthouse_carrier", at, 0.0, 16.0)
	_here.stream = null
	_voice = Voice.add_to(self, at)
	_voice.max_distance = 16.0
	_voice.unit_size = 3.0
	_voice.said.connect(func(_id: String) -> void: _wait = 1.6)
	_build()
	_show()


func capture() -> Variant:
	return {"on": on, "dial": dial}


func restore(state: Variant) -> void:
	on = state.on
	dial = state.dial
	_warm = 1.0 if on else 0.0
	_show()


## How well a station comes in, from 0 to 1.
func strength(id: String) -> float:
	return clampf(1.35 - absf(dial - STATIONS[id]) / 2.6, 0.0, 1.0)


func _process(delta: float) -> void:
	_warm = move_toward(_warm, 1.0 if on else 0.0, delta * (0.5 if on else 3.0))
	if _station.in_use():
		var turn := _station.stick().x
		if absf(turn) > 0.1:
			dial = clampf(dial + turn * delta * 14.0, LOW, HIGH)
			_pose()
	_glow.emission_energy_multiplier = _warm * 1.3
	_mix(delta)
	if not on and _warm <= 0.0:
		_silence()


func _mix(delta: float) -> void:
	var best := 0.0
	for id: String in STATIONS:
		best = maxf(best, strength(id))
	_level(_static, (1.0 - best * 0.88) * 0.32)
	_level(_band, strength("band") * 0.55)
	_level(_carrier, strength("carrier") * 0.5)
	_listen_in()
	_speak(delta)


func _level(speaker: AudioStreamPlayer3D, loud: float) -> void:
	speaker.volume_linear = loud * _warm
	if not speaker.playing:
		speaker.play()


## The last station is this room, a few seconds ago.
func _listen_in() -> void:
	var player := get_tree().get_first_node_in_group(PenthouseRecords.PLAYER)
	var loud := strength("here")
	if loud <= 0.0 or player == null or not player.call(&"is_playing"):
		if _here.playing:
			_here.stop()
		return
	var from := maxf(float(player.call(&"seconds")) - 3.5, 0.0)
	var song := PenthouseRecords.music(player.get(&"disc"))
	if _here.stream != song:
		_here.stream = song
	_here.volume_linear = loud * _warm * 0.5
	_here.pitch_scale = float(player.get(&"rpm")) / float(PenthouseRecords.find(player.get(&"disc")).rpm)
	if not _here.playing or absf(_here.get_playback_position() - from) > 2.0:
		_here.play(from)


func _speak(delta: float) -> void:
	var now := ""
	for id: String in TALK:
		if strength(id) > 0.0:
			now = id
	if now.is_empty() or _warm < 0.6:
		if _voice.is_speaking():
			_voice.quiet()
		return
	_voice.volume_linear = strength(now) * _warm * 1.3
	_voice.earshot = 7.0 if strength(now) > 0.5 else 0.0
	if _voice.is_speaking():
		return
	_wait -= delta
	if _wait <= 0.0:
		var lines: Array = TALK[now]
		_voice.speak("penthouse_listening/" + String(lines[_line[now] % lines.size()]))
		_line[now] = (_line[now] + 1) % lines.size()


func _silence() -> void:
	for speaker: AudioStreamPlayer3D in [_static, _band, _carrier, _here]:
		speaker.stop()
	if _voice.is_speaking():
		_voice.quiet()
	set_process(false)


func _flip(_player: Player = null) -> void:
	on = not on
	sound("click", Vector3(-0.11, 0.1, 0.13), -8.0, 0.8)
	if on:
		fact("penthouse_radio")
	_show()


func _show() -> void:
	set_process(true)
	_switch.rotation.z = -0.7 if on else 0.7
	_switch_handle.prompt = "Switch off" if on else "Switch on"
	_station.say_hint(HINT % ("Switch off" if on else "Switch on"))
	_pose()


func _pose() -> void:
	var part_way := inverse_lerp(LOW, HIGH, dial)
	_pointer.position.x = (part_way - 0.5) * WIDTH
	_tuner.rotation.z = -part_way * TAU * 1.6


func _build() -> void:
	_glow = (Blocks.material("#e8b468 r0.5") as StandardMaterial3D).duplicate() as StandardMaterial3D
	_glow.emission_enabled = true
	_glow.emission = Color("ffb050")
	var face := box(Vector3(0.32, 0.075, 0.004), Vector3(0, 0.185, 0.121), "#e8b468 r0.5")
	face.material_override = _glow
	for i: int in 12:
		var mark := LOW + 6.0 + i * 9.0
		var x := (inverse_lerp(LOW, HIGH, mark) - 0.5) * WIDTH
		box(Vector3(0.0015, 0.014 if i % 2 == 0 else 0.008, 0.001), Vector3(x, 0.197, 0.1236), "#2a1a10")
		if i % 2 == 0:
			words(str(int(mark * 10)), 0.012, Vector3(x, 0.212, 0.1236), Color("2a1a10"), "deco")
	words("HALCYON", 0.013, Vector3(0, 0.162, 0.1236), Color("5a3418"), "deco")
	_pointer = pivot(Vector3(0, 0.186, 0.125))
	box(Vector3(0.002, 0.05, 0.001), Vector3.ZERO, "#a02818", _pointer)
	_switch = pivot(Vector3(-0.11, 0.09, 0.125))
	_tuner = pivot(Vector3(0.11, 0.09, 0.125))
	for knob: Node3D in [_switch, _tuner]:
		lathe([Vector2(0.026, 0), Vector2(0.026, 0.012), Vector2(0.02, 0.024), Vector2(0, 0.024)], Vector3.ZERO, "#1a120c r0.25", knob).rotation.x = PI / 2.0
		box(Vector3(0.004, 0.016, 0.003), Vector3(0, 0.011, 0.024), "pent_brass", knob)
	_switch_handle = handle("", Vector3(0.09, 0.08, 0.06), Vector3(-0.11, 0.09, 0.15), _flip)
	_station = station("Tune the radio", "", Vector3(0.32, 0.12, 0.05), Vector3(0.02, 0.18, 0.14),
			Vector3(0, 0.36, 0.62), Vector3(0, 0.19, 0.1))
	_station.field_of_view = 50.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
			_flip())
