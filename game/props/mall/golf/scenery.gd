extends RefCounted
## Everything on the moon golf course that stands still, painted into one mesh.
## The solid parts are the prop kind mall_golf_solids.

const Painter := preload("res://game/props/mall/golf/painter.gd")
const DARK := "#1a1436"
const STEEL := "#565a86"
const ROCK := "#5a4a86"


## In parts, as it takes a third of a second.
static func paint(p: Painter, lanes: Array, course: Node) -> void:
	_tees(p, lanes)
	await FloorManager.breathe(course)
	_dipper(p, lanes[1].data)
	await FloorManager.breathe(course)
	_mill(p)
	await FloorManager.breathe(course)
	_lander(p, Vector3(-18.95, 0, 7.45))
	await FloorManager.breathe(course)
	_slingshot(p)
	await FloorManager.breathe(course)
	_gantry(p)
	await FloorManager.breathe(course)
	_splashdown(p)
	await FloorManager.breathe(course)
	_pad(p)
	await FloorManager.breathe(course)
	_funnel(p)
	await FloorManager.breathe(course)
	_rainbow(p)
	await FloorManager.breathe(course)
	_rocks(p)
	await FloorManager.breathe(course)
	_hanging(p)
	await FloorManager.breathe(course)
	astronaut(p, Vector3(-18.75, 0, -13.3), 2.35)
	await FloorManager.breathe(course)
	_porthole(p)
	await FloorManager.breathe(course)


static func _tees(p: Painter, lanes: Array) -> void:
	for lane: RefCounted in lanes:
		var hole: Dictionary = lane.data
		var aim := Vector2(hole.aim[0], hole.aim[1])
		var side := sign_spot(lane)
		var tee: Vector2 = lane.tee
		p.box(Vector3(0.34, 0.006, 0.34), Vector3(tee.x, 0.084, tee.y), DARK)
		p.hoop(0.05, 0.062, Vector3(tee.x, 0.088, tee.y), hole.color)
		for i: int in 3: # Which way to go.
			var at := tee + aim * (0.26 + i * 0.11)
			p.prism(PackedVector2Array([Vector2(-0.045, -0.02), Vector2(0, 0.03), Vector2(0.045, -0.02), Vector2(0.045, 0), Vector2(0, 0.05), Vector2(-0.045, 0)]), 0.004,
					Vector3(at.x, 0.086, at.y), hole.color, 0.9 - i * 0.25, Vector3(-90, -rad_to_deg(aim.angle()) - 90, 0))
		p.rod(0.018, 1.12, Vector3(side.x, 0.56, side.y), STEEL, 0.7, Vector3.ZERO, 8)
		p.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.12, 0.025), Vector2(0.03, 0.04), Vector2(0.0, 0.04)], Vector3(side.x, 0, side.y), hole.color, 0.5)
		var yaw := rad_to_deg(atan2(-aim.x, -aim.y))
		p.rounded(Vector3(0.5, 0.36, 0.03), 0.014, Vector3(side.x, 1.28, side.y), hole.color, 0.9, Vector3(0, yaw, 0))
		var face := Vector3(-aim.x, 0, -aim.y) * 0.009
		p.rounded(Vector3(0.47, 0.33, 0.025), 0.01, Vector3(side.x, 1.28, side.y) + face, "#0e0a22", 1.0, Vector3(0, yaw, 0))
		if not hole.has("cup_radius"):
			var cup: Vector2 = lane.cup
			var ground: float = lane.ground(cup)
			p.rod(0.007, 0.75, Vector3(cup.x, ground + 0.375, cup.y), "#dfe4ff", 0.6, Vector3.ZERO, 6)
			p.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0.075), Vector2(0, 0.15)]), 0.006, Vector3(cup.x, ground + 0.59, cup.y), hole.color, 1.0, Vector3(0, yaw, 0))


## Where a hole's sign stands: beside the tee, on its right.
static func sign_spot(lane: RefCounted) -> Vector2:
	var aim := Vector2(lane.data.aim[0], lane.data.aim[1])
	var tee: Vector2 = lane.tee
	var side := aim.orthogonal() * float(lane.data.get("sign", -1))
	var wide := 0.2
	while Geometry2D.is_point_in_polygon(tee + side * wide, lane.outline):
		wide += 0.05
	return tee + side * (wide + 0.24) + aim * 0.12


static func _dipper(p: Painter, hole: Dictionary) -> void:
	var tops: Array[Vector3] = []
	for post: Array in hole.posts:
		var at := Vector3(post[0], 0.08, post[1])
		p.rod(0.05, 0.1, at + Vector3.UP * 0.05, "#ff4fa8", 0.8, Vector3.ZERO, 12)
		p.rod(0.052, 0.012, at + Vector3.UP * 0.075, "#ffffff", 1.0, Vector3.ZERO, 12)
		p.rod(0.01, 0.34, at + Vector3.UP * 0.2, STEEL, 0.8, Vector3.ZERO, 6)
		p.prism(Painter.star(0.1), 0.035, at + Vector3.UP * 0.44, "#ffe45e", 1.1, Vector3(0, 90, 0))
		tops.append(at + Vector3.UP * 0.44)
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 3)]:
		p.tube([tops[pair.x], tops[pair.y]], 0.004, "#8fd8ff", 0.7, 5)


static func _mill(p: Painter) -> void:
	var at := Vector3(-15.25, 0.2, 11.5)
	# A tower on two legs, with the tunnel between them.
	for side: float in [-1.0, 1.0]:
		p.box(Vector3(0.7, 0.24, 0.43), Vector3(-15.25, 0.2, 11.5 + side * 0.385), "#2c1c58")
	p.lathe([Vector2(0.0, 0.1), Vector2(0.44, 0.1), Vector2(0.27, 1.5), Vector2(0.0, 1.5)], at, "#2c1c58", 1.0, 8, Vector3(0, 22.5, 0))
	for ring: Vector2 in [Vector2(0.12, 0.445), Vector2(0.6, 0.387), Vector2(1.06, 0.33), Vector2(1.48, 0.285)]:
		p.lathe([Vector2(ring.y - 0.01, ring.x), Vector2(ring.y + 0.012, ring.x), Vector2(ring.y + 0.008, ring.x + 0.035), Vector2(ring.y - 0.014, ring.x + 0.035)], at, "#ffb52e", 1.0, 8, Vector3(0, 22.5, 0))
	p.lathe([Vector2(0.33, 1.5), Vector2(0.3, 1.62), Vector2(0.2, 1.78), Vector2(0.0, 1.88)], at, "#ff4fa8", 0.9, 16)
	p.ball(Vector3.ONE * 0.09, at + Vector3(0, 1.92, 0), "#ffffff")
	p.rod(0.045, 0.42, Vector3(-15.55, 1.45, 11.5), STEEL, 0.8, Vector3(0, 0, 90), 10)
	for spot: Vector3 in [Vector3(-14.9, 0.95, 11.5), Vector3(-15.25, 0.75, 11.89), Vector3(-15.25, 0.75, 11.11)]:
		p.ball(Vector3.ONE * 0.13, spot, "#ffe89a", 1.1, 12)
	# The mouth of the tunnel, both ends.
	for x: float in [-15.61, -14.89]:
		p.tube([Vector3(x, 0.08, 11.33), Vector3(x, 0.24, 11.33), Vector3(x, 0.32, 11.4), Vector3(x, 0.35, 11.5), Vector3(x, 0.32, 11.6), Vector3(x, 0.24, 11.67), Vector3(x, 0.08, 11.67)], 0.015, "#ffe45e", 1.1)


static func _lander(p: Painter, at: Vector3) -> void:
	p.lathe([Vector2(0.0, 0.5), Vector2(0.46, 0.5), Vector2(0.56, 0.62), Vector2(0.56, 0.86), Vector2(0.46, 0.96), Vector2(0.0, 0.96)], at, "#c8862a", 0.75, 8)
	p.lathe([Vector2(0.0, 0.96), Vector2(0.34, 0.96), Vector2(0.42, 1.14), Vector2(0.38, 1.44), Vector2(0.2, 1.6), Vector2(0.0, 1.6)], at, "#8a90c8", 0.6, 8)
	p.lathe([Vector2(0.08, 0.5), Vector2(0.2, 0.26), Vector2(0.18, 0.26), Vector2(0.06, 0.5)], at, "#ff7a50", 0.8, 12)
	p.rounded(Vector3(0.24, 0.26, 0.05), 0.02, at + Vector3(0.39, 1.24, 0), "#35f0e4", 0.9, Vector3(0, 90, 0))
	p.hoop(0.1, 0.13, at + Vector3(0, 1.68, 0), "#ffffff", 0.8, Vector3(90, 0, 40))
	for i: int in 4:
		var way := Vector3(cos(TAU * i / 4.0 + PI / 4.0), 0, sin(TAU * i / 4.0 + PI / 4.0))
		var foot := at + way * 0.86
		p.tube([at + way * 0.5 + Vector3.UP * 0.8, foot + Vector3.UP * 0.04], 0.022, "#dfe4ff", 0.7, 6)
		p.tube([at + way * 0.44 + Vector3.UP * 0.55, foot + Vector3.UP * 0.18], 0.014, "#dfe4ff", 0.5, 6)
		p.lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.11, 0.03), Vector2(0.0, 0.045)], foot, "#c8862a", 0.9, 12)
	for i: int in 5: # The ladder.
		p.tube([at + Vector3(0.58 + i * 0.03, 0.76 - i * 0.13, -0.1), at + Vector3(0.58 + i * 0.03, 0.76 - i * 0.13, 0.1)], 0.009, "#ffffff", 0.7, 5)


static func _slingshot(p: Painter) -> void:
	var at := Vector3(-16.1, 1.12, 4.2)
	p.globe(0.72, at, ["#5a1a6a", "#c0305a", "#ff7a50", "#ffb52e", "#ff7a50", "#ffd890", "#ff5a4a", "#c0305a", "#5a1a6a"], Vector3(18, 0, 14), 28)
	for hoop: Vector3 in [Vector3(0.93, 0.98, 0.7), Vector3(1.0, 1.12, 1.0), Vector3(1.15, 1.2, 0.6)]:
		p.lathe([Vector2(hoop.x, -0.004), Vector2(hoop.y, -0.004), Vector2(hoop.y, 0.004), Vector2(hoop.x, 0.004), Vector2(hoop.x, -0.004)], at, "#ffd8b0", hoop.z, 48, Vector3(18, 0, 14))
	p.lathe([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.5, 0.1), Vector2(0.14, 0.2), Vector2(0.1, 0.5), Vector2(0.0, 0.5)], Vector3(-16.1, 0, 4.2), DARK, 1.0, 20)
	p.hoop(0.6, 0.64, Vector3(-16.1, 0.02, 4.2), "#ff7a50")


static func _gantry(p: Painter) -> void:
	for x: float in [-19.52, -18.02]:
		p.rounded(Vector3(0.1, 2.62, 0.1), 0.03, Vector3(x, 1.31, -1.9), "#3a3478")
		for i: int in 6:
			p.box(Vector3(0.108, 0.05, 0.108), Vector3(x, 0.35 + i * 0.4, -1.9), "#e8ecff", 0.9)
	p.rounded(Vector3(1.6, 0.1, 0.12), 0.03, Vector3(-18.77, 2.62, -1.9), "#3a3478")
	p.prism(Painter.star(0.16), 0.04, Vector3(-18.77, 2.8, -1.9), "#ffe45e", 1.0, Vector3.ZERO)


static func _splashdown(p: Painter) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(-16.45 + side * 0.82, 0, -2.95)
		p.rounded(Vector3(0.18, 1.0, 0.18), 0.03, at + Vector3.UP * 0.5, "#24306e")
		p.lathe([Vector2(0.15, 1.0), Vector2(0.0, 1.32)], at, "#35f0e4", 0.9, 4, Vector3(0, 45, 0))
		p.box(Vector3(0.07, 0.2, 0.19), at + Vector3.UP * 0.72, "#ffe89a", 1.0)
	# The capsule that came down here, and what brought it.
	var water := Vector3(-16.0, 0.02, -2.2)
	p.lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.02), Vector2(0.15, 0.06), Vector2(0.06, 0.24), Vector2(0.0, 0.25)], water, "#dfe4ff", 0.8, 16, Vector3(8, 0, 12))
	p.hoop(0.13, 0.19, water + Vector3.UP * 0.05, "#ff7a50", 1.0)
	var top := Vector3(-16.45, 2.75, -2.3)
	for i: int in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var tint: String = ["#ff5a4a", "#f0f2ff"][i % 2]
		for ring: int in 4:
			var r0 := cos(PI / 2.0 * ring / 4.0) * 1.0
			var r1 := cos(PI / 2.0 * (ring + 1) / 4.0) * 1.0
			var h0 := sin(PI / 2.0 * ring / 4.0) * 0.5
			var h1 := sin(PI / 2.0 * (ring + 1) / 4.0) * 0.5
			var color := Color(tint).srgb_to_linear()
			color.a = 0.8
			var colors: Array[Color] = [color, color, color, color]
			var corners: Array[Vector3] = [top + Vector3(cos(a) * r0, h0, sin(a) * r0), top + Vector3(cos(b) * r0, h0, sin(b) * r0), top + Vector3(cos(b) * r1, h1, sin(b) * r1), top + Vector3(cos(a) * r1, h1, sin(a) * r1)]
			var out := Vector3(cos((a + b) / 2), 0.5, sin((a + b) / 2)).normalized()
			p.quad(corners, out, colors)
			p.quad(corners, -out, colors)
		p.tube([top + Vector3(cos(a), 0, sin(a)), top + Vector3(0.0, -0.75, 0.0)], 0.004, "#ffffff", 0.5, 4)
	p.tube([top + Vector3(0, -0.75, 0), top + Vector3(0, -0.95, 0)], 0.006, "#ffffff", 0.5, 4)
	p.lathe([Vector2(0.0, 0.0), Vector2(0.2, 0.03), Vector2(0.24, 0.09), Vector2(0.09, 0.36), Vector2(0.0, 0.38)], top + Vector3(0, -1.33, 0), "#c8862a", 0.8, 16)


static func _pad(p: Painter) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(-14.3 + side * 0.495, 0, -2.8)
		p.rounded(Vector3(0.2, 2.3, 0.18), 0.02, at + Vector3.UP * 1.2, "#3a2468")
		for i: int in 8:
			p.box(Vector3(0.206, 0.03, 0.186), at + Vector3.UP * (0.4 + i * 0.26), "#ff4fa8", 0.9)
		p.box(Vector3(0.12, 0.03, 0.05), at + Vector3(-side * 0.12, 1.9, 0), "#ffb52e")
		p.ball(Vector3.ONE * 0.09, at + Vector3.UP * 2.4, "#ff5a4a", 1.2, 10)
	p.rod(0.24, 0.006, Vector3(-14.3, 0.083, -2.8), DARK, 1.0, Vector3.ZERO, 24)
	p.hoop(0.225, 0.245, Vector3(-14.3, 0.085, -2.8), "#ffb52e")
	for i: int in 6: # Painted arrows for the long way round.
		var a := -PI / 2.0 + (i - 2.5) * 0.36
		for side: float in [-1.0, 1.0]:
			p.rod(0.015, 0.004, Vector3(-14.3 + side * cos(a) * 0.88, 0.083, -2.8 + sin(a) * 1.0 + 0.95), "#ffffff", 0.7, Vector3.ZERO, 8)


static func _funnel(p: Painter) -> void:
	var at := Vector3(-15.9, 0, -11.9)
	p.lathe([Vector2(1.72, 0.0), Vector2(2.0, 0.6)], at, "#180c36", 1.0, 40)
	for i: int in 3:
		p.lathe([Vector2(1.785 + i * 0.07, 0.12 + i * 0.15), Vector2(1.8 + i * 0.07, 0.155 + i * 0.15)], at, ["#5a20c0", "#c0309a", "#ff7a50"][i], 1.0, 40)


static func _rainbow(p: Painter) -> void:
	# An arch over the first hump.
	var colors: Array[String] = ["#ff4fa8", "#ff7a50", "#ffb52e", "#8dff4a", "#35f0e4", "#a06bff"]
	for i: int in colors.size():
		var path: Array[Vector3] = []
		for j: int in 15:
			var a := PI * j / 14.0
			var r := 1.03 - i * 0.055
			path.append(Vector3(-11.75 + cos(a) * r * 0.86, 0.02 + sin(a) * r * 1.75, 10.7))
		p.tube(path, 0.026, colors[i], 0.95, 8)
	for side: float in [-1.0, 1.0]:
		p.rounded(Vector3(0.36, 0.1, 0.24), 0.03, Vector3(-11.75 + side * 0.77, 0.05, 10.7), DARK)


static func _rocks(p: Painter) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for spot: Vector3 in [Vector3(-19.3, 0.5, 2.0), Vector3(-19.1, 0.4, 8.7), Vector3(-12.6, 0.3, 14.5), Vector3(-17.7, 0.32, 12.75), Vector3(-17.75, 0.22, 10.55), Vector3(-19.35, 0.42, -6.0), Vector3(-19.3, 0.5, -10.2),
			Vector3(-18.2, 0.35, -14.2), Vector3(-17.7, 0.3, -9.7), Vector3(-13.5, 0.4, -14.3), Vector3(-12.6, 0.26, -14.5), Vector3(-11.2, 0.36, 0.2), Vector3(-13.35, 0.2, 7.0), Vector3(-15.6, 0.2, -6.5), Vector3(-14.9, 0.22, 3.55), Vector3(-15.05, 0.3, 4.75)]:
		var ground := Vector3(spot.x, 0, spot.z)
		for i: int in 3:
			var size := spot.y * random.randf_range(0.5, 1.0) * (1.0 if i == 0 else 0.6)
			var off := Vector3(random.randf_range(-1, 1), 0, random.randf_range(-1, 1)) * spot.y * 0.6 * minf(i, 1)
			var mesh := Shapes.sphere(Vector3(size * 1.3, size, size * 1.1), null, 7)
			p.add(mesh, Transform3D(Basis(Vector3(random.randf(), 1, random.randf()).normalized(), random.randf() * TAU), ground + off + Vector3.UP * size * 0.32), ROCK, 0.35 + random.randf() * 0.25)
		if random.randf() < 0.75: # Crystals.
			var tint: String = ["#35f0e4", "#ff4fa8", "#a06bff", "#8dff4a"][random.randi() % 4]
			for i: int in 4:
				var high := spot.y * random.randf_range(0.5, 1.25)
				p.lathe([Vector2(0.0, 0.0), Vector2(high * 0.13, 0.03), Vector2(high * 0.15, high * 0.72), Vector2(0.0, high)], ground + Vector3(random.randf_range(-1, 1), 0, random.randf_range(-1, 1)) * spot.y * 0.45,
						tint, random.randf_range(0.6, 1.05), 5, Vector3(random.randf_range(-24, 24), random.randf() * 360, random.randf_range(-24, 24)))


static func _hanging(p: Painter) -> void:
	for planet: Array in [
			[Vector3(-13.6, 2.95, 12.9), 0.34, ["#1a5a9a", "#35f0e4", "#e8ffff", "#35f0e4", "#1a5a9a"], true], [Vector3(-18.4, 3.0, 11.9), 0.24, ["#8a2020", "#ff5a4a", "#ff9a6a", "#c03a30"], false],
			[Vector3(-14.4, 3.05, 6.7), 0.2, ["#e8e0a0", "#ffe45e", "#c8a030"], false], [Vector3(-12.1, 2.9, -8.6), 0.42, ["#401a8a", "#a06bff", "#ff8fc0", "#ffd0e8", "#a06bff", "#401a8a"], true],
			[Vector3(-18.4, 3.0, -7.2), 0.3, ["#1a6a3a", "#8dff4a", "#e0ff9a", "#3aa05a"], false], [Vector3(-12.3, 3.05, -12.9), 0.26, ["#1a3a9a", "#4f9bff", "#bfe0ff", "#4f9bff"], true]]:
		var at: Vector3 = planet[0]
		var size: float = planet[1]
		p.globe(size, at, planet[2], Vector3(12, 0, 20), 20)
		p.tube([at + Vector3.UP * size, Vector3(at.x, 3.74, at.z)], 0.004, "#8a8fc0", 0.4, 4)
		if planet[3]:
			p.lathe([Vector2(size * 1.35, -0.004), Vector2(size * 1.9, -0.004), Vector2(size * 1.9, 0.004), Vector2(size * 1.35, 0.004)], at, planet[2][2], 0.75, 36, Vector3(12, 0, 20))


## Somebody in a suit, about to putt. `size` is how tall they are, and
## `squash` flattens them to fit a shop window.
static func astronaut(p: Painter, at: Vector3, size: float, yaw := 135.0, squash := 1.0) -> void:
	var suit := Painter.new()
	var white := "#cdd4ff"
	var shade := "#7f86c8"
	for side: float in [-1.0, 1.0]:
		suit.rounded(Vector3(0.15, 0.09, 0.27), 0.04, Vector3(side * 0.12, 0.045, 0.04), shade, 0.7)
		suit.tube([Vector3(side * 0.12, 0.08, 0), Vector3(side * 0.13, 0.28, 0.02), Vector3(side * 0.09, 0.5, 0)], 0.082, white, 0.75, 12)
		suit.hoop(0.075, 0.1, Vector3(side * 0.13, 0.27, 0.02), shade, 0.8)
		suit.tube([Vector3(side * 0.2, 0.86, 0), Vector3(side * 0.27, 0.72, 0.09), Vector3(side * 0.16, 0.6, 0.23), Vector3(side * 0.03, 0.55, 0.3)], 0.058, white, 0.75, 10)
		suit.ball(Vector3.ONE * 0.12, Vector3(side * 0.03, 0.54, 0.31), "#ff7a50", 0.9, 12)
	suit.lathe([Vector2(0.0, 0.44), Vector2(0.17, 0.46), Vector2(0.21, 0.6), Vector2(0.22, 0.8), Vector2(0.16, 0.92), Vector2(0.0, 0.94)], Vector3.ZERO, white, 0.75, 20)
	suit.rounded(Vector3(0.34, 0.44, 0.16), 0.05, Vector3(0, 0.72, -0.22), shade, 0.7)
	suit.rounded(Vector3(0.17, 0.11, 0.05), 0.015, Vector3(0, 0.72, 0.205), "#35f0e4", 0.8)
	suit.ball(Vector3(0.36, 0.36, 0.36), Vector3(0, 1.08, 0), white, 0.8, 24)
	suit.ball(Vector3(0.3, 0.24, 0.2), Vector3(0, 1.08, 0.1), "#ffb52e", 0.55, 24)
	suit.tube([Vector3(0, 0.66, 0.24), Vector3(0.02, 0.05, 0.46)], 0.012, "#ffffff", 0.9, 8)
	suit.rounded(Vector3(0.15, 0.035, 0.05), 0.012, Vector3(0.06, 0.03, 0.47), "#ff4fa8", 1.0)
	suit.ball(Vector3.ONE * 0.05, Vector3(0.0, 0.026, 0.52), "#8dff4a", 1.2, 12)
	var mesh := suit.commit(null)
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3(squash, 1, 1) * size / 1.26), at)
	var arrays := mesh.surface_get_arrays(0)
	p._points.append_array(turn * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	p._normals.append_array(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	p._colors.append_array(arrays[Mesh.ARRAY_COLOR])


## A round window on the city, made from a square one.
static func _porthole(p: Painter) -> void:
	var x := -19.66
	var middle := Vector3(x, 1.7, -8.2)
	var steps := 40
	var plate := Color("#1a1436").srgb_to_linear()
	var plates: Array[Color] = [plate, plate, plate, plate]
	for i: int in steps:
		var corners: Array[Vector3] = []
		for spot: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var a: float = TAU * spot.x / steps
			var way := Vector2(cos(a), sin(a))
			var r := 0.98 if spot.y < 0.5 else 1.58
			corners.append(middle + Vector3(0, way.y * r, way.x * r))
		p.quad(corners, Vector3.RIGHT, plates)
		if i % 4 == 0:
			var a := TAU * (i + 0.5) / steps
			p.ball(Vector3.ONE * 0.05, middle + Vector3(0.05, sin(a) * 1.36, cos(a) * 1.36), "#8a90c8", 0.9, 8)
	p.hoop(0.95, 1.03, middle + Vector3(0.02, 0, 0), "#35f0e4", 1.0, Vector3(0, 0, 90))
	p.hoop(1.54, 1.6, middle + Vector3(0.02, 0, 0), "#a06bff", 0.9, Vector3(0, 0, 90))
