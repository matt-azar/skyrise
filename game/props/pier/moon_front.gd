extends Prop
## The front of A Trip to the Moon: the big face the boats go in at, the painted sea,
## the sun they come out of, and the mill wheel that is said to move the water.

const WALL := -9.70
const MOON := Vector3(-4.3, 1.92, WALL + 0.03)
const SUN := Vector3(5.75, 0.05, WALL + 0.05)
const WHEEL := Vector3(2.4, 1.24, -9.49)
const RADIUS := 1.0

var _wheel: Node3D
var _spin := 0.0
var _speed := 0.0
var _wanted := 0.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	var front := PierMoonFlats.start()
	PierMoonFlats.cut(front, "front_sky", Transform3D(Basis.IDENTITY, Vector3(1.0, 0.36, WALL + 0.012)))
	PierMoonFlats.cut(front, "sun_arch", Transform3D(Basis.IDENTITY, SUN))
	for spot: Vector3 in [Vector3(-0.85, 0.06, WALL + 0.10), Vector3(4.9 - 0.9, 0.02, WALL + 0.07)]:
		PierMoonFlats.cut(front, "front_wave", Transform3D(Basis.IDENTITY, spot))
	front.set_material(PierMoonFlats.lit("front", 0.10))
	part(front.commit(), Vector3.ZERO)
	_dress_wall()
	_make_moon()
	_ring_bulbs()
	_make_wheel()
	lamp(MOON + Vector3(0.6, 0.5, 2.0), Color("ffe0a0"), 0.9, 4.5)
	_hum = loop("loop_pier_moon_wheel", WHEEL, -13.0, 9.0)
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var ride := PierMoonRide.of(self)
	if ride == null:
		return
	ride.woken.connect(_on_woken)
	ride.ran.connect(func(running: bool) -> void: _wanted = 0.62 if running else 0.2)


func _on_woken(near: bool) -> void:
	set_process(near)
	_wanted = maxf(_wanted, 0.2)
	if near:
		_hum.play()
	else:
		_hum.stop()


func _process(delta: float) -> void:
	_speed = move_toward(_speed, _wanted, delta * 0.15)
	_spin -= _speed * delta
	_wheel.rotation.z = _spin


## Flats that were left over, hung on the wall across from the boats.
func _dress_wall() -> void:
	var hung: Array[Array] = [["comet", -2.0, 2.75, 1.25], ["cloud_a", -6.6, 2.5, 1.1], ["cloud_b", -5.7, 3.0, 1.0], ["star_boy", -4.4, 2.75, 0.9], ["saturn", 0.6, 2.6, 1.25], ["cloud_b", 2.0, 3.1, 1.1], ["star_lady", 6.5, 2.35, 1.05], ["cloud_a", 7.0, 1.7, 0.9]]
	var sheets: Dictionary[String, SurfaceTool] = {}
	for flat: Array in hung:
		var sheet: String = PierMoonFlats.about(flat[0]).sheet
		if not sheets.has(sheet):
			sheets[sheet] = PierMoonFlats.start()
		PierMoonFlats.cut(sheets[sheet], flat[0], Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * float(flat[3])), Vector3(flat[1], flat[2], -5.12)))
	for sheet: String in sheets:
		sheets[sheet].set_material(PierMoonFlats.lit(sheet, 0.06))
		part(sheets[sheet].commit(), Vector3.ZERO)


## Papier-mache over chicken wire: a sheet pushed out into cheeks, a nose and lips.
func _make_moon() -> void:
	var data := PierMoonFlats.data()
	var heights: Array = data.relief
	var uv: Array = data.flats.moon_face.uv
	var count := heights.size()
	var reach := 1.78
	var tool := PierMoonFlats.start()
	var mouth := PackedVector2Array()
	for point: Array in data.mouth:
		mouth.append(Vector2(point[0], point[1]))
	for row: int in count:
		for column: int in count:
			var at := Vector2(-reach + 2.0 * reach * column / (count - 1), -reach + 2.0 * reach * row / (count - 1)).limit_length(1.73)
			tool.set_uv(Vector2(uv[0] + uv[2] * (at.x / reach + 1.0) / 2.0, uv[1] + uv[3] * (1.0 - at.y / reach) / 2.0))
			tool.add_vertex(Vector3(at.x, at.y, heights[row][column]))
	for row: int in count - 1:
		for column: int in count - 1:
			var middle := Vector2(-reach + 2.0 * reach * (column + 0.5) / (count - 1), -reach + 2.0 * reach * (row + 0.5) / (count - 1))
			if middle.length() > 1.745 or Geometry2D.is_point_in_polygon(middle, mouth):
				continue
			var a := row * count + column
			for i: int in [a, a + count, a + 1, a + 1, a + count, a + count + 1]:
				tool.add_index(i)
	tool.generate_normals()
	tool.set_material(PierMoonFlats.lit("front", 0.07))
	part(tool.commit(), MOON)
	# A hoop hides the edge of the sheet, and a rope of red plaster is the lips.
	var hoop: Array[Vector3] = []
	for i: int in 73:
		var turn := deg_to_rad(-66.0 + 312.0 * i / 72.0)
		hoop.append(MOON + Vector3(cos(turn) * 1.735, sin(turn) * 1.735, 0.02))
	tube(hoop, 0.05, "pier_car_cream")
	var curve := Curve3D.new()
	for point: Vector2 in mouth:
		curve.add_point(MOON + Vector3(point.x, point.y, 0.0))
	for i: int in range(1, curve.point_count - 1):
		var along := (curve.get_point_position(i + 1) - curve.get_point_position(i - 1)) / 6.0
		curve.set_point_in(i, -along)
		curve.set_point_out(i, along)
	var lips: Array[Vector3] = []
	for i: int in 41:
		var at := curve.sample_baked(curve.get_baked_length() * i / 40.0)
		var out := Vector2(at.x - MOON.x, at.y - MOON.y)
		lips.append(Vector3(at.x, at.y, MOON.z + _height(heights, out, reach) - 0.05))
	tube(lips, 0.085, "#a03a30 r0.55")


static func _height(heights: Array, at: Vector2, reach: float) -> float:
	var last := heights.size() - 1
	return heights[clampi(roundi((at.y + reach) / (2.0 * reach) * last), 0, last)][clampi(roundi((at.x + reach) / (2.0 * reach) * last), 0, last)]


func _ring_bulbs() -> void:
	var rim := PackedVector3Array()
	for i: int in 48:
		var turn := deg_to_rad(-20.0 + 220.0 * i / 47.0)
		rim.append(MOON + Vector3(cos(turn) * 1.75, sin(turn) * 1.75, 0.075))
	PierBulbs.at(self, rim, Color("ffc56e"), 1.6, 0.026)
	var arch := PackedVector3Array()
	for i: int in 19:
		var turn := deg_to_rad(180.0 * i / 18.0)
		arch.append(SUN + Vector3(cos(turn) * 0.665, 1.09 + sin(turn) * 0.69, 0.03))
	PierBulbs.at(self, arch, Color("ffb050"), 0.0, 0.024)


func _make_wheel() -> void:
	const PADDLES := 12
	_wheel = pivot(WHEEL)
	var wood: Array[Array] = []
	var paint: Array[Array] = []
	for z: float in [-0.10, 0.10]:
		var ring := PackedVector3Array()
		for i: int in 37:
			ring.append(Vector3(cos(TAU * i / 36.0), sin(TAU * i / 36.0), 0) * (RADIUS - 0.14) + Vector3(0, 0, z))
		paint.append([Shapes.tube(ring, 0.03, null, 6), Transform3D.IDENTITY])
		for i: int in PADDLES / 2:
			paint.append([Blocks.box_mesh(Vector3(RADIUS * 1.84, 0.045, 0.025), "pier_car_coral"), Transform3D(Basis(Vector3.BACK, TAU * i / PADDLES), Vector3(0, 0, z))])
	for i: int in PADDLES:
		var turned := Basis(Vector3.BACK, TAU * i / PADDLES)
		wood.append([Blocks.box_mesh(Vector3(0.24, 0.024, 0.25), "pier_car_cream"), Transform3D(turned, turned * Vector3(RADIUS - 0.13, 0.03, 0))])
	wood.append([Blocks.cylinder_mesh(Vector3(0.2, 0.30, 0.2), "pier_car_cream"), Transform3D(Basis(Vector3.RIGHT, PI / 2.0))])
	part(PierMoonFlats.join(paint, Blocks.material("pier_car_coral")), Vector3.ZERO, _wheel)
	part(PierMoonFlats.join(wood, Blocks.material("pier_car_cream")), Vector3.ZERO, _wheel)
	var axle := cylinder(0.05, 0.2, WHEEL + Vector3(0, 0, 0.12), "pier_car_iron")
	axle.rotation.x = PI / 2.0
	rounded(Vector3(0.14, 1.0, 0.05), 0.01, WHEEL + Vector3(0, -0.52, 0.18), "pier_car_iron")
