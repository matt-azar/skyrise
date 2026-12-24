class_name HospitalConsultingReflexes
extends HospitalConsultingProp
## A lamp, a key and a chronoscope whose hand goes round once a second. It measures the
## visitor's real time from the light to the key, five times. The rubber hammer is for
## one's own knee.

const TRIES := 5
const DIAL := Vector3(-0.24, 1.03, -0.1)
const LAMP := Vector3(0.13, 0.9, -0.12)
const SLOWEST := 2.0

var phase: StringName = &""
var times: Array[float] = []
var clock := 0.0 ## Seconds since the light came on.

var _station: PropStation
var _hand: Node3D
var _bulb: MeshInstance3D
var _knob: Node3D
var _slip: Node3D
var _lines: Array[Label3D] = []
var _whir: AudioStreamPlayer3D
var _hammer: MeshInstance3D


func _ready() -> void:
	_station = station("Test your reflexes", "", Vector3(0.66, 0.5, 0.5), Vector3(-0.12, 0.98, 0.0), Vector3(-0.02, 1.36, 0.56), Vector3(-0.02, 0.93, -0.06))
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			press_key())
	set_process(false)
	var face := BowlingAssembly.new()
	for i: int in 50:
		var turn := TAU * i / 50.0
		var long := 0.016 if i % 5 == 0 else 0.008
		face.box(Vector3(0.0022 if i % 5 == 0 else 0.0012, long, 0.0005), DIAL + Vector3(sin(turn) * (0.133 - long / 2.0), cos(turn) * (0.133 - long / 2.0), 0.0385), INK, Vector3(0, 0, -rad_to_deg(turn)))
		if i % 5 == 0:
			face.text(str(i * 2) if i > 0 else "100", 0.016, DIAL + Vector3(sin(turn) * 0.102, cos(turn) * 0.102, 0.0385), INK, "serif")
	face.text("HUNDREDTHS", 0.0095, DIAL + Vector3(0, 0.042, 0.0385), INK, "sign")
	face.text("of a second", 0.0105, DIAL + Vector3(0, 0.028, 0.0385), INK, "serif_italic")
	face.text("PRESS AT THE LIGHT", 0.0095, Vector3(0.1, 0.7785, 0.163), "#e2c98c r0.5", "sign", Vector3(-90, 0, 0))
	part(face.build(), Vector3.ZERO)
	_hand = pivot(DIAL + Vector3(0, 0, 0.042))
	var arrow := BowlingAssembly.new()
	arrow.box(Vector3(0.0035, 0.142, 0.001), Vector3(0, 0.045, 0), "#17307f r0.4")
	arrow.cylinder(0.009, 0.004, Vector3.ZERO, BRASS, Vector3(90, 0, 0), 16)
	part(arrow.build(), Vector3.ZERO, _hand)
	_bulb = lathe([Vector2(0.034, 0), Vector2(0.04, 0.02), Vector2(0.036, 0.05), Vector2(0.018, 0.068), Vector2(0, 0.072)], LAMP, "#1a2f78 r0.12")
	_knob = pivot(Vector3(0.1, 0.8, 0.12))
	var lever := BowlingAssembly.new()
	lever.box(Vector3(0.1, 0.006, 0.012), Vector3(-0.02, 0.002, 0), BRASS)
	lever.cylinder(0.021, 0.012, Vector3(0.022, 0.014, 0), "#101112 r0.3", Vector3.ZERO, 22)
	part(lever.build(), Vector3.ZERO, _knob)
	# The slip of paper with five times on it
	_slip = pivot(Vector3(0.35, 0.787, 0.1))
	box(Vector3(0.12, 0.0012, 0.2), Vector3.ZERO, PAPER, _slip)
	for i: int in TRIES + 1:
		var line := words("", 0.019 if i < TRIES else 0.021, Vector3(0, 0.0012, -0.078 + i * 0.029), Color("2a2622") if i < TRIES else Color("8a1a10"), "typed", _slip)
		line.rotation.x = -PI / 2.0
		_lines.append(line)
	_whir = loop("loop_hospital_consulting_chronoscope", DIAL, -12.0, 8.0)
	_hammer = part(HospitalConsultingHammer.shape(), Vector3(0.37, 0.8, -0.17))
	_hammer.rotation = Vector3(0, 0, -0.12)
	handle("Take the reflex hammer", Vector3(0.14, 0.34, 0.16), Vector3(0.39, 0.92, -0.17), func(player: Player) -> void:
		if Hands.has(self, "hospital_hammer"):
			Hands.of(player).discard()
			sound("hospital_consulting_pat", _hammer.position, -14.0)
			return
		sound("hospital_consulting_pat", _hammer.position, -14.0, 1.2)
		Hands.of(player).take(HospitalConsultingHammer.new()))
	Hospital.listen_to(self, "loop_hospital_consulting_chronoscope", "A hundredth of a second, over and over.")


func _begin() -> void:
	_round += 1
	times = []
	for line: Label3D in _lines:
		line.text = ""
	phase = &"wait"
	_station.say_hint("[Space]  Press the key when the lamp lights     [Esc]  Leave")
	say("reflexes_start")
	if await still_here(4.6):
		_arm()


func _finish() -> void:
	_round += 1
	phase = &""
	set_process(false)
	_whir.stop()
	_glow(false)


## Waits an unknown while and lights the lamp.
func _arm() -> void:
	phase = &"armed"
	create_tween().tween_property(_hand, ^"rotation:z", 0.0, 0.2)
	if await still_here(randf_range(1.6, 4.2)) and phase == &"armed":
		light()


func light() -> void:
	phase = &"lit"
	clock = 0.0
	_hand.rotation.z = 0.0
	_glow(true)
	_whir.play()
	set_process(true)


func _process(delta: float) -> void:
	clock += delta
	_hand.rotation.z = -TAU * clock
	if clock >= SLOWEST:
		_stop()


func press_key() -> void:
	if phase == &"":
		return
	sound("hospital_consulting_key", _knob.position, -5.0)
	var tween := create_tween()
	tween.tween_property(_knob, ^"rotation:z", -0.07, 0.03)
	tween.tween_property(_knob, ^"rotation:z", 0.0, 0.09)
	if phase == &"lit":
		_stop()
	elif phase == &"armed": # Too soon. That try starts again.
		_round += 1
		phase = &"wait"
		say("reflexes_early")
		if await still_here(2.8):
			_arm()


func _stop() -> void:
	phase = &"wait"
	set_process(false)
	_whir.stop()
	_glow(false)
	times.append(clock)
	_lines[times.size() - 1].text = "%d.   %.3f" % [times.size(), clock]
	sound("hospital_consulting_pen", _slip.position, -8.0)
	if times.size() < TRIES:
		if await still_here(1.3):
			_arm()
		return
	var average := 0.0
	for time: float in times:
		average += time / TRIES
	_lines[TRIES].text = "=   %.3f" % average
	write_on_chart("reflexes", result())
	say("reflexes_quick" if average < 0.27 else ("reflexes_fair" if average < 0.5 else "reflexes_slow"))
	_station.say_hint("[Esc]  Leave. The hammer is for your own knee.")


func result() -> String:
	var average := 0.0
	var best := SLOWEST
	for time: float in times:
		average += time / times.size()
		best = minf(best, time)
	return "%.3f of a second to a light. Best %.3f" % [average, best]


func _glow(now: bool) -> void:
	_bulb.mesh.surface_set_material(0, Blocks.material("#4f7dff r0.12 g4.5" if now else "#1a2f78 r0.12"))

