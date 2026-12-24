class_name HospitalConsultingPressure
extends HospitalConsultingProp
## Blood pressure, by hand. Each squeeze of the bulb lifts the mercury. Let it down
## slowly, listen, and note where the beats begin and where they stop.

const TOP := 260.0 ## Millimeters on the scale.
const RISE := 0.0016 ## Meters for each of them.
const FOOT := Vector3(-0.02, 0.842, -0.095)
const EYE := Vector3(0.06, 1.24, 0.56)

var mercury := 0.0
var upper := 120.0 ## Where the beats begin.
var lower := 78.0 ## Where they stop.
var noted: Array[int] = []

var _station: PropStation
var _column: MeshInstance3D
var _bulb: MeshInstance3D
var _cuff: MeshInstance3D
var _worn: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _slip: Label3D
var _pins: Array[Node3D] = []
var _until_beat := 0.0
var _nudge := 0.0
var _pumped := false


func _ready() -> void:
	upper = randf_range(114, 128)
	lower = randf_range(72, 84)
	_station = station("Take your blood pressure", "", Vector3(0.62, 0.6, 0.44), Vector3(0, 1.0, 0.02), EYE, Vector3(0.05, 0.99, -0.1))
	_station.field_of_view = 54.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	set_process(false)
	var face := BowlingAssembly.new()
	for mark: int in range(0, 261, 10):
		var y := FOOT.y + mark * RISE
		var long := 0.018 if mark % 20 == 0 else 0.01
		for side: float in [-1.0, 1.0]:
			face.box(Vector3(long, 0.0012, 0.0005), Vector3(FOOT.x + side * (0.009 + long / 2.0), y, -0.1015), INK)
		if mark % 20 == 0:
			face.text(str(mark), 0.0135, Vector3(FOOT.x + (0.046 if mark % 40 == 0 else -0.046), y, -0.1015), INK, "serif")
	face.text("STANHOPE", 0.013, Vector3(-0.02, 1.263, -0.1015), "#8a1a10 r0.8", "serif_bold")
	part(face.build(), Vector3.ZERO)
	_column = cylinder(0.0036, 1.0, FOOT, "#d4dade r0.12 m0.9")
	_column.visibility_range_end = 0.0
	# The cuff, waiting on the table, and then on an arm just out of sight
	var waiting := BowlingAssembly.new()
	waiting.lathe([Vector2(0.036, 0), Vector2(0.046, 0), Vector2(0.046, 0.12), Vector2(0.036, 0.12), Vector2(0.036, 0)], Vector3(-0.27, 0.807, 0.09), "#24345f r0.95", Vector3(0, 0, 90))
	waiting.tube([Vector3(-0.2, 0.78, 0.12), Vector3(-0.13, 0.768, 0.1), Vector3(-0.1, 0.768, -0.02), Vector3(-0.04, 0.8, -0.06)], 0.005, "#1c1a19 r0.8")
	_cuff = part(waiting.build(), Vector3.ZERO)
	var worn := BowlingAssembly.new()
	worn.tube([Vector3(-0.42, 0.86, 0.36), Vector3(-0.3, 0.8, 0.22), Vector3(-0.17, 0.768, 0.12), Vector3(-0.1, 0.768, -0.02), Vector3(-0.04, 0.8, -0.06)], 0.005, "#1c1a19 r0.8")
	_worn = part(worn.build(), Vector3.ZERO)
	_worn.hide()
	_worn.visibility_range_end = 0.0
	tube([Vector3(0.2, 0.795, 0.1), Vector3(0.14, 0.772, 0.05), Vector3(0.06, 0.768, -0.01), Vector3(0.0, 0.8, -0.06)], 0.005, "#1c1a19 r0.8")
	_bulb = lathe([Vector2(0, 0), Vector2(0.014, 0.004), Vector2(0.03, 0.035), Vector2(0.029, 0.055), Vector2(0.012, 0.085), Vector2(0.01, 0.1), Vector2(0, 0.1)], Vector3(0.2, 0.794, 0.1), "#5a1a14 r0.7")
	_bulb.rotation = Vector3(-0.2, 0, -PI / 2.0)
	# Where the readings are written, with two brass pointers
	box(Vector3(0.16, 0.004, 0.11), Vector3(0.21, 0.762, -0.07), PAPER).rotation.y = -0.12
	_slip = words("", 0.034, Vector3(0.21, 0.765, -0.07), Color("26304a"), "hand")
	_slip.rotation = Vector3(-PI / 2.0, -0.12, 0)
	for i: int in 2:
		var pin := pivot(FOOT)
		var made := BowlingAssembly.new()
		made.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.007), Vector2(0.022, -0.007)]), 0.003, Vector3(0.05, 0, 0.004), BRASS)
		part(made.build(), Vector3.ZERO, pin)
		pin.hide()
		_pins.append(pin)
	_hiss = loop("loop_hospital_consulting_valve", Vector3(0.2, 0.8, 0.1), -20.0, 6.0)
	_show(0.0)
	Hospital.listen_to(self, "loop_hospital_consulting_heard_pipes", "Mercury. It says everything twice as slowly.")


func _begin() -> void:
	_round += 1
	noted = []
	_pumped = false
	mercury = 0.0
	_slip.text = ""
	_cuff.hide()
	_worn.show()
	for pin: Node3D in _pins:
		pin.hide()
	sound("hospital_consulting_pat", Vector3(-0.2, 0.8, 0.2), -6.0)
	_station.say_hint("[Space]  Squeeze the bulb     [Esc]  Take it off")
	say("pressure_start")
	set_process(true)


func _finish() -> void:
	_round += 1
	set_process(false)
	_hiss.stop()
	mercury = 0.0
	_show(0.0)
	_cuff.show()
	_worn.hide()


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		squeeze()
	elif event.is_action_pressed(&"extra"):
		note()


func squeeze() -> void:
	mercury = minf(mercury + randf_range(15.0, 21.0), TOP - 6.0)
	_nudge = 5.0
	sound("hospital_consulting_squeeze", Vector3(0.2, 0.8, 0.1), -6.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(_bulb, ^"scale", Vector3(0.62, 1.05, 0.62), 0.08)
	tween.tween_property(_bulb, ^"scale", Vector3.ONE, 0.2)
	if mercury > 160.0 and not _pumped:
		_pumped = true
		_station.say_hint("[S]  Let it down slowly     [Q]  Note where the beats start, and where they stop     [Esc]  Take it off")
		say("pressure_down")


## Notes the reading: the first beat, and then the last.
func note() -> void:
	if not _pumped or noted.size() >= 2:
		return
	_pins[noted.size()].show()
	_pins[noted.size()].position.y = FOOT.y + mercury * RISE
	noted.append(roundi(mercury))
	sound("hospital_consulting_pen", Vector3(0.21, 0.77, -0.07), -6.0)
	_slip.text = str(noted[0]) + (" / %d" % noted[1] if noted.size() > 1 else " /")
	if noted.size() < 2:
		return
	write_on_chart("pressure", result())
	say("pressure_good" if is_good() else "pressure_odd")
	_station.say_hint("[S]  Let it down     [Esc]  Take it off")


## True if both notes are about where the beats really were.
func is_good() -> bool:
	return noted.size() == 2 and absf(noted[0] - upper) < 9.0 and absf(noted[1] - lower) < 9.0


func result() -> String:
	var line := "%d over %d" % [noted[0], noted[1]]
	if noted[1] >= noted[0]:
		return line + ". Upside down, but steady"
	return line + (", and a good ear for it" if is_good() else ". A generous reading")


func _process(delta: float) -> void:
	var is_open := _station.stick().y > 0.3 and mercury > 0.0
	mercury = maxf(mercury - (16.0 if is_open else 0.5) * delta, 0.0)
	if is_open != _hiss.playing:
		if is_open:
			_hiss.play()
		else:
			_hiss.stop()
	_nudge = move_toward(_nudge, 0.0, delta * 22.0)
	_until_beat -= delta
	if _until_beat <= 0.0:
		_until_beat = 60.0 / 68.0
		if mercury < upper and mercury > lower:
			# Sharp at first, and duller until it is gone.
			var along := inverse_lerp(lower, upper, mercury)
			sound("hospital_consulting_beat", Vector3(0, 1.1, 0.3), lerpf(-17.0, 2.0, sqrt(along)), lerpf(0.8, 1.05, along))
			_nudge = maxf(_nudge, 1.6)
	_show(mercury + _nudge * sin(_until_beat * 34.0) * 0.4)


func _show(reading: float) -> void:
	var tall := maxf(reading, 0.0) * RISE + 0.003
	_column.scale.y = tall
	_column.position.y = FOOT.y - 0.003 + tall / 2.0
