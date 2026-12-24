extends Prop
## A radio dial as long as a wall. Turning it tunes the lobby: what the window
## says, what color the room is, and a little of what is out there.

const FROM := 87.0
const TO := 109.0
const WIDE := 4.3
const PRINTED_TO := 108.0
const CATCH := 0.32
const STATIONS: Array[Dictionary] = [
	{"at": 88.3, "name": "WEATHER FOR ELSEWHERE", "words": "Dry where you are. It is always dry where you are.", "tint": "7fb4c8", "line": "dial_88"},
	{"at": 91.5, "name": "THE COUNTING HOUR", "words": "Please have a pencil ready. You will not be told why.", "tint": "9fd07a", "line": "dial_91"},
	{"at": 94.7, "name": "APPLAUSE, LIVE", "words": "Twenty-four hours of it, for nobody in particular.", "tint": "ffd070", "line": "dial_94", "loop": "loop_radio_applause"},
	{"at": 97.9, "name": "DREAM TRAFFIC", "words": "One car on the bridge. Lanes open in both directions and up.", "tint": "e89a5a", "line": "dial_97"},
	{"at": 101.1, "name": "ELEVATOR 101", "words": "You know this one. You have been humming it since the lobby.", "tint": "e8a8b8", "loop": "loop_muzak"},
	{"at": 104.5, "name": "THE OTHER ROOM", "words": "Two people talking. They stop when you turn it up.", "tint": "b49ae0", "line": "dial_104"},
	{"at": 107.9, "name": "END OF DIAL", "words": "There are no further programs. Please turn back.", "tint": "d8d0c0", "line": "dial_107"},
	{"at": 108.3, "name": "HALFLIGHT", "words": "Just past the end. You found it.", "tint": "ffa040", "line": "dial_108"},
]

var tuned := 94.1
var playing := -1

var _needle: Node3D
var _knob: Node3D
var _title: Label3D
var _words: Label3D
var _glass: StandardMaterial3D
var _lamp: OmniLight3D
var _static: AudioStreamPlayer3D
var _music: AudioStreamPlayer3D
var _voice: Voice
var _station: PropStation
var _speed := 0.0
var _settled := 0.0


func _ready() -> void:
	remember()
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color("2a1a0c")
	_glass.roughness = 0.12
	_glass.emission_enabled = true
	_glass.emission_energy_multiplier = 0.5
	box(Vector3(WIDE + 0.2, 0.5, 0.012), Vector3(0, 1.86, 0.105), "chrome").material_override = _glass
	for half_step: int in range(int(FROM * 5.0), int(PRINTED_TO * 5.0) + 1):
		var megahertz := half_step / 5.0
		var whole := half_step % 5 == 0
		var tall := 0.13 if half_step % 10 == 0 else (0.085 if whole else 0.045)
		box(Vector3(0.007 if whole else 0.004, tall, 0.003), Vector3(_x(megahertz), 1.72 + tall / 2.0, 0.113), "#ffe2b0 r0.5 g1.3")
	for megahertz: int in range(88, 109, 4):
		words(str(megahertz), 0.13, Vector3(_x(megahertz), 1.965, 0.114), Color("ffe8c4"), "round")
	words("MC", 0.06, Vector3(_x(87.0), 1.955, 0.114), Color("e8b070"), "sign")
	_needle = pivot(Vector3(0, 1.86, 0.128))
	rounded(Vector3(0.014, 0.52, 0.012), 0.004, Vector3.ZERO, "#ff4020 r0.3 g1.4", _needle)
	rounded(Vector3(0.07, 0.03, 0.02), 0.008, Vector3(0, 0.27, 0), "chrome", _needle)
	_title = words("", 0.15, Vector3(0, 2.49, 0.114), Color("ffd9a0"), "deco")
	_words = words("", 0.07, Vector3(0, 2.32, 0.114), Color("e8dcc0"), "serif")
	_knob = pivot(Vector3(0, 1.2, 0.1))
	lathe([Vector2(0.255, 0), Vector2(0.255, 0.02), Vector2(0.21, 0.03), Vector2(0.2, 0.1), Vector2(0.185, 0.115), Vector2(0, 0.115)], Vector3.ZERO, "#3a2014 r0.35", _knob).rotation.x = PI / 2.0
	lathe([Vector2(0.15, 0), Vector2(0.15, 0.006), Vector2(0.14, 0.01), Vector2(0, 0.01)], Vector3(0, 0, 0.114), "#d0b070 r0.3 m0.85", _knob).rotation.x = PI / 2.0
	for i: int in 24:
		var angle := TAU * i / 24.0
		var rib := rounded(Vector3(0.016, 0.016, 0.075), 0.006, Vector3(cos(angle) * 0.203, sin(angle) * 0.203, 0.06), "#2a160e r0.4", _knob)
		rib.rotation.z = angle
	rounded(Vector3(0.018, 0.08, 0.008), 0.003, Vector3(0, 0.1, 0.126), "#b8532a r0.4", _knob)
	_lamp = lamp(Vector3(0, 1.9, 1.1), Color.WHITE, 1.5, 6.5)
	_static = loop("loop_radio_between", Vector3(0, 1.6, 0.2), -60.0, 12.0)
	_music = loop("loop_muzak", Vector3(0, 1.6, 0.2), -16.0, 14.0)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.3), -6.0)
	_station = station("Turn the dial", "[A] [D]  Turn the dial", Vector3(4.6, 1.2, 0.22), Vector3(0, 1.62, 0.14), Vector3(0, 1.72, 2.75), Vector3(0, 1.72, 0))
	_station.finished.connect(_let_be)
	_show()
	set_process(false)
	_station.began.connect(func() -> void:
		_settled = 0.0
		set_process(true))


func capture() -> Variant:
	return tuned


func restore(state: Variant) -> void:
	tuned = float(state)
	_show()


## The station at a place on the dial, or -1 between them.
static func found_at(megahertz: float) -> int:
	for i: int in STATIONS.size():
		var reach := CATCH if float(STATIONS[i].at) < 107.0 else 0.19
		if absf(float(STATIONS[i].at) - megahertz) < reach:
			return i
	return -1


func turn_by(megahertz: float) -> void:
	tuned = clampf(tuned + megahertz, FROM, 108.6)
	_show()


func _process(delta: float) -> void:
	var push := _station.stick().x
	_speed = move_toward(_speed, push * 5.0, delta * (5.0 if push != 0.0 else 22.0))
	if _speed != 0.0:
		turn_by(_speed * delta)
	var here := found_at(tuned)
	if absf(_speed) < 0.05 and here >= 0:
		turn_by((float(STATIONS[here].at) - tuned) * (1.0 - exp(-7.0 * delta)))
		_settled += delta
		if _settled > 0.45 and playing != here:
			_tune_in(here)
	elif here != playing:
		_settled = 0.0
		if playing >= 0:
			_tune_out()
	var hiss := -13.0 if here < 0 or playing != here else -60.0
	_static.volume_db = lerpf(_static.volume_db, hiss, 1.0 - exp(-9.0 * delta))
	if _static.volume_db > -50.0 and not _static.playing:
		_static.play()
	elif _static.volume_db < -50.0 and _static.playing:
		_static.stop()


func _tune_in(here: int) -> void:
	playing = here
	var facts := STATIONS[here]
	if facts.has("loop"):
		_music.stream = Sounds.stream(facts.loop)
		_music.play()
	if facts.has("line"):
		_voice.speak("radio_lobby/" + String(facts.line))
	fact("radio_dial_%s" % facts.at)


func _tune_out() -> void:
	playing = -1
	_music.stop()
	if _voice.is_speaking():
		_voice.quiet()


func _let_be() -> void:
	_tune_out()
	_static.stop()
	_static.volume_db = -60.0
	_speed = 0.0
	set_process(false)


func _show() -> void:
	_needle.position.x = _x(tuned)
	_knob.rotation.z = -(tuned - FROM) * 1.15
	var here := found_at(tuned)
	var tint := Color("c89058")
	if here >= 0:
		tint = Color(String(STATIONS[here].tint))
	var title: String = STATIONS[here].name if here >= 0 else "%.1f" % tuned
	if _title.text != title:
		_title.text = title
		_words.text = STATIONS[here].words if here >= 0 else "Nothing here. Listen for it anyway."
	_glass.emission = tint.darkened(0.35)
	_lamp.light_color = tint.lerp(Color("ffc890"), 0.25)


func _x(megahertz: float) -> float:
	return lerpf(-WIDE / 2.0, WIDE / 2.0, inverse_lerp(FROM, TO, megahertz))
