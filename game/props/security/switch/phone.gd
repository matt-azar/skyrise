extends Prop
## The line-test telephone. Keys 1 to 9 dial a number, and most of them answer.

const LISTED := {1: "time", 2: "line_test", 3: "ringback", 4: "the_watch", 5: "supplies", 6: "tier_five", 9: "ivy"}
const REST := Vector3(0, 0.118, -0.03)
const HINT := "[1] - [9]  Dial     [Esc]  Hang up"

var dialed := 0
var has_power := true

var _station: PropStation
var _handset: Node3D
var _dial: Node3D
var _voice: Voice
var _tone: AudioStreamPlayer3D
var _bell_due := false
var _ringing := false


func _ready() -> void:
	add_to_group(&"security_switch_power")
	_handset = pivot(REST)
	rounded(Vector3(0.19, 0.022, 0.026), 0.01, Vector3(0, 0.012, 0), "#17191a r0.25", _handset)
	for x: float in [-0.09, 0.09]:
		cylinder(0.027, 0.03, Vector3(x, -0.002, 0), "#17191a r0.25", _handset)
	_dial = pivot(Vector3(0, 0.074, 0.055))
	_dial.rotation.x = 0.85
	cylinder(0.047, 0.006, Vector3.ZERO, "#d9d0b6 r0.35", _dial)
	cylinder(0.018, 0.009, Vector3.ZERO, "#17191a r0.3", _dial)
	for i: int in 10:
		var turn := lerpf(-2.4, 2.3, i / 9.0)
		cylinder(0.006, 0.0075, Vector3(sin(turn), 0, -cos(turn)) * 0.034, "#17191a r0.4", _dial)
	words("TEST ONLY", 0.013, Vector3(0, 0.026, 0.1165), Color("7a2a22"), "sign")
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.1), -4.0)
	_voice.earshot = 4.0
	_voice.said.connect(func(_id: String) -> void:
		if _station.in_use():
			_hum())
	_tone = loop("loop_security_switch_tone", REST, -26.0, 4.0)
	_station = station("Pick up the test phone", HINT, Vector3(0.3, 0.2, 0.28), Vector3(0, 0.08, 0), Vector3(0, 0.48, 0.4), Vector3(0, 0.06, 0.0))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0:
			dial(picked + 1))


func set_power(id: String, on: bool) -> void:
	if id == "TELEPHONE":
		has_power = on
		if not on:
			_tone.stop()


func _pick_up() -> void:
	sound("click", REST, -8.0, 0.8)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_handset, "position", Vector3(-0.17, 0.2, 0.1), 0.25)
	if _ringing:
		_ringing = false
		_voice.speak("security_switch/called_back")
	elif has_power:
		_hum()
	else:
		_station.say_hint("No tone. Its fuse is out.     [Esc]  Hang up")


func _hum() -> void:
	if has_power:
		_tone.play()


func dial(number: int) -> void:
	if not has_power or _voice.is_speaking():
		return
	dialed = number
	_tone.stop()
	sound("security_switch_dial", _dial.position, -8.0)
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(_dial, "rotation:y", -0.5 - number * 0.3, 0.3)
	turn.tween_property(_dial, "rotation:y", 0.0, 0.5)
	await turn.finished
	if not _station.in_use():
		return
	if not LISTED.has(number):
		_voice.speak("security_switch/nobody")
		return
	_voice.speak("security_switch/" + String(LISTED[number]))
	_bell_due = _bell_due or number == 3


func _hang_up() -> void:
	_tone.stop()
	if _voice.is_speaking():
		_voice.quiet()
	if not is_inside_tree():
		return
	sound.call_deferred("click", REST, -8.0, 0.7) # The floor may be closing.
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_handset, "position", REST, 0.2)
	if _bell_due:
		_bell_due = false
		_ring()


## Rings a few times once the player has hung up.
func _ring() -> void:
	await get_tree().create_timer(2.5, false).timeout
	_ringing = has_power
	_station.prompt = "Answer the test phone"
	for i: int in 4:
		if _ringing and is_inside_tree():
			sound("security_switch_bell", REST, -6.0, 1.15)
			await get_tree().create_timer(2.0, false).timeout
	_ringing = false
	_station.prompt = "Pick up the test phone"
