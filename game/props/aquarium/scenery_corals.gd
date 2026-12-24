class_name Corals
## Corals, weeds and shells, added to Clay. Only the sculptor uses these: the
## game loads what it made. `up` is the way the thing grows.


static func stand(at: Vector3, up: Vector3, turn: float) -> Transform3D:
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up.normalized(), side.cross(up).normalized())
	return Transform3D(basis * Basis(Vector3.UP, turn), at)


static func spread(random: RandomNumberGenerator, much: float) -> Vector3:
	return Vector3(random.randf_range(-much, much), random.randf_range(-much, much), random.randf_range(-much, much))


## Staghorn: branches that fork, with pale growing tips.
static func branching(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color, levels := 3) -> void:
	var tip := color.lerp(Color(1.0, 0.97, 0.85), 0.65)
	clay.pen(color, 0.7, Clay.POLYPS, 7.0)
	for i: int in 3 + random.randi() % 2:
		var way := (up + spread(random, 0.75)).normalized()
		_fork(clay, random, at - up * size * 0.05, way, up, size * 0.42, size * 0.062, levels, color, tip)


static func _fork(clay: Clay, random: RandomNumberGenerator, from: Vector3, way: Vector3, up: Vector3, length: float, radius: float, levels: int, color: Color, tip: Color) -> void:
	var bend := (way + up * 0.35 + spread(random, 0.25)).normalized()
	var middle := from + way * length * 0.5
	var end := middle + bend * length * 0.5
	var last := levels <= 1
	clay.tube([from, middle, end], [radius, radius * 0.85, radius * (0.42 if last else 0.68)], 5 if levels > 2 else 4,
			[color.darkened(0.25) if levels > 2 else color, color, tip if last else color])
	if last:
		return
	for i: int in 2 + int(random.randf() < 0.45):
		var turn := (bend + spread(random, 0.85) + up * 0.2).normalized()
		_fork(clay, random, middle.lerp(end, random.randf_range(0.5, 1.0)), turn, up, length * random.randf_range(0.6, 0.85), radius * 0.66, levels - 1, color, tip)


## A colony of blunt fingers on a mound.
static func fingers(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color, count := 26) -> void:
	var tip := color.lerp(Color(1.0, 0.95, 0.8), 0.5)
	var place := stand(at, up, random.randf() * TAU)
	clay.pen(color, 0.65, Clay.POLYPS, 6.0)
	for i: int in count:
		var out := sqrt((i + 0.5) / count)
		var turn := i * 2.4
		var foot := Vector3(cos(turn) * out, 0.12 * (1.0 - out * out), sin(turn) * out) * size * 0.42
		var way := (Vector3(cos(turn) * out * 0.9, 1.0, sin(turn) * out * 0.9) + spread(random, 0.16)).normalized()
		var length := size * random.randf_range(0.34, 0.55) * (1.1 - 0.45 * out)
		var thick := size * random.randf_range(0.045, 0.062)
		clay.tube([place * (foot - way * 0.03), place * (foot + way * length * 0.55), place * (foot + way * length)],
				[thick, thick * 1.05, thick * 0.6], 5, [color.darkened(0.45), color, tip])


## A wide flat table with a knobbed top.
static func table(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color) -> void:
	var place := stand(at, (up * 0.4 + Vector3.UP).normalized(), random.randf() * TAU)
	var seed_turn := random.randf() * TAU
	var tall := size * 0.32
	var rim := func(u: float) -> float:
		return size * 0.5 * (1.0 + 0.13 * sin(u * TAU * 3.0 + seed_turn) + 0.07 * sin(u * TAU * 7.0 + seed_turn * 2.0) + 0.04 * sin(u * TAU * 17.0))
	clay.pen(color, 0.5, Clay.POLYPS, 6.0)
	clay.patch(30, 6, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var out: float = rim.call(u)
			if v < 0.55: # The top, dished a little.
				var part := v / 0.55
				return place * Vector3(cos(turn) * out * part, tall + size * 0.07 * part * part + size * 0.012 * sin(turn * 5.0 + part * 9.0), sin(turn) * out * part)
			var under := (v - 0.55) / 0.45
			var narrow := lerpf(0.97, 0.12, pow(under, 0.42))
			return place * Vector3(cos(turn) * out * narrow, lerpf(tall + size * 0.035, -size * 0.06, pow(under, 2.6)), sin(turn) * out * narrow),
			place * Vector3(0, tall * 0.85, 0),
			func(_u: float, v: float) -> Color:
				return Color(color.lerp(Color(1.0, 0.95, 0.85), 0.55 * smoothstep(0.38, 0.55, v)) if v < 0.56 else color.darkened(0.45), 0.0))
	var pale := color.lerp(Color(1.0, 0.95, 0.85), 0.4)
	for i: int in int(70 * clampf(size / 0.7, 0.5, 1.6)):
		var part := sqrt(random.randf()) * 0.95
		var turn := random.randf() * TAU
		var out: float = rim.call(turn / TAU)
		var foot := Vector3(cos(turn) * out * part, tall + size * 0.07 * part * part - 0.004, sin(turn) * out * part)
		var high := Vector3(cos(turn) * 0.35, 1, sin(turn) * 0.35) * random.randf_range(0.022, 0.045) * (0.6 + size * 0.6)
		clay.tube([place * foot, place * (foot + high)], [0.011, 0.006], 4, [color, pale])


## A dome folded like a brain.
static func brain(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color) -> void:
	var place := stand(at, up, random.randf() * TAU)
	var lean := random.randf() * 9.0
	clay.pen(color, 0.75, Clay.MAZE, 1.25 / clampf(size, 0.25, 0.7))
	clay.patch(22, 9, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var fall := v * PI * 0.62
			var out := sin(fall) * size * 0.5 * (1.0 + 0.07 * sin(turn * 2.0 + lean) + 0.05 * sin(turn * 3.0 + fall * 4.0 + lean))
			return place * Vector3(cos(turn) * out, cos(fall) * size * 0.4 + size * 0.02, sin(turn) * out),
			at)


## A cluster of hollow pipes.
static func pipes(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color, count := 6) -> void:
	var place := stand(at, up, random.randf() * TAU)
	for i: int in count:
		var turn := i * 2.4
		var out := sqrt(float(i) / count) * size * 0.3
		var foot := Vector3(cos(turn) * out, -0.03, sin(turn) * out)
		var way := (Vector3(cos(turn) * out * 1.4, size * 0.9, sin(turn) * out * 1.4) + spread(random, size * 0.12)).normalized()
		var tall := size * random.randf_range(0.5, 1.0)
		var wide := size * random.randf_range(0.085, 0.12)
		var aim := stand(foot, way, turn)
		clay.pen(color, 0.55, Clay.POLYPS, 5.0)
		clay.patch(11, 9, func(u: float, v: float) -> Vector3:
				var around := u * TAU
				if v < 0.67:
					var part := v / 0.67
					var r := wide * (0.62 + 0.5 * part + 0.09 * sin(part * 11.0 + around * 2.0 + i))
					return place * (aim * Vector3(cos(around) * r, tall * part, sin(around) * r))
				var into := (v - 0.67) / 0.33
				var inner := wide * lerpf(0.98, 0.55, into)
				return place * (aim * Vector3(cos(around) * inner, tall * (1.015 - 0.5 * into * into), sin(around) * inner)),
				Vector3.ZERO,
				func(_u: float, v: float) -> Color:
					return Color(color.lightened(0.3 * smoothstep(0.45, 0.67, v)) if v < 0.78 else color.darkened(0.55 + 0.4 * (v - 0.78) * 4.0), 0.0),
				(place.basis * aim.basis).y * 0.02)
		_fix_pipe(clay, 11, 9, place * aim)


# A pipe folds back inside itself, so which way is out differs by row.
static func _fix_pipe(clay: Clay, across: int, down: int, aim: Transform3D) -> void:
	var count := (across + 1) * (down + 1)
	var first := clay.points.size() - count
	var side := 0.0
	for i: int in across + 1:
		var at := first + (across + 1) + i
		var from_axis := aim.affine_inverse() * clay.points[at]
		side += clay.normals[at].dot(aim.basis * Vector3(from_axis.x, 0, from_axis.z))
	if side >= 0.0:
		return
	for i: int in count:
		clay.normals[first + i] = -clay.normals[first + i]
	for i: int in range(clay.indices.size() - 1, -1, -3):
		if clay.indices[i] < first:
			break
		var swap := clay.indices[i]
		clay.indices[i] = clay.indices[i - 1]
		clay.indices[i - 1] = swap


## A sea fan: a net of thin branches in one plane, across the current.
static func fan(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color, turn: float, rows := 11) -> void:
	var place := stand(at, up, turn)
	var facing := place.basis.z
	clay.pen(color, 0.6, Clay.POLYPS, 9.0)
	var nodes: Array[PackedVector3Array] = [PackedVector3Array([Vector3.ZERO])]
	var wide := random.randf_range(0.95, 1.25)
	for row: int in range(1, rows + 1):
		var line := PackedVector3Array()
		var out := size * (0.14 + 0.86 * pow(float(row) / rows, 0.9))
		var count := 3 + row * 3
		for i: int in count:
			var angle := (float(i) / (count - 1) - 0.5) * wide * 2.0 * (0.55 + 0.45 * row / rows)
			var ragged := 1.0 + (random.randf_range(-0.09, 0.09) if row == rows else random.randf_range(-0.02, 0.02))
			line.append(Vector3(sin(angle) * out * 0.95 * ragged + random.randf_range(-0.2, 0.2) * size / rows, cos(angle * 0.8) * out * ragged,
					0.05 * size * sin(angle * 3.0 + out * 4.0)))
		nodes.append(line)
	for row: int in range(1, rows + 1):
		var before := nodes[row - 1]
		var line := nodes[row]
		var part := float(row) / rows
		var thick := size * lerpf(0.017, 0.0045, sqrt(part))
		var tint := Color(color.darkened(0.35).lerp(color.lightened(0.15), part), part * part)
		var tint_before := Color(tint, pow(float(row - 1) / rows, 2.0))
		for i: int in line.size():
			var parent := roundi(float(i) / (line.size() - 1) * (before.size() - 1))
			clay.ribbon(place * before[parent], place * line[i], thick * 1.25, thick, facing, tint_before, tint)
			if row > 2 and i > 0 and random.randf() < 0.75:
				clay.ribbon(place * line[i - 1], place * line[i], thick * 0.7, thick * 0.7, facing, tint, tint)


## Tentacles around a mouth.
static func anemone(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color, tip: Color, count := 130) -> void:
	var place := stand(at, up, 0.0)
	for i: int in count:
		var out := sqrt((i + 1.0) / count)
		var turn := i * 2.39996
		var foot := Vector3(cos(turn) * out * 0.36, 0.07 * (1.0 - out * out), sin(turn) * out * 0.36) * size
		var lean := Vector3(cos(turn), 0, sin(turn)) * out
		var long := size * random.randf_range(0.34, 0.5)
		var one := (Vector3.UP * (1.1 - 0.6 * out) + lean * 0.7 + spread(random, 0.22)).normalized()
		var two := (one + Vector3.UP * 0.25 + lean * 0.25 + spread(random, 0.55)).normalized()
		var thick := size * 0.017
		clay.pen(color, 0.9, Clay.PLAIN, 0.3)
		clay.tube([place * foot, place * (foot + one * long * 0.5), place * (foot + one * long * 0.5 + two * long * 0.36), place * (foot + one * long * 0.5 + two * long * 0.5)],
				[thick * 1.15, thick * 0.95, thick * 0.8, thick * 1.25], 4,
				[color.darkened(0.5), color, color.lerp(tip, 0.3), tip], [0.0, 0.35, 0.85, 1.0])
	clay.pen(color.darkened(0.3), 0.3, Clay.PLAIN, 0.5)
	clay.patch(16, 5, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var fall := v * PI * 0.75
			return place * (Vector3(cos(turn) * sin(fall) * 0.4, cos(fall) * 0.12 - 0.05, sin(turn) * sin(fall) * 0.4) * size), at - up * 0.02)


## Thin plates that wind up around each other like lettuce.
static func lettuce(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color) -> void:
	var place := stand(at, up, random.randf() * TAU)
	clay.pen(color, 0.75, Clay.POLYPS, 4.0)
	var pale := color.lerp(Color(1.0, 0.95, 0.8), 0.6)
	for leaf: int in 5:
		var start := leaf * 2.2
		var reach := size * (0.52 - leaf * 0.07)
		var high := size * (0.02 + leaf * 0.1)
		clay.patch(16, 4, func(u: float, v: float) -> Vector3:
				var turn := start + (u - 0.5) * 3.6
				var ruffle := 0.05 * size * sin(u * 23.0 + leaf) * v * v
				var out := reach * (0.12 + 0.88 * v) * (0.75 + 0.35 * sin(u * PI))
				return place * Vector3(cos(turn) * out, high + reach * 0.75 * pow(v, 1.7) + ruffle, sin(turn) * out),
				Vector3.ZERO,
				func(_u: float, v: float) -> Color: return Color(color.darkened(0.4 * (1.0 - v)).lerp(pale, smoothstep(0.75, 1.0, v)), 0.0), up)


## Toadstool leather coral, with its polyps out.
static func toadstool(clay: Clay, random: RandomNumberGenerator, soft: Clay, at: Vector3, up: Vector3, size: float, color: Color) -> void:
	var place := stand(at, up, random.randf() * TAU)
	var tall := size * 0.45
	clay.pen(color.darkened(0.25), 0.3, Clay.PLAIN, 0.6)
	var cap := func(turn: float, part: float) -> Vector3:
		return Vector3(cos(turn) * part, 0, sin(turn) * part) * size * 0.5 * (1.0 + 0.12 * sin(turn * 5.0) * part) \
				+ Vector3(0, tall + size * (0.1 - 0.12 * part * part + 0.06 * sin(turn * 5.0) * part * part), 0)
	clay.patch(20, 8, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			if v <= 0.5:
				return place * (cap.call(turn, v * 2.0) as Vector3)
			var under := (v - 0.5) * 2.0
			var out := size * lerpf(0.47, 0.13, pow(under, 0.45))
			return place * Vector3(cos(turn) * out, lerpf(tall - size * 0.04, -0.03, pow(under, 1.5)), sin(turn) * out),
			place * Vector3(0, tall * 0.8, 0))
	soft.pen(color, 0.95, Clay.PLAIN, 0.3)
	for i: int in 90:
		var part := sqrt((i + 0.5) / 90.0) * 0.96
		var foot: Vector3 = cap.call(i * 2.4, part)
		var way := (Vector3(cos(i * 2.4) * part, 1.1, sin(i * 2.4) * part) + spread(random, 0.3)).normalized()
		soft.tube([place * foot, place * (foot + way * size * 0.1)], [size * 0.006, size * 0.014], 4,
				[color, color.lightened(0.45)], [0.1, 0.6])


## Button polyps: small bright discs with another color in the middle.
static func buttons(clay: Clay, random: RandomNumberGenerator, place_one: Callable, count: int, color: Color, heart: Color) -> void:
	clay.pen(color, 1.0, Clay.PLAIN, 0.2)
	for i: int in count:
		var found: Array = place_one.call()
		if found.is_empty():
			continue
		var up: Vector3 = ((found[1] as Vector3) + spread(random, 0.35)).normalized()
		var place := stand((found[0] as Vector3), up, random.randf() * TAU)
		var wide := random.randf_range(0.016, 0.028)
		var high := random.randf_range(0.012, 0.03)
		var middle := clay.corner(place * Vector3(0, high, 0), up, heart)
		var ring := clay.points.size()
		for side: int in 8:
			var way := Vector3(cos(side * TAU / 8.0), 0, sin(side * TAU / 8.0))
			clay.corner(place * (way * wide * 0.45 + Vector3.UP * high), (up + place.basis * way * 0.2).normalized(), heart.lerp(color, 0.7))
			clay.corner(place * (way * wide + Vector3.UP * high * 1.25), (up + place.basis * way * 0.5).normalized(), color)
			clay.corner(place * (way * wide * 0.5 - Vector3.UP * 0.01), place.basis * way, color.darkened(0.6))
		for side: int in 8:
			var a := ring + side * 3
			var b := ring + ((side + 1) % 8) * 3
			clay.triangle(middle, a, b)
			clay.triangle(a, a + 1, b + 1)
			clay.triangle(a, b + 1, b)
			clay.triangle(a + 1, a + 2, b + 2)
			clay.triangle(a + 1, b + 2, b + 1)


## Long whips that bend with the water.
static func whips(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, size: float, color: Color, count := 9) -> void:
	clay.pen(color, 0.7, Clay.POLYPS, 9.0)
	for i: int in count:
		var way := (up + spread(random, 0.55)).normalized()
		var path := PackedVector3Array([at])
		var radii := PackedFloat32Array([0.012 * size + 0.004])
		var loose := PackedFloat32Array([0.0])
		var long := size * random.randf_range(0.6, 1.0)
		for step: int in 5:
			path.append(path[step] + way * long / 5.0)
			way = (way + Vector3.UP * 0.12 + spread(random, 0.2)).normalized()
			radii.append(radii[0] * (1.0 - step * 0.13))
			loose.append(pow((step + 1) / 5.0, 1.5))
		clay.tube(path, radii, 4, [color.darkened(0.3), color, color.lightened(0.15)], loose)


## A giant clam, open, with its bright lips showing.
static func clam(clay: Clay, soft: Clay, at: Vector3, up: Vector3, turn: float, size: float, lips: Color) -> void:
	var place := stand(at, up, turn)
	var edge := func(u: float, side: float) -> Vector3:
		var along := (u - 0.5) * 2.0
		var fold := sin(u * TAU * 2.5 + 0.6)
		return Vector3(along * size * 0.5, size * (0.34 - 0.2 * along * along) + size * 0.045 * fold * side, side * size * (0.13 * (1.0 - along * along) + 0.01) + size * 0.06 * fold)
	for side: float in [-1.0, 1.0]:
		clay.pen(Color("#c9bfa6"), 0.1, Clay.ROCK, 3.0)
		clay.patch(30, 7, func(u: float, v: float) -> Vector3:
				var rim: Vector3 = edge.call(u, side)
				var foot := Vector3((u - 0.5) * size * 0.45, -size * 0.1, 0)
				var bulge := sin(v * PI * 0.75) * size * 0.2 * side
				return place * (rim.lerp(foot, v) + Vector3(0, 0, bulge + 0.02 * size * side * sin(u * TAU * 2.5) * (1.0 - v)) + Vector3(0, 0.012 * size * sin(v * 26.0), 0)),
				place * Vector3(0, size * 0.1, 0))
	soft.pen(lips, 1.0, Clay.POLYPS, 7.0)
	soft.patch(30, 6, func(u: float, v: float) -> Vector3:
			var side := v * 2.0 - 1.0
			var rim: Vector3 = edge.call(u, signf(side) if side != 0.0 else 1.0)
			rim.z = lerpf(edge.call(u, -1.0).z, edge.call(u, 1.0).z, v) * 1.12
			return place * (rim + Vector3(0, -size * 0.09 * (1.0 - side * side) + size * 0.012, 0)),
			Vector3.ZERO,
			func(u: float, v: float) -> Color:
				var side := absf(v * 2.0 - 1.0)
				return Color(Color("#120a30").lerp(lips, smoothstep(0.1, 0.6, side)).lerp(Color("#8affe0"), 0.5 * float(int(u * 30.0) % 3 == 0) * side), 0.02), up)


static func starfish(clay: Clay, at: Vector3, up: Vector3, turn: float, size: float, color: Color) -> void:
	var place := stand(at, up, turn)
	clay.pen(color, 0.3, Clay.POLYPS, 12.0)
	clay.patch(40, 4, func(u: float, v: float) -> Vector3:
			var arm := pow(absf(cos(u * PI * 5.0)), 2.2)
			var out := size * 0.5 * lerpf(0.3, 1.0, arm) * v
			return place * Vector3(cos(u * TAU) * out, size * 0.13 * (1.0 - v) * (1.0 - v * 0.3) * (0.7 + 0.3 * arm) + size * 0.05 * (1.0 - v * v), sin(u * TAU) * out),
			at - up * size,
			func(_u: float, v: float) -> Color: return Color(color.lightened(0.25 * (1.0 - v)), 0.0))


## A tuft of blades: eelgrass, sea lettuce or red weed.
static func tuft(clay: Clay, random: RandomNumberGenerator, at: Vector3, up: Vector3, tall: float, wide: float, color: Color, count: int, spill := 0.06, steps := 5) -> void:
	clay.pen(color, 0.12, Clay.PLAIN, 0.4)
	for i: int in count:
		var foot := at + Vector3(random.randf_range(-spill, spill), -0.02, random.randf_range(-spill, spill))
		var way := (up + spread(random, 0.32)).normalized()
		var facing := way.cross(spread(random, 1.0)).normalized()
		var long := tall * random.randf_range(0.55, 1.0)
		var tint := color.lerp(color.lightened(0.25) if random.randf() < 0.5 else color.darkened(0.3), random.randf())
		var rows: Array[int] = []
		for step: int in steps + 1:
			var part := float(step) / steps
			var half := wide * 0.5 * (1.0 - pow(part, 3.0)) * (0.55 + 0.45 * minf(part * 4.0, 1.0)) + 0.0008
			var across := way.cross(facing).normalized()
			var shade := Color(tint.darkened(0.45 * (1.0 - part)), 0.0)
			rows.append(clay.corner(foot - across * half, facing, shade, part * part))
			clay.corner(foot + across * half, facing, shade, part * part)
			foot += way * long / steps
			way = (way + spread(random, 0.16) + Vector3.DOWN * 0.05 * part).normalized()
			facing = (facing - way * facing.dot(way)).normalized()
		for step: int in steps:
			clay.triangle(rows[step], rows[step] + 1, rows[step + 1] + 1)
			clay.triangle(rows[step], rows[step + 1] + 1, rows[step + 1])


## A mussel, sharp end down.
static func mussel(clay: Clay, at: Vector3, up: Vector3, turn: float, size: float, color: Color) -> void:
	var place := stand(at, up, turn)
	clay.patch(4, 3, func(u: float, v: float) -> Vector3:
			var around := u * TAU
			var part := sin(v * PI)
			var fat := part * (0.55 + 0.45 * v)
			return place * (Vector3(cos(around) * 0.24 * fat, v - 0.15, sin(around) * 0.16 * fat) * size), place * Vector3(0, size * 0.4, 0),
			func(_u: float, v: float) -> Color: return Color(color.lightened(0.35 * (1.0 - v)), 0.0))


## A snail's shell, on its side.
static func whelk(clay: Clay, at: Vector3, up: Vector3, turn: float, size: float, color: Color) -> void:
	var place := stand(at, up, turn)
	clay.pen(color, 0.1, Clay.PLAIN, 3.0)
	clay.patch(12, 22, func(u: float, v: float) -> Vector3:
			var wind := (1.0 - v) * TAU * 3.6
			var wide := pow(v, 1.5) * 0.24 + 0.004
			var middle := Vector3(lerpf(-0.5, 0.16, pow(v, 0.8)), 0.2 + sin(wind) * wide * 0.7, cos(wind) * wide * 0.7)
			var out := Vector3(0, sin(wind), cos(wind))
			var around := u * TAU
			return place * ((middle + (out * cos(around) + Vector3.RIGHT * sin(around) * 1.15) * wide * 0.85) * size),
			place * (Vector3(-0.1, 0.2, 0) * size))


## A holdfast: many small roots that grip the rock.
static func holdfast(clay: Clay, random: RandomNumberGenerator, at: Vector3, size: float, color: Color) -> void:
	clay.pen(color, 0.0, Clay.ROCK, 4.0)
	for i: int in 10:
		var turn := i * 2.4
		var out := Vector3(cos(turn), 0, sin(turn))
		var reach := size * random.randf_range(0.55, 1.0)
		clay.tube([at + Vector3(0, size * 0.75, 0), at + out * reach * 0.3 + Vector3(0, size * 0.5, 0) + spread(random, size * 0.08),
				at + out * reach * 0.75 + Vector3(0, size * 0.12, 0) + spread(random, size * 0.1), at + out * reach * 1.05 - Vector3(0, size * 0.15, 0)],
				[size * 0.07, size * 0.06, size * 0.045, size * 0.02], 3, [color.lightened(0.15), color, color.darkened(0.2)])
	clay.absorb(Shapes.sphere(Vector3(0.75, 0.9, 0.75) * size, null, 8), Transform3D(Basis.IDENTITY, at + Vector3(0, size * 0.42, 0)))
