class_name PierWheelBuild
## The shapes of the Skyline Wheel's moving parts: the wheel, its cars and their bars.
## The wheel turns about X. Cars hang from its rods, with the rod as their origin and riders facing +Z.

const CARS := 12
const RADIUS := 6.0
const RIM := 1.0 # Each rim's distance from the middle.
const FLOOR := -1.62 # A car's floor, below the rod.
const SEAT := FLOOR + 0.42
const BAR := Vector3(0.66, FLOOR + 0.74, -0.3) # Where the lap bar is hinged.
const TINT := "#ffffff r0.7" # Replaced by each car's own color, on boards
const CLOTH := "#fffffe r0.95" # and on canvas.

const TEAL := "pier_car_teal"
const CREAM := "pier_car_cream"
const CORAL := "pier_car_coral"
const IRON := "pier_car_iron"
const STEEL := "#4a4642 r0.7 m0.5"
const BRASS := "#a8874a r0.6 m0.55"
const WOOD := "#7d7264 r0.9"
const PRIMER := "#7d3b2a r0.95"


## Somewhere on the wheel, `turn` round from the bottom the way it goes.
static func at(x: float, radius: float, turn: float) -> Vector3:
	return Vector3(x, -radius * cos(turn), -radius * sin(turn))


static func wheel() -> ArrayMesh:
	var mold := PierWheelMold.new()
	for side: float in [-RIM, RIM]:
		_rim(mold, side)
	for i: int in CARS:
		var turn := TAU * i / CARS
		mold.rod(at(-1.12, RADIUS, turn), at(1.12, RADIUS, turn), 0.024, STEEL)
		mold.bar(at(-RIM, 3.6, turn), at(RIM, 3.6, turn), 0.05, 0.05, TEAL)
		# Rods that keep the two sides from leaning, only near the middle where no car comes.
		mold.rod(at(-RIM, 0.8, turn), at(RIM, 3.55, turn), 0.009, STEEL)
		mold.rod(at(RIM, 0.8, turn), at(-RIM, 3.55, turn), 0.009, STEEL)
	mold.rod(Vector3(-1.95, 0, 0), Vector3(1.95, 0, 0), 0.105, STEEL)
	mold.rod(Vector3(-0.98, 0, 0), Vector3(0.98, 0, 0), 0.24, TEAL)
	for x: float in [-0.5, 0.0, 0.5]:
		mold.rod(Vector3(x - 0.03, 0, 0), Vector3(x + 0.03, 0, 0), 0.29, CREAM)
	_star(mold)
	return mold.made()


static func _rim(mold: PierWheelMold, x: float) -> void:
	var out := signf(x)
	const STEPS := 48
	for i: int in STEPS:
		var a := TAU * i / STEPS
		var b := TAU * (i + 1) / STEPS
		var paint := TEAL
		if i in [17, 18, 19, 20] and out < 0.0: # A length replaced and never painted.
			paint = PRIMER
		elif i in [33, 34]:
			paint = IRON
		mold.bar(at(x, RADIUS, a), at(x, RADIUS, b), 0.07, 0.1, paint)
		mold.bar(at(x + out * 0.035, RADIUS + 0.045, a), at(x + out * 0.035, RADIUS + 0.045, b), 0.1, 0.014, CREAM)
		var inner := 5.5
		if i % 2 == 0:
			mold.bar(at(x, inner, a), at(x, inner, TAU * (i + 2) / STEPS), 0.05, 0.05, TEAL)
			mold.bar(at(x, 3.6, a), at(x, 3.6, TAU * (i + 2) / STEPS), 0.05, 0.06, TEAL)
		var up := i % 2 == 0
		mold.bar(at(x, inner if up else RADIUS, a), at(x, RADIUS if up else inner, b), 0.018, 0.03, CREAM if i != 9 else PRIMER)
	for i: int in CARS:
		var turn := TAU * i / CARS
		# Spokes are two angle irons back to back.
		for lean: float in [-0.035, 0.035]:
			var across := Vector3(0, sin(turn), -cos(turn)) * lean
			mold.bar(at(x, 0.4, turn) + across, at(x, RADIUS, turn) + across, 0.06, 0.018, CREAM if i % 3 == 0 else TEAL)
		mold.bar(at(x + out * 0.01, 0.4, turn), at(x + out * 0.01, RADIUS, turn), 0.012, 0.075, CREAM if i % 3 == 0 else TEAL)
		mold.box(Vector3(0.1, 0.2, 0.2), at(x, RADIUS, turn), CORAL, Basis(Vector3.RIGHT, turn))
		mold.rod(at(x + out * 0.05, RADIUS, turn), at(x + out * 0.13, RADIUS, turn), 0.05, BRASS)
		# Cables leave the hub sideways, as on a bicycle wheel, and each has a turnbuckle.
		for way: float in [-1.0, 1.0]:
			var from := at(x + out * 0.03, 0.55, turn + way * 1.35)
			var to := at(x, 5.5, turn + way * PI / CARS * 0.92)
			mold.rod(from, to, 0.0075, STEEL)
			mold.rod(from.lerp(to, 0.2), from.lerp(to, 0.245), 0.018, BRASS)
		mold.rod(at(x + out * 0.03, 0.48, turn + 0.26), at(x + out * 0.055, 0.48, turn + 0.26), 0.026, STEEL)
	mold.rod(Vector3(x - 0.028, 0, 0), Vector3(x + 0.028, 0, 0), 0.62, CORAL)
	mold.rod(Vector3(x, 0, 0), Vector3(x + out * 0.09, 0, 0), 0.32, CREAM)


## The painted star over the hub, on the side people see.
static func _star(mold: PierWheelMold) -> void:
	var face := Basis(Vector3.UP, -PI / 2.0)
	for ring: Array in [[1.32, 0.5, -1.06, CREAM], [1.02, 0.4, -1.085, CORAL], [0.5, 0.36, -1.11, BRASS]]:
		var outline := PackedVector2Array()
		for i: int in CARS * 2:
			var far := float(ring[0]) if i % 2 == 0 else float(ring[1])
			outline.append(Vector2(sin(TAU * i / CARS / 2.0), cos(TAU * i / CARS / 2.0)) * far)
		mold.add(Shapes.prism(outline, 0.02, null), Transform3D(face, Vector3(ring[2], 0, 0)), ring[3])


## One car. Surfaces named TINT and CLOTH take the car's color.
static func car() -> PierWheelMold:
	var mold := PierWheelMold.new()
	const HALF := 0.7
	# The shell, from the lip in front, under the feet and up behind the back. In z and y.
	var hull: Array[Vector2] = [Vector2(0.76, 0.72), Vector2(0.775, 0.56), Vector2(0.77, 0.4), Vector2(0.735, 0.26), Vector2(0.67, 0.14), Vector2(0.57, 0.05), Vector2(0.44, 0.0),
			Vector2(-0.44, 0.0), Vector2(-0.57, 0.05), Vector2(-0.67, 0.15), Vector2(-0.735, 0.3), Vector2(-0.77, 0.5), Vector2(-0.775, 0.75), Vector2(-0.74, 0.98), Vector2(-0.67, 1.08)]
	for i: int in hull.size() - 1:
		mold.bar(_on(hull[i], 0), _on(hull[i + 1], 0), HALF * 2.0, 0.026, TINT if i != 6 else IRON)
	for way: float in [-1.0, 1.0]:
		var side := hull.duplicate()
		if way < 0.0: # The way in is on the side toward the gate.
			side.append_array([Vector2(-0.5, 1.05), Vector2(-0.34, 0.92), Vector2(-0.2, 0.74), Vector2(-0.1, 0.5), Vector2(-0.05, 0.28), Vector2(0.02, 0.2), Vector2(0.4, 0.2), Vector2(0.47, 0.28), Vector2(0.52, 0.52), Vector2(0.6, 0.66)])
		else:
			side.append_array([Vector2(-0.5, 1.05), Vector2(-0.32, 0.92), Vector2(-0.12, 0.76), Vector2(0.12, 0.67), Vector2(0.4, 0.65), Vector2(0.6, 0.68)])
		var outline := PackedVector2Array()
		var edge: Array[Vector3] = []
		for point: Vector2 in side:
			outline.append(Vector2(-point.x, point.y + FLOOR))
		for i: int in range(hull.size() - 1, side.size() + 1):
			edge.append(_on(side[i % side.size()], way * HALF))
		mold.add(Shapes.prism(outline, 0.026, null), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(way * HALF, 0, 0)), TINT)
		mold.add(Shapes.tube(PackedVector3Array(edge), 0.017, null, 6), Transform3D.IDENTITY, CREAM)
		# Bands of trim along the outside.
		for i: int in range(4, 11):
			mold.bar(_on(hull[i] * Vector2(0.97, 1) + Vector2(0, 0.045), way * (HALF + 0.017)), _on(hull[i + 1] * Vector2(0.97, 1) + Vector2(0, 0.045), way * (HALF + 0.017)), 0.012, 0.05, CREAM)
		# Hangers, to a sleeve that turns on the rod.
		mold.rod(Vector3(way * 0.74, 0, 0), Vector3(way * 0.88, 0, 0), 0.052, IRON)
		for z: float in [-0.52, 0.52]:
			mold.bar(Vector3(way * 0.8, 0, 0), Vector3(way * 0.735, FLOOR + (0.62 if z > 0.0 else 0.94), z), 0.014, 0.045, IRON)
			mold.rod(Vector3(way * 0.71, FLOOR + (0.62 if z > 0.0 else 0.94), z), Vector3(way * 0.755, FLOOR + (0.62 if z > 0.0 else 0.94), z), 0.022, STEEL)
		mold.bar(Vector3(way * 0.8, 0.0, 0), Vector3(way * 0.8, 0.2, 0), 0.02, 0.05, IRON)
		mold.rod(Vector3(way * BAR.x + way * 0.015, BAR.y, BAR.z), Vector3(way * 0.73, BAR.y, BAR.z), 0.032, BRASS)
	mold.add(Shapes.tube(PackedVector3Array([_on(hull[0], -HALF), _on(hull[0], HALF)]), 0.02, null, 6), Transform3D.IDENTITY, CREAM)
	mold.add(Shapes.tube(PackedVector3Array([_on(hull[-1], -HALF), _on(hull[-1], HALF)]), 0.02, null, 6), Transform3D.IDENTITY, CREAM)
	_bench(mold, WOOD)
	for i: int in 4: # Floor slats, and the plate for a number.
		mold.box(Vector3(1.3, 0.014, 0.1), Vector3(0, FLOOR + 0.022, -0.02 + i * 0.13), WOOD)
	mold.rod(Vector3(-0.712, FLOOR + 0.4, -0.38), Vector3(-0.72, FLOOR + 0.4, -0.38), 0.13, CREAM)
	_canopy(mold, 0.88, 0.94, CLOTH, "#b9ac90 r0.95", 12)
	return mold


## Car 4, which somebody made at home out of plywood, a kitchen bench and a garden umbrella.
static func homemade() -> PierWheelMold:
	var mold := PierWheelMold.new()
	const PLY := "#a08457 r0.9"
	mold.box(Vector3(1.4, 0.03, 1.36), Vector3(0, FLOOR, 0), PLY)
	mold.box(Vector3(1.4, 0.66, 0.02), Vector3(0, FLOOR + 0.33, 0.68), PLY)
	mold.box(Vector3(1.4, 1.04, 0.02), Vector3(0, FLOOR + 0.52, -0.68), PLY)
	mold.box(Vector3(0.02, 0.66, 1.36), Vector3(0.7, FLOOR + 0.33, 0), PLY)
	mold.box(Vector3(0.02, 0.8, 0.6), Vector3(-0.7, FLOOR + 0.4, -0.38), PLY)
	mold.box(Vector3(0.02, 0.62, 0.2), Vector3(-0.7, FLOOR + 0.31, 0.58), PLY)
	mold.box(Vector3(1.0, 0.2, 0.012), Vector3(0.05, FLOOR + 0.42, 0.696), "#7a8c82 r0.9") # A patch from something else.
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.65, 0.65]:
			mold.box(Vector3(0.05, 0.7 if z > 0.0 else 1.08, 0.05), Vector3(x, FLOOR + (0.35 if z > 0.0 else 0.54), z), WOOD)
		mold.box(Vector3(0.05, 0.05, 1.3 if x > 0.0 else 0.6), Vector3(x, FLOOR + 0.68, 0.0 if x > 0.0 else -0.38), WOOD)
		var way := signf(x)
		mold.rod(Vector3(way * 0.74, 0, 0), Vector3(way * 0.88, 0, 0), 0.052, IRON)
		for z: float in [-0.52, 0.52]:
			mold.bar(Vector3(way * 0.8, 0, 0), Vector3(way * 0.735, FLOOR + 0.6, z), 0.014, 0.045, STEEL)
		mold.bar(Vector3(way * 0.8, 0.0, 0), Vector3(way * 0.8, 0.2, 0), 0.02, 0.05, WOOD)
		mold.rod(Vector3(way * BAR.x + way * 0.015, BAR.y, BAR.z), Vector3(way * 0.73, BAR.y, BAR.z), 0.032, STEEL)
	_bench(mold, "#8a4e3c r0.9")
	_canopy(mold, 0.88, 0.94, "#33435c r0.95", "#b9b2a0 r0.95", 8)
	mold.rod(Vector3(0, 0.44, 0), Vector3(0, 0.62, 0), 0.018, WOOD)
	return mold


## The bar over the lap, hinged at BAR. Its cross piece is padded where hands go.
static func lap_bar() -> ArrayMesh:
	var mold := PierWheelMold.new()
	for x: float in [-BAR.x, BAR.x]:
		mold.add(Shapes.tube(PackedVector3Array([Vector3(x, 0, 0), Vector3(x, 0.03, 0.2), Vector3(x * 0.98, 0.02, 0.42), Vector3(x * 0.88, 0.0, 0.47)]), 0.017, null, 8), Transform3D.IDENTITY, STEEL)
	mold.rod(Vector3(-BAR.x * 0.88, 0, 0.47), Vector3(BAR.x * 0.88, 0, 0.47), 0.017, STEEL)
	mold.rod(Vector3(-0.38, 0, 0.47), Vector3(0.4, 0, 0.47), 0.028, "#5d2f28 r0.8")
	mold.rod(Vector3(-0.09, 0, 0.47), Vector3(0.02, 0, 0.47), 0.03, "#4b4a45 r0.6") # Tape.
	return mold.made()


static func tire() -> ArrayMesh:
	var mold := PierWheelMold.new()
	const RUBBER := "#1c1b1a r0.85"
	mold.add(Shapes.lathe(PackedVector2Array([Vector2(0.2, -0.07), Vector2(0.3, -0.075), Vector2(0.34, -0.05), Vector2(0.345, 0.0), Vector2(0.34, 0.05), Vector2(0.3, 0.075), Vector2(0.2, 0.07)]), null, 20), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), RUBBER)
	mold.rod(Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), 0.21, CREAM)
	for i: int in 5:
		var way := Vector3(0, cos(TAU * i / 5.0), sin(TAU * i / 5.0))
		mold.rod(way * 0.11 - Vector3(0.05, 0, 0), way * 0.11 + Vector3(0.05, 0, 0), 0.018, STEEL)
	for i: int in 24: # Tread.
		var turn := Basis(Vector3.RIGHT, TAU * i / 24.0)
		mold.box(Vector3(0.1, 0.012, 0.035), turn * Vector3(0, 0.343, 0), RUBBER, turn)
	return mold.made()


static func gate() -> ArrayMesh:
	var mold := PierWheelMold.new()
	for y: float in [0.16, 0.94]:
		mold.box(Vector3(0.05, 0.05, 1.1), Vector3(0, y, 0.6), TEAL)
	for i: int in 7:
		mold.box(Vector3(0.025, 0.78, 0.025), Vector3(0, 0.55, 0.12 + i * 0.16), TEAL)
	mold.bar(Vector3(0, 0.2, 0.08), Vector3(0, 0.92, 1.12), 0.02, 0.04, CORAL)
	mold.box(Vector3(0.04, 0.07, 0.12), Vector3(-0.03, 0.94, 1.08), BRASS)
	return mold.made()


static func _on(point: Vector2, x: float) -> Vector3:
	return Vector3(x, point.y + FLOOR, point.x)


static func _bench(mold: PierWheelMold, paint: String) -> void:
	for i: int in 4:
		mold.box(Vector3(1.34, 0.022, 0.1), Vector3(0, SEAT - 0.004 * i, -0.13 - i * 0.115), paint)
	for i: int in 3:
		mold.box(Vector3(1.34, 0.11, 0.02), Vector3(0, SEAT + 0.16 + i * 0.14, -0.59 - i * 0.025), paint, Basis(Vector3.RIGHT, -0.17))
	mold.box(Vector3(1.34, 0.34, 0.02), Vector3(0, SEAT - 0.19, -0.1), IRON)


## Canvas over an iron hoop, with a flap hanging from each piece.
static func _canopy(mold: PierWheelMold, wide: float, long: float, paint: String, other: String, pieces: int) -> void:
	const LOW := 0.2
	const HIGH := 0.5
	var hoop := PackedVector3Array()
	for i: int in pieces + 1:
		hoop.append(Vector3(sin(TAU * i / pieces) * wide, LOW, cos(TAU * i / pieces) * long))
	for i: int in pieces:
		var a := hoop[i]
		var b := hoop[i + 1]
		var cloth := paint if i % 2 == 0 else other
		# Each piece sags between its ribs.
		var middle := (a + b) * 0.25 + Vector3.UP * (HIGH - LOW * 1.0) * 0.42 + Vector3.UP * LOW * 0.5
		mold.sheet(PackedVector3Array([Vector3(0, HIGH, 0), a * Vector3(0.5, 0, 0.5) + Vector3.UP * (HIGH + LOW) * 0.5, middle, b * Vector3(0.5, 0, 0.5) + Vector3.UP * (HIGH + LOW) * 0.5]), cloth)
		mold.sheet(PackedVector3Array([middle, a * Vector3(0.5, 0, 0.5) + Vector3.UP * (HIGH + LOW) * 0.5, a, b, b * Vector3(0.5, 0, 0.5) + Vector3.UP * (HIGH + LOW) * 0.5]), cloth)
		var flap := PackedVector3Array()
		for j: int in 7:
			var t := j / 6.0
			flap.append(a.lerp(b, t) + Vector3.DOWN * 0.15 * sin(PI * t) ** 0.6)
		mold.sheet(flap, cloth)
		mold.rod(a, b, 0.011, IRON)
		if i % 2 == 0:
			mold.rod(a, Vector3(0, HIGH, 0), 0.007, IRON)
	mold.add(Shapes.sphere(Vector3.ONE * 0.09, null, 10), Transform3D(Basis.IDENTITY, Vector3(0, HIGH + 0.02, 0)), BRASS)
	mold.rod(Vector3(-0.8, LOW, 0), Vector3(0.8, LOW, 0), 0.014, IRON)
