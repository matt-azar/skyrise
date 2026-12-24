class_name HospitalConsultingMeasure
extends HospitalConsultingProp
## The tall scale. The visitor balances the beam with two sliding weights, and what is
## in their hands counts. Then the rod comes down on top of their head, wherever it is.

const PIVOT := Vector3(-0.17, 1.345, -0.19)
const NOTCH := 50.0 ## Pounds for each notch of the big weight.
const NOTCHES := 5
const LONG := 0.36 ## Meters of beam that the numbers take up.
const START := 0.06
const EYE := Vector3(0.02, 1.62, 0.2)

var weight := 150.0 ## What the visitor weighs just now.
var big := 0 ## Notches of the big weight.
var small := 0.0 ## Pounds on the small one.
var height := 0.0 ## Where the rod stopped, in meters.
var phase: StringName = &""

var _station: PropStation
var _beam: Node3D
var _big: Node3D
var _small: Node3D
var _rod: Node3D
var _angle := 0.0
var _speed := 0.0
var _steady := 0.0
var _ticked := 0.0
var _tilt := 0.0


func _ready() -> void:
	_station = station("Step on the scale", "", Vector3(0.5, 0.9, 0.4), Vector3(0, 1.35, -0.08), EYE, Vector3(0.03, 1.3, -0.19))
	_station.field_of_view = 58.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	set_process(false)
	_beam = pivot(PIVOT)
	var bars := BowlingAssembly.new()
	bars.box(Vector3(0.47, 0.022, 0.006), Vector3(0.225, 0.02, 0.018), STEEL)
	bars.box(Vector3(0.47, 0.026, 0.008), Vector3(0.225, -0.03, 0.018), STEEL)
	bars.box(Vector3(0.012, 0.09, 0.02), Vector3(-0.004, -0.004, 0.012), STEEL)
	bars.box(Vector3(0.008, 0.07, 0.012), Vector3(0.452, -0.004, 0.018), STEEL)
	bars.box(Vector3(0.022, 0.004, 0.006), Vector3(0.467, -0.003, 0.018), BRASS)
	bars.cylinder(0.014, 0.05, Vector3(-0.045, -0.004, 0.012), BRASS, Vector3(0, 0, 90), 16)
	for i: int in 51:
		var x := START + LONG * i / 50.0
		bars.box(Vector3(0.0009, 0.009 if i % 5 == 0 else 0.005, 0.0004), Vector3(x, 0.0125 + (0.002 if i % 5 == 0 else 0.0), 0.0213), INK)
		if i % 10 == 0:
			bars.text(str(i), 0.011, Vector3(x, 0.0245, 0.0214), INK, "sign")
	for i: int in NOTCHES + 1:
		bars.text(str(i * 50), 0.013, Vector3(START + LONG * i / NOTCHES, -0.033, 0.0224), INK, "sign")
	part(bars.build(), Vector3.ZERO, _beam).visibility_range_end = 0.0
	_small = pivot(Vector3(START, 0.02, 0.018), _beam)
	var little := BowlingAssembly.new()
	little.rounded(Vector3(0.022, 0.012, 0.022), 0.003, Vector3(0, 0.017, 0), BRASS)
	little.prism(PackedVector2Array([Vector2(-0.009, 0.004), Vector2(0.009, 0.004), Vector2(0, -0.007)]), 0.002, Vector3(0, 0.0125, 0.0105), BRASS)
	little.cylinder(0.004, 0.012, Vector3(0, 0.028, 0), BRASS, Vector3.ZERO, 10)
	part(little.build(), Vector3.ZERO, _small)
	_big = pivot(Vector3(START, -0.03, 0.018), _beam)
	var large := BowlingAssembly.new()
	large.rounded(Vector3(0.05, 0.036, 0.03), 0.006, Vector3(0, -0.034, 0), "#26282b r0.4 m0.3")
	large.box(Vector3(0.007, 0.034, 0.024), Vector3(-0.021, -0.006, 0), "#26282b r0.4 m0.3")
	large.box(Vector3(0.007, 0.034, 0.024), Vector3(0.021, -0.006, 0), "#26282b r0.4 m0.3")
	large.prism(PackedVector2Array([Vector2(-0.006, 0), Vector2(0.006, 0), Vector2(0, 0.008)]), 0.002, Vector3(0, -0.019, 0.0145), "#e9e4d4 r0.5")
	part(large.build(), Vector3.ZERO, _big)
	# The rod for heights: marks on the still part, and a paddle that comes down
	var marks := BowlingAssembly.new()
	for inch: int in range(50, 85):
		marks.box(Vector3(0.018 if inch % 6 == 0 else 0.01, 0.0012, 0.0005), Vector3(0.02, inch * 0.0254, -0.2435), INK)
	part(marks.build(), Vector3.ZERO)
	_rod = pivot(Vector3(0.02, 2.14, -0.25))
	var paddle := BowlingAssembly.new()
	paddle.rounded(Vector3(0.05, 0.03, 0.035), 0.005, Vector3(0, 0, 0.004), STEEL)
	paddle.rounded(Vector3(0.09, 0.008, 0.42), 0.003, Vector3(0, 0.004, 0.22), BIRCH)
	paddle.rounded(Vector3(0.09, 0.03, 0.01), 0.003, Vector3(0, -0.008, 0.428), BIRCH)
	part(paddle.build(), Vector3.ZERO, _rod)
	_hang(-0.1)
	Hospital.listen_to(self, "loop_hospital_consulting_heard_metal", "Everybody who ever stood here, added up.")


## What the visitor weighs, with whatever is in their hands.
func weigh() -> float:
	var own := float(recall("weight", 0.0))
	if own <= 0.0:
		own = roundf(randf_range(126, 184) * 2.0) / 2.0
		keep("weight", own)
	var held := Hands.carried(self)
	return own + (held.mass * 2.2046 if held != null else 0.0)


func _begin() -> void:
	_round += 1
	phase = &"weigh"
	weight = weigh()
	big = 0
	small = 0.0
	height = 0.0
	_steady = 0.0
	_tilt = 0.0
	_place()
	_station.say_hint("[W] [S]  Big weight     [A] [D]  Small weight     [Esc]  Step off")
	sound("hospital_consulting_beam", PIVOT, -8.0)
	say("measure_start")
	set_process(true)


func _finish() -> void:
	_round += 1
	phase = &""
	set_process(false)
	big = 0
	small = 0.0
	_place()
	_hang(-0.1)
	create_tween().tween_property(_rod, ^"position:y", 2.14, 0.5)


func _pressed(event: InputEvent) -> void:
	if phase == &"weigh":
		if event.is_action_pressed(&"forward"):
			move_big(1)
		elif event.is_action_pressed(&"back"):
			move_big(-1)
	elif phase == &"weighed" and event.is_action_pressed(&"fire"):
		lower_rod()


func move_big(by: int) -> void:
	var to := clampi(big + by, 0, NOTCHES)
	if to == big:
		return
	big = to
	_place()
	_speed += by * 0.5
	sound("hospital_consulting_big_poise", PIVOT, -5.0, randf_range(0.97, 1.03))


func set_small(pounds: float) -> void:
	small = clampf(pounds, 0.0, 50.0)
	_place()
	if absf(small - _ticked) >= 1.0:
		_ticked = small
		sound("hospital_consulting_poise", PIVOT, -16.0, randf_range(0.95, 1.05))


func reading() -> float:
	return big * NOTCH + small


func _place() -> void:
	_big.position.x = START + LONG * big / NOTCHES
	_small.position.x = START + LONG * small / 50.0


func _process(delta: float) -> void:
	if phase == &"weigh":
		var push := _station.stick().x
		if push != 0.0:
			var speed := 14.0 if absf(weight - reading()) > 4.0 else 4.0
			set_small(small + push * speed * delta)
		# Too little weight on the beam and its end floats up.
		var goal := clampf((weight - reading()) * 0.02, -0.085, 0.085)
		_speed += ((goal - _angle) * 60.0 - _speed * 5.0) * delta
		var next := _angle + _speed * delta
		if absf(next) > 0.075:
			if absf(_speed) > 0.12:
				sound("hospital_consulting_beam", PIVOT + Vector3(0.45, 0, 0), -14.0, 1.2)
			_speed *= -0.25
		_hang(clampf(next, -0.075, 0.075))
		_steady = _steady + delta if absf(weight - reading()) < 0.8 and absf(_angle) < 0.02 else 0.0
		if _steady > 1.0:
			_balanced()
	elif phase == &"rod" or phase == &"done":
		var tall := lerpf(Player.STAND_HEIGHT, Player.CROUCH_HEIGHT, 1.0 if Input.is_action_pressed(&"crouch") else 0.0)
		_tilt = move_toward(_tilt, 1.0 if phase == &"rod" else 0.0, delta * 1.6)
		var eye := Vector3(EYE.x, tall - Player.EYE_BELOW_TOP, EYE.z)
		if phase == &"rod":
			var before := _rod.position.y
			_rod.position.y = maxf(before - 0.32 * delta, tall)
			if floori(before / 0.0254) != floori(_rod.position.y / 0.0254):
				sound("hospital_consulting_ratchet", _rod.position, -8.0)
			if _rod.position.y <= tall + 0.001:
				_measured(tall)
		var focus := Vector3(0.03, 1.3, -0.19).lerp(Vector3(0.02, _rod.position.y, -0.15), smoothstep(0.0, 1.0, _tilt))
		_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye, Vector3.UP), eye))


func _hang(angle: float) -> void:
	_angle = angle
	_beam.rotation.z = angle


func _balanced() -> void:
	phase = &"weighed"
	_speed = 0.0
	create_tween().tween_method(_hang, _angle, 0.0, 0.2)
	sound("hospital_consulting_poise", PIVOT, -4.0, 0.7)
	say("measure_rod")
	_station.say_hint("[Space]  Lower the rod     [Esc]  Step off")


func lower_rod() -> void:
	phase = &"rod"
	_station.say_hint("[Ctrl]  Duck     [Esc]  Step off")


func _measured(tall: float) -> void:
	phase = &"done"
	height = tall
	sound("hospital_consulting_pat", _rod.position, 0.0)
	write_on_chart("measure", result())
	say("measure_done" if tall > 1.5 else "measure_short")
	_station.say_hint("[Esc]  Step off")


func result() -> String:
	var inches := roundi(height / 0.0254)
	var held := Hands.carried(self)
	var line := "%d ft %d in, %d lb" % [inches / 12, inches % 12, roundi(weight)]
	return line + (", holding " + held.title.to_lower() if held != null and held.title.length() < 26 else "")
