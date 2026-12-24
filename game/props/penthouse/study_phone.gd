extends Prop
## A telephone with a dial. The number keys turn it. Every number in NUMBERS
## answers, and they are written on papers around the penthouse.

const FILE := "penthouse_library/"
## What each number does: lines to speak, one after the other.
const NUMBERS: Dictionary[String, Array] = {
	"0": ["operator"], "846": ["time", "*", "time_again", "*"], "932": ["weather"], "358": ["elevator"], "300": ["food_menu"],
	"800": ["own"], "080": ["own"], "80": ["own"], "489": ["ivy_phone"], "723": ["safe_company"], "786": ["story"], "278": ["arcade"], "100": [],
}
const LETTERS: Array[String] = ["", "ABC", "DEF", "GHI", "JKL", "MNO", "PRS", "TUV", "WXY", "Z"]
const RADIUS := 0.032
## How long a pause ends a number.
const PAUSE := 2.2
const FIRST_HOLE := 55.0
const HOLE := 28.0

var dialed := ""

var _station: PropStation
var _wheel: Node3D
var _receiver: Node3D
var _voice: Voice
var _tone: AudioStreamPlayer3D
var _call := 0 # Counts up whenever a call ends, so that old waits do nothing.
var _pause := 0.0
var _turning := false
var _queue: Array[int] = []
var _in_menu := false
var _ivy_calls := 0


func _ready() -> void:
	_receiver = pivot(Vector3(0, 0.128, -0.045))
	var black := "#121213 r0.22"
	tube([Vector3(-0.1, 0.0, 0), Vector3(-0.06, 0.012, 0), Vector3(0.06, 0.012, 0), Vector3(0.1, 0.0, 0)], 0.0105, black, _receiver)
	for side: float in [-1.0, 1.0]:
		var cup := lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.028, 0.008), Vector2(0.018, 0.026), Vector2(0.0, 0.03)], Vector3(side * 0.103, -0.024, 0), black, _receiver)
		cup.rotation.z = side * 0.18
	var face := pivot(Vector3(0, 0.09, 0.042))
	face.rotation.x = 0.75
	var plate := lathe([Vector2(0.0, 0.0), Vector2(0.064, 0.0), Vector2(0.063, 0.004), Vector2(0.0, 0.0045)], Vector3.ZERO, "#e4d9b8 r0.6", face)
	plate.name = "Plate"
	lathe([Vector2(0.063, -0.004), Vector2(0.067, 0.0), Vector2(0.066, 0.006), Vector2(0.063, 0.006)], Vector3.ZERO, "pent_brass", face)
	_wheel = pivot(Vector3(0, 0.0055, 0), face)
	lathe([Vector2(0.02, 0.0), Vector2(0.017, 0.002), Vector2(0.0, 0.002)], Vector3.ZERO, "pent_brass", _wheel)
	lathe([Vector2(0.043, 0.0), Vector2(0.042, 0.0025), Vector2(0.021, 0.0025), Vector2(0.0205, 0.0)], Vector3.ZERO, "#1a1a1b r0.25", _wheel)
	for i: int in 10:
		var angle := deg_to_rad(FIRST_HOLE + i * HOLE)
		var way := Vector3(cos(angle), 0, -sin(angle))
		var hole := cylinder(0.0072, 0.0008, way * RADIUS + Vector3.UP * 0.0026, "#d8cba4 r0.7", _wheel)
		hole.visibility_range_end = 5.0
		var number := words(str((i + 1) % 10), 0.0105, way * 0.0535 + Vector3.UP * 0.005, Color("1a1a1a"), "sign", face)
		number.rotation.x = -PI / 2.0
		number.visibility_range_end = 2.5
		var letters := words(LETTERS[i], 0.005, way * 0.0535 + Vector3(0, 0.005, 0.0075), Color("7a2a22"), "sign", face)
		letters.rotation.x = -PI / 2.0
		letters.visibility_range_end = 1.5
	var stop := deg_to_rad(-30)
	tube([Vector3(cos(stop) * 0.064, 0.004, -sin(stop) * 0.064), Vector3(cos(stop) * 0.05, 0.0105, -sin(stop) * 0.05), Vector3(cos(stop) * 0.034, 0.0105, -sin(stop) * 0.034)], 0.0018, "pent_brass", face)
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.1), -2.0)
	_tone = loop("loop_penthouse_study_tone", Vector3(0, 0.2, 0.1), -16.0, 6.0)
	_station = station("Pick up the telephone", "", Vector3(0.26, 0.16, 0.24), Vector3(0, 0.08, 0.0), Vector3(0, 0.34, 0.24), Vector3(-0.02, 0.08, 0.015))
	_station.field_of_view = 45.0
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up, CONNECT_DEFERRED)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _lift() -> void:
	sound("penthouse_study_receiver", Vector3(0, 0.15, 0), -8.0, 1.2)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.BACK, 0.3), Vector3(-0.23, 0.12, 0.02)), 0.35).set_trans(Tween.TRANS_SINE)
	set_process(true)
	_clear()


func _hang_up() -> void:
	_call += 1
	_tone.stop()
	_queue.clear()
	set_process(false)
	if not is_inside_tree():
		return
	_voice.quiet()
	sound("penthouse_study_receiver", Vector3(0, 0.15, 0), -7.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.128, -0.045)), 0.25).set_trans(Tween.TRANS_SINE)


## Back to the dial tone.
func _clear() -> void:
	_call += 1
	dialed = ""
	_in_menu = false
	_queue.clear()
	_voice.quiet()
	_tone.play()
	_tell()


func _tell() -> void:
	var shown := "      Dialed %s" % dialed if not dialed.is_empty() else ""
	_station.say_hint("[0] - [9]  Dial      [Space]  Start again      [Esc]  Hang up" + shown)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	if code >= KEY_0 and code <= KEY_9:
		dial(code - KEY_0)
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		dial(code - KEY_KP_0)
	elif code == KEY_SPACE:
		sound("penthouse_study_receiver", Vector3(0, 0.15, 0), -10.0, 1.4)
		_clear()


func dial(digit: int) -> void:
	if _in_menu:
		if digit >= 1 and digit <= 3:
			_voice.speak(FILE + "food_%d" % digit)
		_queue.assign([digit])
	elif dialed.length() < 4 and _queue.size() < 5:
		_queue.append(digit)


func _process(delta: float) -> void:
	if not _turning and not _queue.is_empty():
		_turn(_queue.pop_front())
	elif not _turning and not dialed.is_empty() and _pause > 0.0:
		_pause -= delta
		var known := NUMBERS.has(dialed)
		if (known and dialed.length() == 3 and _pause < PAUSE - 0.6) or (_pause <= 0.0 and (known or dialed.length() >= 3)):
			_pause = 0.0
			_connect(dialed)


## The wheel goes round to the stop, then ticks back once for each count.
func _turn(digit: int) -> void:
	_turning = true
	_tone.stop()
	var count := 10 if digit == 0 else digit
	var far := -deg_to_rad(FIRST_HOLE + (count - 1) * HOLE + 30.0)
	var tween := create_tween()
	tween.tween_property(_wheel, "rotation:y", far, 0.12 + count * 0.035).set_trans(Tween.TRANS_SINE)
	for i: int in count:
		tween.tween_callback(sound.bind("penthouse_study_dial", Vector3(0, 0.1, 0.05), -10.0))
		tween.tween_property(_wheel, "rotation:y", far * (1.0 - (i + 1.0) / count), 0.065)
	tween.tween_callback(func() -> void:
		_turning = false
		if not _in_menu and _station.in_use():
			dialed += str(digit)
			_pause = PAUSE
			_tell())


func _connect(number: String) -> void:
	_call += 1
	var mine := _call
	var lines: Array = NUMBERS.get(number, ["wrong_number"])
	Facts.put("penthouse.dialed_" + number)
	for ring: int in (7 if lines.is_empty() else 2):
		sound("penthouse_study_ringing", Vector3(0, 0.2, 0.1), -10.0)
		if not await _wait(2.6, mine):
			return
		if ring == 3:
			Captions.say(self, "It rings in the lobby, eighty floors down.", 5.0)
	if lines.is_empty():
		Captions.say(self, "Nobody picks up. Nobody ever does it so politely.", 5.0)
		_tone.play()
		return
	sound("penthouse_study_receiver", Vector3(0, 0.2, 0.1), -14.0, 1.3)
	if not await _wait(0.6, mine):
		return
	if number == "489":
		lines = ["ivy_phone" if _ivy_calls == 0 else "ivy_again"]
		_ivy_calls += 1
	for line: String in lines:
		if line == "*":
			sound("penthouse_study_pip", Vector3(0, 0.2, 0.1), -8.0)
			if not await _wait(1.6, mine):
				return
			continue
		_voice.speak(FILE + line)
		if line == "food_menu":
			_in_menu = true
			return
		while _voice.is_speaking():
			if not await _wait(0.1, mine):
				return
		if not await _wait(0.4, mine):
			return
	sound("penthouse_study_receiver", Vector3(0, 0.2, 0.1), -14.0)
	if await _wait(0.8, mine):
		_clear()


## False if the call ended meanwhile.
func _wait(seconds: float, mine: int) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return is_inside_tree() and _call == mine and _station.in_use()
