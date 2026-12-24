class_name HospitalFrontWheelchair
extends HospitalFrontRolling
## The lobby's wheelchair. Each push on the rims is a stroke, and it glides between
## them. A small brass counter on the arm adds up the way for good.

const EYE := Vector3(0, 1.24, 0.02)
const WHEEL := 0.3
const CASTER := 0.075
const TOP := 2.4
const FAST := 3.5
const STROKE := 0.45 ## The part of each stroke with hands on the rims.
const REMARKS: Dictionary[int, String] = {
	120: "Went 120 meters without getting up.",
	400: "Has taken the wheelchair round the hospital. Twice.",
	1000: "One kilometer by wheelchair. Asked for a horn.",
}

var _wheels: Array[Node3D] = []
var _casters: Array[Node3D] = []
var _caster_wheels: Array[Node3D] = []
var _counter: Label3D
var _hands := 0.0
var _nod := 0.0
var _shown := -1
var _ride_from := 0.0
var _squeak := 0.0


func _build() -> void:
	Blocks.add_shape(self, "Solid", Vector3(0.62, 0.5, 0.72), Vector3(0, 0.27, 0.0))
	Blocks.add_shape(self, "Back", Vector3(0.5, 0.45, 0.08), Vector3(0, 0.74, -0.24))
	var made := BowlingAssembly.new()
	var steel := HospitalFront.STEEL
	made.rounded(Vector3(0.43, 0.055, 0.44), 0.024, Vector3(0, 0.49, 0.0), HospitalFront.LEATHER)
	made.rounded(Vector3(0.43, 0.4, 0.045), 0.02, Vector3(0, 0.75, -0.235), HospitalFront.LEATHER, Vector3(-6, 0, 0))
	for i: int in 3:
		made.box(Vector3(0.432, 0.004, 0.047), Vector3(0, 0.64 + i * 0.1, -0.223 - i * 0.0105), "#3a100c r0.6", Vector3(-6, 0, 0))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.225
		made.tube([Vector3(x, 0.14, 0.3), Vector3(x, 0.45, 0.24), Vector3(x, 0.47, 0.2), Vector3(x, 0.47, -0.2), Vector3(x, 0.52, -0.225), Vector3(x, 0.95, -0.27), Vector3(x, 0.98, -0.3), Vector3(x, 0.98, -0.4)], 0.0115, steel)
		made.tube([Vector3(x, 0.98, -0.31), Vector3(x, 0.98, -0.42)], 0.016, HospitalFront.RUBBER)
		made.tube([Vector3(x, 0.47, 0.19), Vector3(x, 0.7, 0.19), Vector3(x, 0.73, 0.16), Vector3(x, 0.73, -0.24)], 0.0105, steel)
		made.rounded(Vector3(0.055, 0.03, 0.3), 0.012, Vector3(x, 0.75, 0.0), HospitalFront.BIRCH)
		made.box(Vector3(0.006, 0.2, 0.34), Vector3(x, 0.6, -0.02), HospitalFront.COBALT)
		made.tube([Vector3(x, 0.17, -0.2), Vector3(x, 0.17, 0.26)], 0.0105, steel)
		made.tube([Vector3(x, 0.17, -0.2), Vector3(x, 0.47, -0.2)], 0.0105, steel)
		made.tube([Vector3(x, 0.4, 0.26), Vector3(x * 0.92, 0.16, 0.42), Vector3(x * 0.9, 0.1, 0.44)], 0.0105, steel)
		made.rounded(Vector3(0.17, 0.012, 0.15), 0.005, Vector3(side * 0.12, 0.1, 0.46), steel, Vector3(-14, 0, 0))
		made.cylinder(0.018, 0.09, Vector3(side * 0.265, WHEEL, -0.08), steel, Vector3(0, 0, 90), 12)
		made.tube([Vector3(side * 0.24, 0.5, 0.16), Vector3(side * 0.27, 0.58, 0.2)], 0.006, steel)
		made.ball(Vector3.ONE * 0.022, Vector3(side * 0.27, 0.585, 0.202), HospitalFront.COBALT)
	for z: float in [-0.2, 0.2]:
		made.tube([Vector3(-0.225, 0.17, z), Vector3(0.225, 0.47, z)], 0.008, steel)
		made.tube([Vector3(0.225, 0.17, z), Vector3(-0.225, 0.47, z)], 0.008, steel)
	made.text("HALE MEMORIAL", 0.034, Vector3(0, 0.83, -0.27), "#e2d6b8 r0.6", "sign", Vector3(6, 180, 0))
	made.rounded(Vector3(0.05, 0.026, 0.05), 0.006, Vector3(0.225, 0.775, 0.11), HospitalFront.BRASS)
	made.box(Vector3(0.042, 0.002, 0.018), Vector3(0.225, 0.788, 0.108), HospitalFront.BLACK)
	HospitalFront.still(self, made)
	_counter = words("0000", 0.014, Vector3(0.225, 0.7895, 0.108), Color("ece9de"), "typed")
	_counter.rotation = Vector3(-PI / 2.0, PI, 0)
	var wheel := _wheel(WHEEL, 0.017, 18, true)
	for side: float in [-1.0, 1.0]:
		var hub := pivot(Vector3(side * 0.275, WHEEL, -0.08))
		part(wheel, Vector3.ZERO, hub).rotation.y = 0.0 if side > 0.0 else PI
		_wheels.append(hub)
		var fork := pivot(Vector3(side * 0.225, 0.14, 0.31))
		made = BowlingAssembly.new()
		made.cylinder(0.012, 0.03, Vector3(0, 0.005, 0), steel, Vector3.ZERO, 12)
		for leg: float in [-1.0, 1.0]:
			made.tube([Vector3(leg * 0.012, 0, 0), Vector3(leg * 0.017, -0.02, -0.01), Vector3(leg * 0.017, CASTER - 0.14, -0.04)], 0.004, steel, 6)
		HospitalFront.still(fork, made)
		var small := pivot(Vector3(0, CASTER - 0.14, -0.04), fork)
		part(_wheel(CASTER, 0.012, 6, false), Vector3.ZERO, small)
		_casters.append(fork)
		_caster_wheels.append(small)
	ride("Sit in the wheelchair", "[W] [S]  Push      [A] [D]  Turn      [Shift]  Push hard      [Space]  Brake      [Esc]  Get out",
			Vector3(0.62, 0.9, 0.8), Vector3(0, 0.5, 0.02), EYE)


## A wheel turning round its x axis: tire, rim, spokes, and a rim to push on outside.
func _wheel(radius: float, tire: float, spokes: int, rim: bool) -> Mesh:
	var made := BowlingAssembly.new()
	var count := 30 if rim else 16
	for hoop: Array in [[radius - tire, tire, HospitalFront.RUBBER, 0.0], [radius - tire * 2.4, tire * 0.55, HospitalFront.STEEL, 0.0]] + ([[radius - 0.045, 0.0085, HospitalFront.STEEL, 0.045]] if rim else []):
		var path: Array[Vector3] = []
		for i: int in count + 1:
			path.append(Vector3(hoop[3], cos(TAU * i / count) * float(hoop[0]), sin(TAU * i / count) * float(hoop[0])))
		made.tube(path, hoop[1], hoop[2], 7)
	for i: int in spokes:
		var way := Vector3(0, cos(TAU * i / spokes), sin(TAU * i / spokes))
		var skew := Vector3(0, -way.z, way.y) * (0.018 if i % 2 else -0.018) * radius / 0.3
		made.tube([way * 0.02 + skew + Vector3(0.012 if i % 2 else -0.012, 0, 0), way * (radius - tire * 2.4)], 0.0018 if rim else 0.004, HospitalFront.STEEL, 4)
	if rim:
		for i: int in 6:
			var way := Vector3(0, cos(TAU * i / 6.0 + 0.2), sin(TAU * i / 6.0 + 0.2))
			made.tube([way * (radius - 0.045), way * (radius - 0.045) + Vector3(0.045, 0, 0)], 0.004, HospitalFront.STEEL, 5)
	made.cylinder(0.03 if rim else 0.014, 0.04 if rim else 0.02, Vector3.ZERO, HospitalFront.STEEL, Vector3(0, 0, 90), 14)
	return made.build()


## How far it has been, in meters, ever.
func meters() -> float:
	return float(HospitalFront.memory(self).get("front_meters", 0.0))


func _mount() -> void:
	super()
	_hands = 0.0
	_ride_from = meters()
	sound("hotel_coat", Vector3(0, 0.5, 0), -14.0)
	_show_counter()


func _dismount() -> void:
	super()
	fact("hospital_wheelchair")


func _drive(delta: float, stick: Vector2) -> void:
	var hard := Input.is_action_pressed(&"sprint")
	var braking := _is_braking()
	var pull := 0.0
	if not braking and absf(stick.y) > 0.1:
		var before := _hands
		_hands += delta / (0.66 if hard else 0.9)
		if _hands >= 1.0 or before == 0.0:
			_hands = fmod(_hands, 1.0)
			sound("hospital_front_stroke", Vector3(0, 0.4, 0), -17.0 if not hard else -13.0, randf_range(0.92, 1.08))
		if _hands < STROKE:
			var most := (FAST if hard else TOP) if stick.y < 0.0 else 1.1
			var way := -signf(stick.y)
			var room := clampf(1.0 - maxf(speed * way, 0.0) / most, 0.0, 1.0)
			pull = way * sin(PI * _hands / STROKE) * (7.5 if hard else 5.2) * absf(stick.y) * room
			_nod = lerpf(_nod, 0.045 * way, 1.0 - exp(-9.0 * delta))
	else:
		_hands = 0.0
	_nod = lerpf(_nod, 0.0, 1.0 - exp(-3.5 * delta))
	var fall := -9.8 * _slope * 0.55
	if absf(stick.y) > 0.1 and signf(fall) == signf(stick.y): # Uphill is slow, but never too much.
		fall = 0.0
		pull *= 0.6
	if braking and absf(speed) < 0.15:
		speed = 0.0
		fall = 0.0
	speed += (pull + fall) * delta
	var drag := 0.2 + 0.13 * absf(speed) + 0.25 * absf(turning) * minf(absf(speed), 1.0)
	speed = move_toward(speed, 0.0, (drag + (4.5 if braking else 0.0)) * delta)
	if absf(speed) > 5.0:
		speed = signf(speed) * 5.0
	var wanted := -stick.x * lerpf(1.9, 1.2, clampf(absf(speed) / FAST, 0.0, 1.0))
	turning = move_toward(turning, wanted, (6.0 if absf(wanted) > 0.01 else 4.0) * delta)


func _moved(far: float, turned: float) -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_wheels[i].rotation.x += (far + side * -turned * 0.275) / WHEEL
		var goal := atan2(-turned * 0.34 * -1.0, far) if absf(far) > 0.0003 or absf(turned) > 0.0003 else _casters[i].rotation.y
		_casters[i].rotation.y = lerp_angle(_casters[i].rotation.y, goal, minf(1.0, (absf(far) + absf(turned) * 0.34) * 14.0))
		_caster_wheels[i].rotation.x += (absf(far) + absf(turned) * 0.3) / CASTER
	if is_zero_approx(far):
		return
	var kept := HospitalFront.memory(self)
	var before := meters()
	kept["front_meters"] = before + absf(far)
	_squeak += absf(far)
	if _squeak > 7.0:
		_squeak = randf_range(0.0, 4.0)
		sound("hospital_front_squeak", Vector3(0.2, 0.15, 0.3), -24.0, randf_range(0.9, 1.15))
	_show_counter()
	var hospital := Hospital.of(self)
	for mark: int in REMARKS:
		if before < mark and before + absf(far) >= mark and hospital != null:
			hospital.remark(REMARKS[mark])
			Captions.say(self, "%d meters. That goes on your chart." % mark)


func _show_counter() -> void:
	var now := int(meters())
	if now != _shown:
		_shown = now
		_counter.text = "%04d" % (now % 10000)


func _aim(delta: float) -> void:
	# Turn the head back to the front once under way.
	if absf(speed) > 0.6 and absf(_look.x) < 0.5:
		_look.x = lerpf(_look.x, 0.0, 1.0 - exp(-0.7 * delta))
	var eye := EYE + Vector3(0, -_nod * 0.4, _nod)
	var head := _head(eye)
	head.basis = head.basis * Basis(Vector3.RIGHT, -_nod * 0.5)
	_riding.aim(global_transform * head)
