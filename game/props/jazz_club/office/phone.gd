class_name LullOfficePhone
extends Prop
## The office telephone. The operator answers, and there are three numbers worth dialing.

const HINT := "[1] The time      [2] The landlord      [3] The Lull      [0] Operator      [Esc]  Hang up"
const REST := Vector3(0, 0.137, 0)

var calls := {"time": 0, "landlord": 0, "who": 0}

var _station: PropStation
var _handset: Node3D
var _wheel: Node3D
var _voice: Voice
var _tone: AudioStreamPlayer3D
var _ring: AudioStreamPlayer3D
var _busy: AudioStreamPlayer3D
var _call := 0 # Goes up with every call, so that a late answer to an old one stays quiet.


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3(0, 0.063, 0.052))
	_wheel.rotation.x = deg_to_rad(52)
	var dial := pivot(Vector3.ZERO, _wheel)
	cylinder(0.041, 0.004, Vector3.ZERO, "#c9c8c4 r0.25 m1", dial)
	cylinder(0.018, 0.005, Vector3(0, 0.001, 0), "#ece2c6 r0.4", dial)
	for i: int in 10:
		var angle := 0.7 + i * 0.5
		cylinder(0.0062, 0.0045, Vector3(cos(angle) * 0.03, 0.0005, -sin(angle) * 0.03), "#0e0d10 r0.3", dial)
	var label := words("LULL 4-4400", 0.006, Vector3(0, 0.0045, 0), Color("17203f"), "typed", dial)
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 2.0
	_handset = pivot(REST)
	part(Shapes.tube(PackedVector3Array([Vector3(-0.085, 0.0, 0), Vector3(-0.05, 0.02, 0), Vector3(0.05, 0.02, 0), Vector3(0.085, 0.0, 0)]), 0.0125, Blocks.material("#0e0d10 r0.2"), 12), Vector3.ZERO, _handset)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.029, 0.006), Vector2(0.024, 0.022), Vector2(0.012, 0.03), Vector2(0, 0.03)], Vector3(side * 0.088, -0.024, 0), "#0e0d10 r0.2", _handset)
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0.15), -2.0)
	_tone = loop("loop_phone_dial", Vector3(0, 0.25, 0.1), -20.0, 5.0)
	_ring = loop("loop_phone_ringback", Vector3(0, 0.25, 0.1), -16.0, 5.0)
	_busy = loop("loop_phone_busy", Vector3(0, 0.25, 0.1), -18.0, 5.0)
	_station = station("Pick up the telephone", HINT, Vector3(0.24, 0.2, 0.22), Vector3(0, 0.1, 0), Vector3(0, 0.44, 0.32), Vector3(0, 0.09, 0))
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		_lift(true)
		_tone.play())
	_station.finished.connect(func() -> void:
		_quiet()
		_voice.quiet()
		_lift(false)
		sound("hotel_lib_bell", REST, -20.0, 0.8))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var key := event as InputEventKey
		if key != null and key.pressed and not key.echo and key.keycode in [KEY_0, KEY_1, KEY_2, KEY_3]:
			dial_number(key.keycode - KEY_0))


func _lift(up: bool) -> void:
	sound("jazz_office_click", REST, -12.0, 0.7)
	var to := Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 1.35)), Vector3(0.19, 0.3, 0.12)) if up else Transform3D(Basis.IDENTITY, REST)
	create_tween().tween_property(_handset, ^"transform", to, 0.3).set_trans(Tween.TRANS_SINE)


func _quiet() -> void:
	_call += 1
	for tone: AudioStreamPlayer3D in [_tone, _ring, _busy]:
		tone.stop()


func dial_number(which: int) -> void:
	_quiet()
	_voice.quiet()
	var mine := _call
	var turns := 0.9 + which * 0.45 if which > 0 else 5.4
	sound("jazz_office_tumbler", _wheel.position, -8.0, 1.2)
	var spin := create_tween()
	spin.tween_property(_wheel.get_child(0), ^"rotation:y", -turns, 0.25 + turns * 0.06)
	spin.tween_callback(func() -> void: sound("hotel_lib_ratchet", _wheel.position, -14.0, 1.5))
	spin.tween_property(_wheel.get_child(0), ^"rotation:y", 0.0, 0.3 + turns * 0.12)
	await spin.finished
	if mine != _call or not is_inside_tree():
		return
	if which == 3: # The club's own number.
		_busy.play()
		Captions.say(self, "(Busy. You are the one on the line.)")
		return
	_ring.play()
	await get_tree().create_timer(2.6, false).timeout
	if mine != _call or not is_inside_tree():
		return
	_ring.stop()
	match which:
		0:
			_say(["operator", "operator_who", "operator_wrong"], "who")
		1:
			_say(["time_1", "time_2"], "time")
		2:
			_say(["landlord_1", "landlord_2", "landlord_3"], "landlord")


func _say(lines: Array[String], kind: String) -> void:
	_voice.speak("jazz_office/" + lines[int(calls[kind]) % lines.size()])
	calls[kind] = int(calls[kind]) + 1


func capture() -> Variant:
	return calls.duplicate()


func restore(state: Variant) -> void:
	for kind: String in calls:
		calls[kind] = int((state as Dictionary).get(kind, 0))
