class_name SuburbPhone
extends Prop
## A wall telephone. Dial a house number and it rings in that house, where
## anyone standing outside can hear it. Somebody always picks up.

const RINGS := 4

@export var number := "6"

var lifted := false
var ringing := false
var line := "" ## Who was dialed.

var _station: PropStation
var _receiver: Node3D
var _bell: AudioStreamPlayer3D
var _tone: AudioStreamPlayer3D
var _voice: Voice
var _digits := ""
var _left := 0.0
var _calling_back := ""
var _back_in := 0.0


func _ready() -> void:
	rounded(Vector3(0.17, 0.23, 0.05), 0.018, Vector3(0, 0, 0.025), "#dcc98f r0.35")
	for i: int in 12:
		var key := Vector3(((i % 3) - 1) * 0.038, 0.015 - (i / 3) * 0.032, 0.053)
		rounded(Vector3(0.028, 0.022, 0.008), 0.003, key, "#f4efdf r0.35")
		words("123456789*0#"[i], 0.013, key + Vector3(0, 0, 0.005), Color("#3a3428"), "sign")
	words(number, 0.02, Vector3(0, -0.103, 0.0515), Color("#7a2a22"), "serif_bold")
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.03, 0.03, 0.035), 0.008, Vector3(side * 0.045, 0.092, 0.06), "#dcc98f r0.35")
	_receiver = pivot(Vector3(0, 0.1, 0.085))
	tube([Vector3(-0.085, -0.012, 0), Vector3(-0.06, 0.018, 0), Vector3(0.06, 0.018, 0), Vector3(0.085, -0.012, 0)], 0.015, "#dcc98f r0.35", _receiver)
	for side: float in [-1.0, 1.0]:
		cylinder(0.026, 0.028, Vector3(side * 0.09, -0.02, 0), "#dcc98f r0.35", _receiver)
	var cord: Array[Vector3] = []
	for i: int in 60:
		cord.append(Vector3(-0.1 - 0.05 * sin(PI * i / 59.0) + cos(i * 1.3) * 0.008, 0.06 - 0.32 * sin(PI * i / 59.0) + 0.00 * i, 0.03 + sin(i * 1.3) * 0.008))
	tube(cord, 0.0025, "#c7b47c r0.5")
	_station = station("Pick up the telephone", "[4] [6] [8] or [1] [0]: dial a house on the street", Vector3(0.24, 0.32, 0.16), Vector3(0, 0, 0.06), Vector3(0, 0.05, 0.42), Vector3(0, 0, 0.04))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up, CONNECT_DEFERRED) # Not while the floor is being taken away.
	_station.pressed.connect(_press)
	_bell = loop("loop_phone_ring", Vector3.ZERO, 2.0, 40.0)
	_bell.unit_size = 5.0
	_tone = loop("loop_phone_dial", Vector3(0, 0, 0.1), -16.0, 3.0)
	_voice = Voice.add_to(self, Vector3(0, 0, 0.1), -4.0)
	SuburbTown.of(self).news.connect(_hear)
	set_process(false)


func ring(now: bool) -> void:
	ringing = now
	_bell.playing = now
	_station.prompt = "Answer the telephone" if now else "Pick up the telephone"


## Dials a whole number.
func dial(to: String) -> void:
	line = to
	_digits = ""
	if to == number:
		_play("loop_phone_busy")
	elif to == "4":
		_play("loop_phone_ringback")
		_left = 5.0
	else:
		_play("loop_phone_ringback")
		_left = 4.2 * RINGS
		SuburbTown.of(self).tell(&"ring", {"to": to, "from": number})
	set_process(true)


func _lift() -> void:
	lifted = true
	sound("phone_lift", Vector3.ZERO, -8.0)
	create_tween().tween_property(_receiver, ^"position", Vector3(-0.2, -0.05, 0.2), 0.25)
	if ringing:
		ring(false)
		SuburbTown.of(self).tell(&"answered", {"at": number})
		line = "back"
		_play("")
		_voice.speak("suburb/call_back")
		return
	line = ""
	_play("loop_phone_dial")


func _hang_up() -> void:
	lifted = false
	sound("phone_hang", Vector3.ZERO, -8.0)
	create_tween().tween_property(_receiver, ^"position", Vector3(0, 0.1, 0.085), 0.2)
	_play("")
	_voice.quiet()
	if line in ["6", "8"] and line != number:
		SuburbTown.of(self).tell(&"stop_ring", {"to": line})
		SuburbTown.of(self).tell(&"call_back", {"at": line})
	line = ""
	_digits = ""
	_left = 0.0


func _press(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not line.is_empty():
		return
	var digit := -1
	if key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
		digit = key.physical_keycode - KEY_0
	elif key.physical_keycode >= KEY_KP_0 and key.physical_keycode <= KEY_KP_9:
		digit = key.physical_keycode - KEY_KP_0
	if digit < 0:
		return
	_play("")
	sound("phone_%d" % digit, Vector3(0, 0, 0.1), -12.0)
	_digits += str(digit)
	if _digits in ["4", "6", "8", "10"]:
		dial(_digits)
	elif _digits != "1":
		_digits = ""
		line = "nobody"
		_voice.speak("suburb/no_house")


func _hear(what: StringName, about: Dictionary) -> void:
	match what:
		&"ring":
			if about.to == number and not lifted:
				ring(true)
		&"stop_ring":
			if about.to == number:
				ring(false)
		&"call_back": # It rings some time after the player gets there.
			if about.at == number:
				_back_in = 14.0
				set_process(true)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_answer()
	if _back_in > 0.0 and not lifted and SuburbTown.of(self).distance_to_player(self) < 9.0:
		_back_in -= delta
		if _back_in <= 0.0:
			ring(true)
	if _left <= 0.0 and _back_in <= 0.0:
		set_process(false)


func _answer() -> void:
	_play("")
	if line == "4":
		_voice.speak("suburb/sales_line")
		return
	SuburbTown.of(self).tell(&"stop_ring", {"to": line})
	sound("phone_lift", Vector3(0, 0, 0.1), -20.0)
	_voice.speak("suburb/picked_up_%s" % line)


func _play(id: String) -> void:
	_tone.stop()
	if not id.is_empty():
		_tone.stream = Sounds.stream(id)
		_tone.play()
