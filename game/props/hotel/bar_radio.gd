extends Prop
## The wireless in The Long Hour. Its knob goes from a dance band, to a man
## reading the news, to off.

const LINES: PackedStringArray = ["weather", "names", "time", "guest", "band"]

enum { MUSIC, TALK, OFF }

var _mode := MUSIC
var _music: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _dial: StandardMaterial3D
var _needle: Node3D
var _knob: Node3D
var _next := 0


func _ready() -> void:
	remember()
	_dial = StandardMaterial3D.new()
	_dial.albedo_color = Color("f2d9a0")
	_dial.emission_enabled = true
	_dial.emission = Color(1.0, 0.7, 0.34)
	var face := box(Vector3(0.42, 0.13, 0.01), Vector3(0, 0.6, 0.182), "#f2d9a0")
	face.material_override = _dial
	for i: int in 13:
		box(Vector3(0.002, 0.03 if i % 3 == 0 else 0.016, 0.002), Vector3(-0.18 + i * 0.03, 0.628, 0.188), "#3a2010 r0.8")
	words("LISBON   HILVERSUM   ELSEWHERE   HERE", 0.0135, Vector3(0, 0.588, 0.1885), Color("3a2010"), "deco")
	_needle = pivot(Vector3(0, 0.6, 0.19))
	box(Vector3(0.003, 0.115, 0.002), Vector3.ZERO, "#c02018 g0.6", _needle)
	for frame: Array in [[Vector3(0.45, 0.012, 0.022), Vector3(0, 0.67, 0.182)], [Vector3(0.45, 0.012, 0.022), Vector3(0, 0.53, 0.182)], [Vector3(0.012, 0.15, 0.022), Vector3(-0.219, 0.6, 0.182)], [Vector3(0.012, 0.15, 0.022), Vector3(0.219, 0.6, 0.182)]]:
		box(frame[0], frame[1], "hotel_gold")
	for x: float in [-0.26, 0.26]:
		var knob := pivot(Vector3(x, 0.6, 0.19))
		cylinder(0.022, 0.026, Vector3.ZERO, "#2a1810 r0.3", knob).rotation.x = PI / 2.0
		box(Vector3(0.003, 0.018, 0.003), Vector3(0, 0.01, 0.014), "hotel_gold", knob)
		_knob = knob
	_music = loop("loop_hotel_dance_band", Vector3(0, 0.6, 0.2), -9.0, 17.0)
	_hiss = loop("loop_hotel_static", Vector3(0, 0.6, 0.2), -24.0, 10.0)
	_voice = Voice.add_to(self, Vector3(0, 0.6, 0.2), -6.0)
	_voice.earshot = 6.0
	_voice.said.connect(func(_id: String) -> void:
		await get_tree().create_timer(5.0, false).timeout
		if is_inside_tree() and _mode == TALK and not _voice.is_speaking():
			_read_out())
	handle("Turn the knob", Vector3(0.62, 0.24, 0.12), Vector3(0, 0.6, 0.2), func(_player: Player) -> void:
		sound("switch", Vector3(0, 0.6, 0.2), -14.0, 0.9)
		_tune((_mode + 1) % 3))
	_tune(_mode)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return _mode


func restore(state: Variant) -> void:
	_tune(int(state))


func _tune(mode: int) -> void:
	_mode = mode
	_dial.emission_energy_multiplier = 0.0 if mode == OFF else 0.9
	_needle.position.x = [-0.12, 0.13, 0.17][mode]
	_knob.rotation.z = [0.6, -0.8, -2.0][mode]
	_voice.quiet()
	_music.stop()
	_hiss.stop()
	if mode != OFF:
		_hiss.play()
	if mode == MUSIC:
		_music.play()
	elif mode == TALK:
		_read_out()


func _read_out() -> void:
	_voice.speak("hotel_bar/radio_" + LINES[_next])
	_next = (_next + 1) % LINES.size()
