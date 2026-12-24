class_name HospitalFrontGurney
extends HospitalFrontRolling
## A gurney in the passage. Push it from the end, or lie down and look at the ceiling.

const PUSH_EYE := Vector3(0, 1.62, -1.3)
const LIE_EYE := Vector3(0, 0.97, -0.58)
const CEILING: Array[String] = ["Somebody ought to paint the ceiling. Everyone who could tell them is lying down.", "The crack over there is the shape of a rabbit. It was a boat last night.", "Nobody comes. It is very restful."]

var _push: PropStation
var _lie: PropStation
var _casters: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _lying := 0.0
var _said := 0
var _stood := Vector3.INF


func _build() -> void:
	Blocks.add_shape(self, "Solid", Vector3(0.62, 0.86, 1.86), Vector3(0, 0.45, 0))
	var steel := HospitalFront.STEEL
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.6, 0.1, 1.84), 0.04, Vector3(0, 0.83, 0), HospitalFront.LEATHER)
	made.rounded(Vector3(0.615, 0.03, 1.5), 0.012, Vector3(0, 0.872, 0.12), "#e9e5d8 r0.95")
	made.rounded(Vector3(0.625, 0.036, 0.56), 0.016, Vector3(0, 0.88, 0.5), "#17307f r0.95")
	for i: int in 2:
		made.box(Vector3(0.627, 0.0375, 0.03), Vector3(0, 0.88, 0.32 + i * 0.07), "#e9e5d8 r0.95")
	made.rounded(Vector3(0.44, 0.09, 0.3), 0.042, Vector3(0, 0.915, -0.7), "#ece9de r0.95")
	for side: float in [-1.0, 1.0]:
		var x := side * 0.31
		made.tube([Vector3(x, 0.77, -0.92), Vector3(x, 0.77, 0.92)], 0.013, steel)
		made.tube([Vector3(x, 0.26, -0.72), Vector3(x, 0.26, 0.72)], 0.012, steel)
		made.tube([Vector3(x, 0.8, -0.35), Vector3(x + side * 0.012, 1.02, -0.32), Vector3(x + side * 0.012, 1.05, -0.28), Vector3(x + side * 0.012, 1.05, 0.38), Vector3(x + side * 0.012, 1.02, 0.42), Vector3(x, 0.8, 0.45)], 0.009, steel)
		for z: float in [-0.78, 0.78]:
			made.tube([Vector3(x, 0.77, z), Vector3(x, 0.17, z)], 0.014, steel)
	for z: float in [-0.92, 0.92]:
		made.tube([Vector3(-0.31, 0.77, z), Vector3(0.31, 0.77, z)], 0.013, steel)
	made.tube([Vector3(-0.27, 0.8, -0.92), Vector3(-0.27, 0.94, -0.98), Vector3(0.27, 0.94, -0.98), Vector3(0.27, 0.8, -0.92)], 0.012, steel)
	made.box(Vector3(0.58, 0.012, 1.4), Vector3(0, 0.265, 0), HospitalFront.STEEL)
	made.rounded(Vector3(0.36, 0.09, 0.5), 0.035, Vector3(0, 0.316, -0.3), "#e9e5d8 r0.95")
	made.cylinder(0.055, 0.6, Vector3(0.08, 0.33, 0.4), HospitalFront.COBALT, Vector3(90, 0, 0), 20)
	HospitalFront.still(self, made)
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.78, 0.78]:
			var fork := pivot(Vector3(x, 0.17, z))
			made = BowlingAssembly.new()
			for leg: float in [-1.0, 1.0]:
				made.tube([Vector3(leg * 0.01, 0, 0), Vector3(leg * 0.02, -0.03, -0.01), Vector3(leg * 0.02, -0.09, -0.035)], 0.005, steel, 6)
			HospitalFront.still(fork, made)
			var wheel := pivot(Vector3(0, -0.09, -0.035), fork)
			made = BowlingAssembly.new()
			made.cylinder(0.08, 0.026, Vector3.ZERO, HospitalFront.RUBBER, Vector3(0, 0, 90), 22)
			made.cylinder(0.05, 0.03, Vector3.ZERO, "#ece9de r0.35", Vector3(0, 0, 90), 18)
			made.cylinder(0.012, 0.036, Vector3.ZERO, steel, Vector3(0, 0, 90), 10)
			for i: int in 3:
				made.box(Vector3(0.031, 0.075, 0.008), Vector3.ZERO, steel, Vector3(i * 60.0, 0, 0))
			HospitalFront.still(wheel, made)
			_casters.append(fork)
			_wheels.append(wheel)
	_push = ride("Push the gurney", "[W] [S]  Push      [A] [D]  Turn      [Esc]  Let go", Vector3(0.62, 0.4, 0.22), Vector3(0, 0.95, -0.97), PUSH_EYE)
	_push.name = "Push"
	_lie = station("Lie down", "Mouse  Look      [Esc]  Get up", Vector3(0.62, 0.3, 1.5), Vector3(0, 0.95, 0.12), LIE_EYE, LIE_EYE + Vector3(0, 1.0, 0.35))
	_lie.process_priority = -5
	_lie.began.connect(func() -> void:
		_look = Vector2(0, 0.9)
		_lying = 0.0
		sound("hotel_sheet", Vector3(0, 0.9, 0), -10.0)
		set_process(true))
	_lie.finished.connect(func() -> void: set_process(false))
	_lie.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_glance(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity))


func _mount() -> void:
	_bounds = Vector3(0.66, 0.8, 2.5)
	_middle = Vector3(0, 0.56, -0.32)
	_body_at = Vector3(0, 0, -1.28)
	_stood = _riding.player.global_position
	super()
	if _fits(global_transform):
		_stood = Vector3.INF
		_rider.place(global_transform * _body_at + Vector3.UP * 0.02)
	else:
		Captions.say(self, "There is no room to stand at this end.")
		_riding.leave.call_deferred()


## Whoever pushes already stands on open floor.
func _way_off(rider: Player) -> Vector3:
	return _stood if _stood != Vector3.INF else rider.global_position


func _drive(delta: float, stick: Vector2) -> void:
	speed = move_toward(speed, -stick.y * (1.7 if stick.y < 0.0 else 0.9), (1.5 if absf(stick.y) > 0.1 else 0.9) * delta)
	turning = move_toward(turning, -stick.x * 0.95 * clampf(0.45 + absf(speed), 0.0, 1.0), 2.2 * delta)


func _moved(far: float, turned: float) -> void:
	for i: int in 4:
		var x := _casters[i].position.x
		var z := _casters[i].position.z
		var drift := Vector2(turned * z, far - turned * x)
		if drift.length() > 0.0004:
			_casters[i].rotation.y = lerp_angle(_casters[i].rotation.y, atan2(drift.x, drift.y), minf(1.0, drift.length() * 12.0))
			_wheels[i].rotation.x += drift.length() / 0.08


func _aim(_delta: float) -> void:
	_riding.aim(global_transform * _head(PUSH_EYE))


func _process(delta: float) -> void:
	if not _lie.in_use():
		super(delta)
		return
	var before := _lying
	_lying += delta
	if before < 9.0 and _lying >= 9.0:
		Captions.say(self, CEILING[_said % CEILING.size()])
		_said += 1
	_look = Vector2(clampf(_look.x, -1.3, 1.3), clampf(_look.y, -0.3, 1.35))
	var breath := sin(_lying * 1.1) * 0.004
	var head := Basis(Vector3.UP, PI + _look.x) * Basis(Vector3.RIGHT, _look.y)
	_lie.aim(global_transform * Transform3D(head, LIE_EYE + Vector3(0, breath, 0)))
