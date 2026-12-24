class_name PierBumpersCar
extends Node3D
## One bumper car: a round 1950s body on a rubber ring, with nobody in it. Its
## origin is on the floor under its middle and it faces -Z. PierBumpersRink moves it.

## The body's outline is a squarish ellipse, this wide and long to each side.
const HALF := Vector2(0.465, 0.725)
const SQUARE := 2.5
const COCKPIT := Vector2(0.335, 0.385)
const COCKPIT_BACK := 0.15
const SHOULDER := 0.42 # Where the sides begin to curve in.
const AROUND := 44
const EYE := Vector3(0, 1.1, 0.27)
const COUNTER := Vector3(0, 0.785, -0.265)
const WHEEL_AT := Vector3(0, 0.79, -0.045)

static var _body_mesh: ArrayMesh
static var _wheel_mesh: ArrayMesh

## Everything on the springs. The rider's eyes go along with it.
var body := Node3D.new()
var tip: Vector3 # Where the pole touches the net, from the car.
var hit_ago := 9.0

var _wheel: MeshInstance3D
var _model: MeshInstance3D
var _tilt := Vector3.ZERO # Radians about x and z, and meters up in y.
var _tilting := Vector3.ZERO


func _init(paint: Color, trim: Color, number: int, pole: float) -> void:
	tip = Vector3(0, pole, 0.74)
	add_child(body)
	if _body_mesh == null:
		_body_mesh = _build_body(pole)
		_wheel_mesh = _build_wheel()
	_model = _show(_body_mesh, paint, trim, number)
	_model.extra_cull_margin = 0.2
	_wheel = _show(_wheel_mesh, paint, trim, number)
	_wheel.position = WHEEL_AT
	_wheel.basis = _wheel_turn(0.0)


func _show(mesh: Mesh, paint: Color, trim: Color, number: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.set_instance_shader_parameter(&"paint", paint)
	node.set_instance_shader_parameter(&"trim", trim)
	node.set_instance_shader_parameter(&"number", float(number))
	node.set_instance_shader_parameter(&"luck", number * 1.37)
	body.add_child(node)
	return node


func light(power: float) -> void:
	_model.set_instance_shader_parameter(&"power", power)


func follow(car: PierBumpersRink.Car, ground: float) -> void:
	position = Vector3(car.at.x, ground, car.at.y)
	rotation.y = car.yaw


## Rocks the body on its springs. `push` is the way it was knocked, in meters a second.
func knock(push: Vector2) -> void:
	var own := push.rotated(rotation.y) # x to the car's right, y to its back.
	_tilting += Vector3(own.y * 0.55, absf(own.length()) * 0.16, -own.x * 0.55)
	hit_ago = 0.0


func sway(delta: float, steer: float) -> void:
	hit_ago += delta
	_tilting -= (_tilt * 190.0 + _tilting * 11.0) * delta
	_tilt = (_tilt + _tilting * delta).clampf(-0.11, 0.11)
	body.basis = Basis.from_euler(Vector3(_tilt.x, 0, _tilt.z))
	body.position.y = maxf(_tilt.y, -0.015)
	_wheel.basis = _wheel_turn(steer)


static func _wheel_turn(steer: float) -> Basis:
	return Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, -steer * 1.7)


# The body

static func _edge(turn: float, half: Vector2, back := 0.0) -> Vector2:
	var c := cos(turn)
	var s := sin(turn)
	return Vector2(signf(c) * pow(absf(c), 2.0 / SQUARE) * half.x, signf(s) * pow(absf(s), 2.0 / SQUARE) * half.y + back)


## How high the rim of the cockpit is at this angle: lowest at the elbows, highest behind the head.
static func _rim(turn: float) -> float:
	var s := sin(turn)
	return 0.655 + (0.085 * s * s if s < 0.0 else 0.17 * pow(s, 1.5))


## The body from the shoulder, at `part` 0, over the top to the cockpit's rim, at 1.
static func surface(turn: float, part: float) -> Vector3:
	var low := _edge(turn, HALF)
	var high := _edge(turn, COCKPIT, COCKPIT_BACK)
	var angle := part * PI / 2.0
	var inward := 1.0 - pow(cos(angle), 0.75)
	var up := pow(sin(angle), 0.8)
	var at := low.lerp(high, inward)
	return Vector3(at.x, lerpf(SHOULDER, _rim(turn), up), at.y)


## The point of the right side at this height and distance back.
static func _side(back: float, up: float) -> Vector3:
	var from := -PI / 2.0
	var to := PI / 2.0
	var found := Vector3.ZERO
	for i: int in 18:
		var turn := (from + to) / 2.0
		var part := clampf(asin(pow(clampf((up - SHOULDER) / (_rim(turn) - SHOULDER), 0.0, 1.0), 1.0 / 0.8)) / (PI / 2.0), 0.0, 1.0)
		found = surface(turn, part)
		if found.z < back:
			from = turn
		else:
			to = turn
	found.y = up
	return found


static func _spear(back: float) -> float:
	return 0.5 - 0.1 * smoothstep(-0.55, 0.15, back) + 0.12 * smoothstep(0.2, 0.55, back)


static func _ring_of(half: Vector2, height: float, back := 0.0) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i: int in AROUND + 1:
		var at := _edge(TAU * i / AROUND, half, back)
		row.append(Vector3(at.x, height, at.y))
	return row


static func _build_body(pole: float) -> ArrayMesh:
	var m := PierBumpersMesh.new()
	# The shell, with a skirt that tucks in under the bumper.
	var shell: Array[PackedVector3Array] = [_ring_of(HALF - Vector2.ONE * 0.05, 0.13), _ring_of(HALF - Vector2.ONE * 0.012, 0.2), _ring_of(HALF, 0.3)]
	for i: int in 15:
		var row := PackedVector3Array()
		for j: int in AROUND + 1:
			row.append(surface(TAU * j / AROUND, i / 14.0))
		shell.append(row)
	m.sheet(shell, "paint", false, true)
	# Inside: painted wood down to a floor of ribbed rubber.
	var well: Array[PackedVector3Array] = [_ring_of(COCKPIT - Vector2.ONE * 0.02, 0.23, COCKPIT_BACK), _ring_of(COCKPIT - Vector2.ONE * 0.004, 0.5, COCKPIT_BACK)]
	var rim := PackedVector3Array()
	var roll: Array[Vector3] = []
	for j: int in AROUND + 1:
		rim.append(surface(TAU * j / AROUND, 1.0))
		roll.append(rim[j] + Vector3.UP * 0.004)
	well.append(rim)
	m.sheet(well, "wood", true, true)
	m.rod(roll, 0.017, "leather", 8)
	m.block(Vector3(0.62, 0.02, 0.72), Vector3(0, 0.23, COCKPIT_BACK), "dark")
	for i: int in 7:
		m.block(Vector3(0.5, 0.008, 0.012), Vector3(0, 0.243, -0.16 + i * 0.04), "gray")
	# The rubber ring, a steel band in its groove, and what is left of its white line.
	for spec: Array in [[0.0, 0.205, 0.05], [0.028, 0.265, 0.062], [0.0, 0.325, 0.045]]:
		m.rod(_loop(HALF + Vector2.ONE * float(spec[0]), spec[1]), spec[2], "rubber", 8)
	m.rod(_loop(HALF + Vector2.ONE * 0.089, 0.292), 0.0065, "tape", 5)
	m.rod(_loop(HALF + Vector2.ONE * 0.004, 0.372), 0.008, "chrome", 6)
	for i: int in 14: # Bolts
		var at := _edge(TAU * (i + 0.5) / 14, HALF + Vector2.ONE * 0.089)
		m.ball(Vector3.ONE * 0.02, Vector3(at.x, 0.247, at.y), "chrome", 6)
	_add_face(m)
	_add_sides(m)
	_add_cabin(m)
	_add_pole(m, pole)
	return m.commit()


static func _loop(half: Vector2, height: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	path.assign(_ring_of(half, height))
	path.append(path[1])
	return path


## The grin, headlamps and hood.
static func _add_face(m: PierBumpersMesh) -> void:
	var mouth: Array[Vector3] = []
	var hole: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i: int in 25:
		var turn := TAU * i / 24.0
		var at := _nose(cos(turn) * 0.2, 0.475 + sin(turn) * 0.062)
		mouth.append(at + Vector3.FORWARD * 0.006)
		hole[0].append(_nose(0, 0.475) + Vector3.FORWARD * 0.003)
		hole[1].append(at + Vector3.FORWARD * 0.003)
	mouth.append(mouth[1])
	m.sheet(hole, "dark", true)
	m.sheet(hole, "dark")
	m.rod(mouth, 0.012, "chrome", 8)
	for i: int in 7: # Teeth. One is gone.
		if i == 4:
			continue
		var x := (i - 3) * 0.05
		var tall := 0.054 * sqrt(1.0 - pow(x / 0.2, 2))
		m.limb([_nose(x, 0.475 - tall) + Vector3.FORWARD * 0.004, _nose(x, 0.475) + Vector3.FORWARD * 0.02, _nose(x, 0.475 + tall) + Vector3.FORWARD * 0.004], [0.008, 0.014, 0.008], "chrome", 8)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.292, 0.56, -0.548)
		var way := Vector3(side * 0.1, 0.02, -1).normalized()
		m.turned([Vector2(0.0, -0.13), Vector2(0.03, -0.12), Vector2(0.058, -0.08), Vector2(0.075, -0.02), Vector2(0.078, 0.02)], at, "paint", way, 20)
		m.ring(0.073, 0.012, Transform3D(Basis(Quaternion(Vector3.UP, way)), at + way * 0.024), "chrome", 20, 8)
		m.turned([Vector2(0.066, 0.022), Vector2(0.05, 0.036), Vector2(0.026, 0.044), Vector2(0.0, 0.047)], at, "lens", way, 18)
		m.limb([at + Vector3(0, 0.078, -0.03), at + Vector3(0, 0.088, 0.02), at + Vector3(0, 0.06, 0.12)], [0.004, 0.012, 0.003], "chrome", 6)
	var spine: Array[Vector3] = []
	for i: int in 12:
		spine.append(surface(-PI / 2.0, lerpf(0.42, 0.97, i / 11.0)) + Vector3.UP * 0.004)
	m.rod(spine, 0.01, "chrome", 8)
	# A little rocket on the hood.
	var nose := surface(-PI / 2.0, 0.6) + Vector3(0, 0.034, 0)
	m.limb([nose + Vector3(0, -0.012, -0.12), nose + Vector3(0, 0, -0.06), nose + Vector3(0, 0.008, 0.02), nose + Vector3(0, 0.012, 0.1)], [0.002, 0.016, 0.02, 0.006], "chrome", 10)
	for side: float in [-1.0, 1.0]:
		m.limb([nose + Vector3(0, 0, 0.0), nose + Vector3(side * 0.05, 0.004, 0.07), nose + Vector3(side * 0.075, 0.006, 0.12)], [0.012, 0.007, 0.002], "chrome", 6)


## A point of the nose, `aside` from the middle.
static func _nose(aside: float, up: float) -> Vector3:
	var turn := -PI / 2.0
	for i: int in 12: # Close in on the angle that gives this distance.
		var part := asin(pow(clampf((up - SHOULDER) / (_rim(turn) - SHOULDER), 0.0, 1.0), 1.25)) / (PI / 2.0)
		var step := surface(turn, part).x - aside
		turn -= step * 0.9
	var last := asin(pow(clampf((up - SHOULDER) / (_rim(turn) - SHOULDER), 0.0, 1.0), 1.25)) / (PI / 2.0)
	var found := surface(turn, last)
	return Vector3(aside, up, found.z)


## The chrome spear, fins and tail lamps.
static func _add_sides(m: PierBumpersMesh) -> void:
	for side: float in [-1.0, 1.0]:
		var spear: Array[Vector3] = []
		var girth: Array[float] = []
		for i: int in 25:
			var back := lerpf(-0.6, 0.66, i / 24.0)
			var at := _side(back, _spear(back))
			spear.append(Vector3(at.x * side, at.y, at.z) + Vector3(side * 0.003, 0, 0))
			girth.append(0.004 + 0.008 * minf(i / 3.0, 1.0))
		m.limb(spear, girth, "chrome", 6)
		var fin: Array[PackedVector3Array] = []
		var tail := Vector3.ZERO
		for i: int in 11: # Each row goes up one side, over the edge and down the other.
			var t := i / 10.0
			var back := lerpf(0.08, 0.66, t)
			var foot := _side(minf(back, 0.63), 0.575)
			var top := lerpf(0.62, 0.92, pow(t, 1.25))
			var x := foot.x * lerpf(0.96, 0.99, t)
			var thick := 0.01 + 0.024 * t
			var row := PackedVector3Array()
			for one: Vector2 in [Vector2(1.7, 0), Vector2(1.1, 0.4), Vector2(0.8, 0.85), Vector2(0, 1), Vector2(-0.8, 0.85), Vector2(-1.2, 0.4), Vector2(-2.2, 0)] as Array[Vector2]:
				row.append(Vector3(side * (x + one.x * thick), lerpf(foot.y - 0.02, top, one.y), back))
			fin.append(row)
			tail = Vector3(side * x, top - 0.12, back)
		m.sheet(fin, "trim", side < 0.0)
		m.limb([tail + Vector3(0, 0, -0.16), tail + Vector3(0, 0, -0.03), tail + Vector3(0, 0, 0.012)], [0.012, 0.04, 0.043], "trim", 14)
		m.limb([tail + Vector3(0, 0, 0.005), tail + Vector3(0, 0, 0.03), tail + Vector3(0, 0, 0.05)], [0.034, 0.032, 0.012], "red_lens", 14)
		m.ring(0.037, 0.007, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), tail + Vector3(0, 0, 0.016)), "chrome", 16, 6)


static func _add_cabin(m: PierBumpersMesh) -> void:
	m.block(Vector3(0.56, 0.16, 0.36), Vector3(0, 0.315, 0.33), "wood")
	m.block(Vector3(0.55, 0.09, 0.37), Vector3(0, 0.42, 0.31), "leather", 0.035)
	for i: int in 6:
		var x := (i - 2.5) * 0.094
		m.limb([Vector3(x, 0.44, 0.475), Vector3(x, 0.6, 0.485), Vector3(x, 0.78 - 0.012 * absf(i - 2.5), 0.5)], [0.045, 0.05, 0.034], "leather", 10)
	m.block(Vector3(0.15, 0.05, 0.004), Vector3(0.12, 0.468, 0.27), "tape", 0.0, Vector3(1.5, 0.4, 0)) # A split, taped over
	# Dashboard with one dial and a slot.
	m.block(Vector3(0.5, 0.12, 0.03), Vector3(0, 0.655, -0.17), "trim", 0.012, Vector3(-0.25, 0, 0))
	m.turned([Vector2(0.034, 0), Vector2(0.036, 0.012), Vector2(0.028, 0.014), Vector2(0, 0.01)], Vector3(0.17, 0.66, -0.158), "chrome", Vector3(0, 0.25, 1), 16)
	m.block(Vector3(0.17, 0.062, 0.07), COUNTER, "iron", 0.014, Vector3(-0.35, 0, 0)) # Counts the driver's hits
	m.block(Vector3(0.142, 0.044, 0.004), COUNTER + Vector3(0, 0.0115, 0.0335), "dark", 0.0, Vector3(-0.35, 0, 0))
	m.block(Vector3(0.05, 0.006, 0.006), Vector3(-0.17, 0.665, -0.153), "dark", 0.0, Vector3(-0.25, 0, 0))
	m.rod([Vector3(0, 0.5, -0.24), WHEEL_AT + Vector3(0, -0.03, -0.045)], 0.019, "iron", 10)
	m.block(Vector3(0.1, 0.02, 0.15), Vector3(0.12, 0.29, -0.14), "gray", 0.008, Vector3(0.55, 0, 0))
	m.rod([Vector3(0.12, 0.23, -0.16), Vector3(0.12, 0.285, -0.14)], 0.01, "iron", 6)


static func _add_pole(m: PierBumpersMesh, pole: float) -> void:
	var foot := Vector3(0, 0.66, 0.675)
	m.limb([foot + Vector3(0, -0.08, 0), foot + Vector3(0, 0.1, 0), foot + Vector3(0, 0.2, 0.005), foot + Vector3(0, 0.22, 0.005)], [0.06, 0.05, 0.03, 0.02], "iron", 14)
	for i: int in 5: # The spring that holds it up
		m.ring(0.027, 0.006, Transform3D(Basis(Vector3.RIGHT, 0.12), foot + Vector3(0, 0.24 + i * 0.018, 0.006)), "iron", 14, 5)
	var top := Vector3(0, pole, 0.74)
	m.rod([foot + Vector3(0, 0.2, 0.005), Vector3(0, 1.6, 0.71), Vector3(0, pole - 0.24, 0.72)], 0.013, "chrome", 8)
	m.rod([Vector3(0, pole - 0.25, 0.72), Vector3(0, pole - 0.1, 0.7), Vector3(0, pole - 0.03, 0.66), top + Vector3(0, -0.006, -0.03), top + Vector3(0, -0.006, 0.05), Vector3(0, pole - 0.03, 0.83)], 0.008, "gold", 6)
	m.rod([Vector3(0, 0.95, 0.695), Vector3(0.02, 1.0, 0.7), Vector3(-0.02, 1.3, 0.71), Vector3(0.018, 1.7, 0.715), Vector3(-0.016, 2.1, 0.72), Vector3(0, pole - 0.2, 0.722)], 0.005, "dark", 5) # The wire down
	m.turned([Vector2(0.018, 0), Vector2(0.02, 0.05), Vector2(0.018, 0.07)], Vector3(0, 1.95, 0.7165), "tape", Vector3.UP, 10)


static func _build_wheel() -> ArrayMesh:
	var m := PierBumpersMesh.new()
	m.ring(0.158, 0.0125, Transform3D.IDENTITY, "cream", 32, 10)
	for i: int in 3:
		var turn := TAU * i / 3.0 + PI / 2.0
		var out := Vector3(cos(turn), 0, sin(turn))
		m.limb([out * 0.02 + Vector3.DOWN * 0.03, out * 0.09 + Vector3.DOWN * 0.018, out * 0.155], [0.012, 0.008, 0.007], "chrome", 6)
	m.turned([Vector2(0.018, -0.05), Vector2(0.034, -0.04), Vector2(0.036, -0.022), Vector2(0.02, -0.008), Vector2(0, -0.004)], Vector3.ZERO, "coral", Vector3.UP, 18)
	for i: int in 9: # Black tape wound where hands go
		var turn := PI * 0.86 + i * 0.05
		m.ring(0.0145, 0.003, Transform3D(Basis(Vector3.UP, -turn) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(cos(turn), 0, sin(turn)) * 0.158), "dark", 8, 4)
	return m.commit()
