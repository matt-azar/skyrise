class_name ManagerTelephone
extends Prop
## The house telephone. Every line rings, and every line is answered by
## something, though never by a voice.

const LINES: Array[String] = ["Box office", "Booth", "Balcony", "Stage"]
const EAR := Vector3(0.02, 0.24, 0.08)
const CRADLE := Vector3(0, 0.135, -0.07)

## Which line is ringing or open, or -1.
var line := -1

var _station: PropStation
var _handset: Node3D
var _lamps: Array[StandardMaterial3D] = []
var _buttons: Array[Node3D] = []
var _call: Tween
var _hum: AudioStreamPlayer3D
var _calls := 0


func _ready() -> void:
	_handset = pivot(CRADLE)
	const JET := "#0c0b0c r0.22"
	tube([Vector3(-0.085, 0.012, 0), Vector3(-0.05, 0.026, 0), Vector3(0.05, 0.026, 0), Vector3(0.085, 0.012, 0)], 0.011, JET, _handset)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0.034), Vector2(0.015, 0.032), Vector2(0.024, 0.012), Vector2(0.029, 0), Vector2(0.029, -0.008), Vector2(0, -0.008)], Vector3(side * 0.088, -0.006, 0), JET, _handset)
		cylinder(0.0295, 0.003, Vector3(side * 0.088, -0.004, 0), "brass", _handset)
	ManagerParts.merge(_handset)
	for i: int in LINES.size():
		var at := Vector3(-0.063 + i * 0.042, 0.071, 0.045)
		var button := pivot(at)
		cylinder(0.011, 0.012, Vector3(0, 0.003, 0), "#e9dcba r0.3", button)
		_buttons.append(button)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.35, 0.09, 0.04)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.5, 0.16)
		glow.emission_energy_multiplier = 0.0
		glow.roughness = 0.2
		_lamps.append(glow)
		part(Shapes.sphere(Vector3.ONE * 0.009, glow, 10), at + Vector3(0, 0, -0.03))
		for text: Array in [[["BOX\nOFFICE", "BOOTH", "BALCONY", "STAGE"][i], Vector3(0, 0.0006, 0.027), 0.0078], [str(i + 1), Vector3(0, 0.0096, 0), 0.012]]:
			var label := words(text[0], text[2], at + (text[1] as Vector3), Color(0.13, 0.07, 0.03), "sign_light" if text[2] < 0.01 else "sign")
			label.rotation.x = -PI / 2.0
			label.visibility_range_end = 3.0
	_station = station("Pick up the house phone", "[1] to [4]  Ring", Vector3(0.24, 0.17, 0.26), Vector3(0, 0.08, 0),
			Vector3(0, 0.42, 0.24), Vector3(0, 0.07, 0.0))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if pick >= 0 and pick < LINES.size():
			ring(pick))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_hum = loop("loop_projector", EAR, -16.0, 3.0)
	Blocks.light_from_probes(self)


func _pick_up() -> void:
	sound("button", CRADLE, -10.0, 0.9)
	var up := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
	up.tween_property(_handset, "position", Vector3(-0.2, 0.2, 0.06), 0.35)
	up.tween_property(_handset, "rotation", Vector3(0.5, 0.9, 0.5), 0.35)


func _hang_up() -> void:
	_stop()
	if not is_inside_tree():
		return
	Captions.hush(self)
	sound("button", CRADLE, -8.0, 0.7)
	var down := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
	down.tween_property(_handset, "position", CRADLE, 0.3)
	down.tween_property(_handset, "rotation", Vector3.ZERO, 0.3)


func _stop() -> void:
	if _call != null:
		_call.kill()
		_call = null
	line = -1
	_hum.stop()
	for glow: StandardMaterial3D in _lamps:
		glow.emission_energy_multiplier = 0.0


## Rings a line, then lets whatever is there answer.
func ring(to: int) -> void:
	_stop()
	line = to
	_calls += 1
	_lamps[to].emission_energy_multiplier = 3.0
	sound("click", _buttons[to].position, -8.0, 0.8)
	var push := create_tween()
	push.tween_property(_buttons[to], "position:y", 0.066, 0.05)
	push.tween_property(_buttons[to], "position:y", 0.071, 0.15)
	_call = create_tween()
	_call.tween_interval(0.5)
	for burst: int in 4 if to == 0 else 2:
		_call.tween_callback(Captions.say.bind(self, "[Ringing]", 1.4))
		for half: int in 2:
			for hit: int in 6:
				_call.tween_callback(sound.bind("click", EAR, -13.0, 2.6 if hit % 2 == 0 else 2.2))
				_call.tween_callback(sound.bind("foley_bell", EAR, -34.0, 2.1))
				_call.tween_interval(0.055)
			_call.tween_interval(0.16)
		_call.tween_interval(1.25)
	_call.tween_callback(_answer.bind(to))


func _answer(to: int) -> void:
	if to != 0:
		sound("button", EAR, -16.0, 1.2)
	fact("house_phone_%d" % (to + 1))
	_call = create_tween()
	match to:
		0:
			_say(0.0, "It rings out. The bell can be heard downstairs, too.")
		1:
			_hum.play()
			var theater := Theater.of(self)
			var running := theater != null and theater.motor_on
			_say(0.4, "[A projector running]", 3.0)
			_say(3.4, "It is the machine you left on." if running else "[It slows down, and stops]", 3.0)
			if not running:
				_call.parallel().tween_property(_hum, "pitch_scale", 0.4, 2.4)
			_call.tween_callback(_hum.stop)
			_call.tween_callback(func() -> void: _hum.pitch_scale = 1.0)
		2: # Nobody speaks. Only the seats.
			_say(0.3, "[Seats creaking]", 9.0)
			for i: int in 11:
				_call.tween_callback(sound.bind("creak", EAR, randf_range(-19.0, -11.0), randf_range(0.72, 1.2)))
				_call.tween_interval(maxf(0.18, 1.1 - i * 0.09) * randf_range(0.7, 1.2))
			_say(0.9, "[They stop, all at once]")
		3:
			_say(0.3, "[Footsteps on boards, coming closer]", 3.0)
			_call.tween_callback(sound.bind("foley_steps", EAR, -14.0, 0.82))
			_say(3.2, "[The curtain]", 3.0)
			_call.tween_callback(sound.bind("curtain", EAR, -16.0))
	_call.tween_interval(3.0)
	_call.tween_callback(func() -> void:
		sound("button", EAR, -14.0, 0.8)
		_stop())


func _say(after: float, text: String, seconds := 0.0) -> void:
	_call.tween_interval(maxf(after, 0.01))
	_call.tween_callback(Captions.say.bind(self, text, seconds))
