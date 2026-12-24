class_name LullBackPhone
extends LullBackProp
## The pay telephone. A nickel, which comes back, and whichever of the numbers scratched
## into the wall round it looks best.

const NUMBERS: Array[Dictionary] = [
	{"name": "OPERATOR", "lines": ["operator_1", "operator_2"]},
	{"name": "TIME", "lines": ["time"]},
	{"name": "BAR (Sal)", "lines": ["sal_1", "sal_2"]},
	{"name": "KITCHEN", "lines": ["tibbs_1", "tibbs_2"]},
	{"name": "TEDDY, home", "lines": ["landlady_1", "landlady_2"]},
	{"name": "TUES.", "lines": []},
]
const EAR := Transform3D(Basis(Vector3(0.2, 0.95, 0.2), Vector3(-0.95, 0.24, -0.2), Vector3(-0.24, -0.15, 0.96)), Vector3(0.25, 1.47, 0.36))
const HOOK := Transform3D(Basis.IDENTITY, Vector3(-0.135, 1.42, 0.13))
const WHEEL := Vector3(0.0, 1.41, 0.137)

var calls: Dictionary[String, int] = {}

var _station: PropStation
var _handset: Node3D
var _wheel: Node3D
var _voice: Voice
var _line: AudioStreamPlayer3D
var _visit := 0
var _dialing := false


func _ready() -> void:
	remember()
	_handset = pivot(HOOK.origin)
	var receiver := BowlingAssembly.new()
	for y: float in [-0.08, 0.08]:
		receiver.lathe([Vector2(0.018, 0), Vector2(0.03, 0.012), Vector2(0.031, 0.026), Vector2(0, 0.028)], Vector3(0, y, 0.004), "#111013 r0.18", Vector3(90 if y > 0 else 90, 0, 0), 16)
	receiver.tube([Vector3(0, -0.085, 0.006), Vector3(0, -0.05, -0.012), Vector3(0, 0.05, -0.012), Vector3(0, 0.085, 0.006)], 0.0135, "#111013 r0.18", 10)
	put(receiver, _handset)
	_wheel = pivot(WHEEL)
	var dial := BowlingAssembly.new()
	dial.cylinder(0.05, 0.006, Vector3.ZERO, "#c9c8c4 r0.25 m1", Vector3(90, 0, 0), 28)
	dial.cylinder(0.019, 0.008, Vector3(0, 0, 0.002), "#e6dabd r0.6", Vector3(90, 0, 0), 20)
	for i: int in 10:
		var a := deg_to_rad(60.0 - i * 30.0)
		dial.cylinder(0.0085, 0.0015, Vector3(cos(a) * 0.036, sin(a) * 0.036, 0.0034), "#111013 r0.3", Vector3(90, 0, 0), 12)
	put(dial, _wheel)
	for i: int in NUMBERS.size(): # Scratched into the paint, by people with one hand free.
		var spot: Vector3 = [Vector3(-0.3, 1.86, 0), Vector3(0.28, 1.8, 0), Vector3(-0.32, 1.62, 0), Vector3(0.31, 1.55, 0), Vector3(-0.31, 1.2, 0), Vector3(0.3, 1.24, 0)][i]
		var mark := words("%d  %s" % [i + 1, NUMBERS[i].name], [0.034, 0.03, 0.036, 0.031, 0.033, 0.04][i], spot + Vector3(0, 0, 0.019), Color("e9e2c8"), ["typed", "hand", "hand", "typed", "hand", "hand"][i])
		mark.rotation.z = deg_to_rad([2.0, -5.0, -3.0, 4.0, 6.0, -4.0][i])
		mark.visibility_range_end = 6.0
	_line = loop("loop_phone_ringback", WHEEL, -10.0, 4.0)
	_voice = Voice.add_to(self, WHEEL, -4.0)
	_voice.earshot = 3.0
	_station = station("Use the telephone", "", Vector3(0.42, 0.7, 0.2), Vector3(0, 1.4, 0.06), Vector3(0.02, 1.52, 0.74), Vector3(0, 1.49, 0.0))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if pick >= 0 and pick < NUMBERS.size():
			call_number(pick))


func _lift() -> void:
	_visit += 1
	sound("hotel_receiver_up", HOOK.origin, -8.0)
	create_tween().tween_property(_handset, "transform", EAR, 0.4).set_trans(Tween.TRANS_SINE)
	_station.say_hint("[1]-[6]  Dial a number off the wall      [Esc]  Hang up")


func _hang_up() -> void:
	_visit += 1
	_dialing = false
	_line.stop()
	_voice.stop()
	_voice.line = ""
	if not is_inside_tree():
		return
	sound("hotel_receiver_down", HOOK.origin, -7.0)
	create_tween().tween_property(_handset, "transform", HOOK, 0.4).set_trans(Tween.TRANS_SINE)
	await after(0.5)
	sound("hotel_coin", Vector3(0.05, 1.1, 0.1), -10.0)


func call_number(i: int) -> void:
	if _dialing:
		return
	_dialing = true
	_visit += 1
	var visit := _visit
	_line.stop()
	_voice.quiet()
	sound("hotel_coin", Vector3(0.05, 1.6, 0.1), -9.0)
	for n: int in 3:
		sound("hotel_dial", WHEEL, -10.0)
		var turn := create_tween()
		turn.tween_property(_wheel, "rotation:z", -1.6 - 0.9 * ((i + n) % 3), 0.28)
		turn.tween_property(_wheel, "rotation:z", 0.0, 0.42)
		await turn.finished
		if visit != _visit:
			return
	_line.play()
	await after(3.6 if i != 4 else 6.4)
	if visit != _visit:
		return
	_line.stop()
	sound("hotel_receiver_up", WHEEL, -18.0, 1.2)
	var about := NUMBERS[i]
	var many := int(calls.get(String(about.name), 0))
	calls[String(about.name)] = many + 1
	_dialing = false
	await after(0.5)
	if visit != _visit:
		return
	var lines: Array = about.lines
	if lines.is_empty():
		say("Somebody picks up, and listens. A room, a chair, a coat being taken off. They hum four bars of “The Lull,” and set the receiver down very gently.", 8.0)
		await after(5.0)
		if visit == _visit:
			sound("hotel_receiver_down", WHEEL, -18.0)
		return
	_voice.speak("jazz_back/phone_" + String(lines[many % lines.size()]))


func capture() -> Variant:
	return calls


func restore(state: Variant) -> void:
	for name_: String in (state as Dictionary):
		calls[name_] = int(state[name_])
