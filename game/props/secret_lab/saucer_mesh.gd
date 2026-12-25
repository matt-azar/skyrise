class_name LabSaucerMesh
## The craft's shapes. Everything is one smooth sheet after another, worked out from
## a few curves, and none of it touches the scene tree, so it can run while the floor
## is being read. Heights count from the hangar's floor, and the hatch is toward +Z.

const RIM := 4.8 ## The craft's radius.
const RIM_Y := 2.7
const FLOOR_Y := 1.4 ## The cabin's floor.
const FLOOR_R := 3.7
const HATCH := 0.72 ## Half the width of the way in.
const RAMP_TOP := 2.9
const RAMP_FOOT := 5.35


## The hull's underside at a distance from the middle.
static func under(r: float) -> float:
	return RIM_Y - 1.7 * sqrt(maxf(1.0 - pow(r / RIM, 4.0), 0.0))


## The top of the hull. It dips a little in the middle, like a sand dollar.
static func over(r: float) -> float:
	return RIM_Y + 1.9 * pow(maxf(1.0 - pow(r / RIM, 2.2), 0.0), 0.62) - 0.13 * exp(-r * r / 0.55)


## How high the ramp is at a distance south of the middle.
static func ramp(z: float) -> float:
	return FLOOR_Y * clampf((RAMP_FOOT - z) / (RAMP_FOOT - RAMP_TOP), 0.0, 1.0)


## A surface through rows of points. Its front is to the right of rows × columns, or
## the other way with `inward`. A row may shrink to a point at either end.
static func sheet(rows: Array[PackedVector3Array], inward := false, closed := true) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var across := rows[0].size()
	var last := rows.size() - 1
	var side := -1.0 if inward else 1.0
	for i: int in rows.size():
		var row := rows[i]
		var before := rows[maxi(i - 1, 0)]
		var after := rows[mini(i + 1, last)]
		points.append_array(row)
		for j: int in across:
			var left := row[j - 1] if j > 0 else (row[across - 2] if closed else row[0])
			var right := row[j + 1] if j < across - 1 else (row[1] if closed else row[j])
			var normal := (right - left).cross(after[j] - before[j]) * side
			if normal.length_squared() < 1e-14: # A pole.
				var other := after if i == 0 else before
				normal = row[j] - (other[0] + other[across / 2]) / 2.0
			normals.append(normal.normalized())
			uvs.append(Vector2(float(i) / last, float(j) / (across - 1)))
	for i: int in last:
		for j: int in across - 1:
			var a := i * across + j
			var c := a + across
			if inward:
				indices.append_array(PackedInt32Array([a, a + 1, c, a + 1, c + 1, c]))
			else:
				indices.append_array(PackedInt32Array([a, c, a + 1, a + 1, c, c + 1]))
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_TEX_UV] = uvs
	made[Mesh.ARRAY_INDEX] = indices
	return made


## An outline of [radius, height] spun round, starting at the bottom middle.
static func spin(outline: PackedVector2Array, sides: int) -> Array[PackedVector3Array]:
	var ways := PackedVector3Array()
	for j: int in sides + 1:
		ways.append(Vector3(sin(TAU * j / sides), 0, cos(TAU * j / sides)))
	var rows: Array[PackedVector3Array] = []
	for point: Vector2 in outline:
		var row := PackedVector3Array()
		for way: Vector3 in ways:
			row.append(Vector3(way.x * point.x, point.y, way.z * point.x))
		rows.append(row)
	return rows


static func hull() -> Array:
	var outline := PackedVector2Array()
	for i: int in 23: # Closer together toward the rim, where it turns sharply.
		var r := RIM * sin(PI / 2.0 * i / 22.0)
		outline.append(Vector2(r, under(r)))
	for i: int in range(22, -1, -1):
		var r := RIM * sin(PI / 2.0 * i / 23.0)
		outline.append(Vector2(r, over(r)))
	var rows := spin(outline, 144)
	for i: int in rows.size(): # Each mantle rises toward the seam where it lies over the next.
		var along := float(i) / (rows.size() - 1)
		var before := outline[maxi(i - 1, 0)]
		var after := outline[mini(i + 1, outline.size() - 1)]
		var out := Vector2(after.y - before.y, before.x - after.x).normalized()
		for j: int in rows[i].size():
			var high := swell(TAU * j / 144.0, along, outline[i].x)
			var way := Vector3(sin(TAU * j / 144.0), 0, cos(TAU * j / 144.0))
			rows[i][j] += (way * out.x + Vector3.UP * out.y) * high
	return sheet(rows)


## The room: its floor, wall and ceiling in one piece, seen from inside.
static func cabin() -> Array:
	return sheet(spin(_cabin_outline(), 96), true)


static func _cabin_outline() -> PackedVector2Array:
	var knots: Array[Vector2] = [Vector2(3.35, 1.4), Vector2(3.72, 1.46), Vector2(3.95, 1.75), Vector2(4.12, 2.2), Vector2(4.12, 2.75), Vector2(3.85, 3.35),
			Vector2(3.2, 3.88), Vector2(2.2, 4.2), Vector2(1.1, 4.33), Vector2(0, 4.36)]
	var outline := PackedVector2Array([Vector2(0, 1.4), Vector2(0.5, 1.4), Vector2(0.95, 1.4), Vector2(1.6, 1.4), Vector2(2.3, 1.4), Vector2(2.9, 1.4)])
	for i: int in knots.size() - 1:
		for step: int in 4:
			outline.append(knots[i].cubic_interpolate(knots[i + 1], knots[maxi(i - 1, 0)], knots[mini(i + 2, knots.size() - 1)], step / 4.0))
	outline.append(knots[-1])
	return outline


## A limb along a path, as thick as `radii` say at each point. `flat` squashes it.
static func limb(path: Array[Vector3], radii: Array[float], sides := 14, flat := 1.0) -> Array:
	var rows: Array[PackedVector3Array] = []
	var across := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along).normalized() * flat
		var row := PackedVector3Array()
		for side: int in sides + 1:
			var angle := TAU * side / sides
			row.append(path[i] + (across * cos(angle) + up * sin(angle)) * radii[i])
		rows.append(row)
	return sheet(rows, true)


## A smooth path through some points, with the thickness at each: [point, radius].
static func smooth_limb(knots: Array[Vector4], sides := 14, flat := 1.0, steps := 5) -> Array:
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	for i: int in knots.size() - 1:
		for step: int in steps:
			var at := knots[i].cubic_interpolate(knots[i + 1], knots[maxi(i - 1, 0)], knots[mini(i + 2, knots.size() - 1)], float(step) / steps)
			path.append(Vector3(at.x, at.y, at.z))
			radii.append(maxf(at.w, 0.0))
	path.append(Vector3(knots[-1].x, knots[-1].y, knots[-1].z))
	radii.append(knots[-1].w)
	return limb(path, radii, sides, flat)


## The leg that points toward +Z, from inside the hull to a pad on the floor.
static func leg() -> Array:
	return smooth_limb([Vector4(0, 1.25, 3.05, 0.0), Vector4(0, 1.23, 3.08, 0.13), Vector4(0, 1.08, 3.22, 0.14), Vector4(0, 0.75, 3.52, 0.085), Vector4(0, 0.36, 3.7, 0.055), Vector4(0, 0.12, 3.78, 0.075),
			Vector4(0, 0.05, 3.8, 0.24), Vector4(0, 0.012, 3.8, 0.27), Vector4(0, 0.0, 3.8, 0.0)], 18)


## The ramp from its upper end at the origin: a tongue with a soft edge.
static func tongue() -> Array:
	var rows: Array[PackedVector3Array] = []
	var run := RAMP_FOOT - RAMP_TOP
	for i: int in 15:
		var k := i / 14.0
		var wide := HATCH * (0.96 + 0.05 * k) * sqrt(clampf((1.012 - k) * 24.0, 0.0, 1.0))
		var thick := lerpf(0.055, 0.012, k)
		var middle := Vector3(0, -FLOOR_Y * k - thick, run * k)
		var row := PackedVector3Array()
		for j: int in 25:
			var angle := TAU * j / 24.0
			# A flat oval: nearly straight above and below, round at its edges.
			var x := signf(cos(angle)) * pow(absf(cos(angle)), 0.35)
			var y := signf(sin(angle)) * pow(absf(sin(angle)), 0.6)
			row.append(middle + Vector3(x * wide, y * thick, 0))
		rows.append(row)
	return sheet(rows)


## How far a mantle stands out, by the turn from the hatch in radians and the place on
## the outline from 0, the middle of the underside, to 1, the crown.
static func swell(angle: float, along: float, r: float) -> float:
	var f := fposmod(3.0 * angle / TAU + 1.3 * along, 1.0)
	return (f - 0.5) * 0.17 * smoothstep(0.0, 0.1, minf(f, 1.0 - f)) * smoothstep(0.2, 1.6, r)


## The sides and the lintel of the way in, between the room and the hull.
static func throat() -> Array:
	# Round the opening from the floor on one side, over the top, to the floor on the other.
	var inside := _cabin_outline()
	var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var path := PackedVector2Array()
	for i: int in 13:
		path.append(Vector2(-HATCH, lerpf(FLOOR_Y - 0.01, 2.26, i / 12.0)))
	for i: int in range(1, 9):
		path.append(Vector2(-0.48, 2.26) + Vector2(-cos(PI / 2.0 * i / 8.0), sin(PI / 2.0 * i / 8.0)) * 0.24)
	for i: int in range(1, 5): # Over the top the hull is round, so a few steps.
		path.append(Vector2(-0.48 + 0.12 * i, 2.5))
	for i: int in range(path.size() - 2, -1, -1):
		path.append(Vector2(-path[i].x, path[i].y))
	for point: Vector2 in path:
		var high := point.y + 0.12 * smoothstep(1.6, 2.3, point.y)
		var near := 3.35
		for i: int in range(1, inside.size()):
			if inside[i].y >= high and inside[i - 1].y < high:
				near = lerpf(inside[i - 1].x, inside[i].x, inverse_lerp(inside[i - 1].y, inside[i].y, high))
				break
		var low := (RIM_Y - point.y) / 1.7
		var far := RIM * pow(1.0 - low * low, 0.25)
		var along := asin(far / RIM) / (PI / 2.0) * 22.0 / 45.0
		far += swell(atan2(point.x, far), along, far) * smoothstep(1.3, 2.3, point.y)
		var a := Vector3(point.x, high, sqrt(near * near - point.x * point.x))
		var b := Vector3(point.x, point.y, sqrt(far * far - point.x * point.x))
		rows[0].append(a)
		rows[1].append((a + b) / 2.0)
		rows[2].append(b)
	var parts: Array = [sheet(rows, false, false)]
	for side: float in [-1.0, 1.0]: # Beside the top of the ramp, below the floor
		var strip: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
		for i: int in 9:
			var z := lerpf(2.76, 3.9, i / 8.0)
			strip[0].append(Vector3(HATCH * side, minf(under(Vector2(z, HATCH).length()), FLOOR_Y), z))
			strip[1].append(Vector3(HATCH * side, FLOOR_Y, z))
		parts.append(sheet(strip, side < 0.0, false))
	return joined(parts)


static func joined(parts: Array) -> Array:
	var made := (parts[0] as Array).duplicate()
	for part: Array in parts.slice(1):
		var first := (made[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
			made[slot] = made[slot] + part[slot]
		var indices: PackedInt32Array = made[Mesh.ARRAY_INDEX]
		for index: int in part[Mesh.ARRAY_INDEX] as PackedInt32Array:
			indices.append(first + index)
		made[Mesh.ARRAY_INDEX] = indices
	return made


## A chair poured in one piece, facing -Z. Its cushion is 0.44 high.
static func chair() -> Array:
	var rows: Array[PackedVector3Array] = []
	var knots: Array[Vector2] = [Vector2(0, 0.0), Vector2(0.30, 0.004), Vector2(0.24, 0.035), Vector2(0.10, 0.13), Vector2(0.10, 0.24), Vector2(0.24, 0.36), Vector2(0.36, 0.47)]
	var sides := 40
	var profile := PackedVector2Array()
	for i: int in knots.size() - 1:
		for step: int in 3:
			profile.append(knots[i].cubic_interpolate(knots[i + 1], knots[maxi(i - 1, 0)], knots[mini(i + 2, knots.size() - 1)], step / 3.0))
	for point: Vector2 in profile:
		var row := PackedVector3Array()
		for j: int in sides + 1:
			row.append(Vector3(sin(TAU * j / sides) * point.x, point.y, cos(TAU * j / sides) * point.x))
		rows.append(row)
	# The shell: up the outside, over the lip, and down inside to the cushion.
	for i: int in 17:
		var row := PackedVector3Array()
		for j: int in sides + 1:
			var angle := TAU * j / sides
			var way := Vector3(sin(angle), 0, cos(angle))
			var back := smoothstep(-0.15, 0.95, way.z)
			var lip := 0.49 + 0.12 * (1.0 - absf(way.z)) + 0.66 * back
			var y := 0.0
			var r := 0.0
			if i <= 8:
				var k := i / 8.0
				y = lerpf(0.47, lip, sin(k * PI / 2.0))
				r = 0.36 + 0.05 * sin(k * PI / 2.0)
			else:
				var k := (i - 8) / 8.0
				y = lerpf(lip, 0.44, sin(k * PI / 2.0))
				r = (0.41 - 0.075 * smoothstep(0.0, 0.25, k)) * cos(maxf(k - 0.45, 0.0) / 0.55 * PI / 2.0)
			row.append(Vector3(way.x * r, y, way.z * r + 0.32 * maxf(y - 0.45, 0.0) * back))
		rows.append(row)
	return sheet(rows)


## A shelf that grows out of the wall and goes back into it, from one angle to another
## in degrees from the hatch, counted toward +X.
static func shelf(from: float, to: float, height: float) -> Array:
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	for i: int in 25:
		var k := i / 24.0
		var angle := deg_to_rad(lerpf(from, to, k))
		var out := 3.78 + 0.30 * pow(absf(k * 2.0 - 1.0), 5.0)
		path.append(Vector3(sin(angle) * out, height, cos(angle) * out))
		radii.append(0.66 * pow(clampf(minf(k, 1.0 - k) * 5.0, 0.0, 1.0), 0.45))
	return limb(path, radii, 24, 0.07)


static func mesh(surface: Array, material: Material) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	made.surface_set_material(0, material)
	return made


## What the player bumps into: the floor with the hatch cut out, the ramp, the walls
## inside, and the hull and the sides of the ramp from outside.
static func solid() -> PackedVector3Array:
	var faces := PackedVector3Array()
	# The floor, in strips from west to east.
	var z_of := func(x: float) -> float: return sqrt(maxf(FLOOR_R * FLOOR_R - x * x, 0.0))
	var edges: Array[float] = []
	for i: int in 9:
		edges.append(lerpf(-FLOOR_R, -HATCH, i / 8.0))
	for i: int in 9:
		edges.append(lerpf(HATCH, FLOOR_R, i / 8.0))
	for i: int in edges.size() - 1:
		var a := edges[i]
		var b := edges[i + 1]
		var south_a: float = z_of.call(a) if absf(a) + absf(b) > 1.5 else RAMP_TOP
		var south_b: float = z_of.call(b) if absf(a) + absf(b) > 1.5 else RAMP_TOP
		_quad(faces, Vector3(a, FLOOR_Y, -z_of.call(a)), Vector3(b, FLOOR_Y, -z_of.call(b)), Vector3(b, FLOOR_Y, south_b), Vector3(a, FLOOR_Y, south_a))
	_quad(faces, Vector3(-HATCH, FLOOR_Y, RAMP_TOP), Vector3(HATCH, FLOOR_Y, RAMP_TOP), Vector3(HATCH, 0, RAMP_FOOT), Vector3(-HATCH, 0, RAMP_FOOT))
	for side: float in [-1.0, 1.0]:
		var x := HATCH * side
		_quad(faces, Vector3(x, FLOOR_Y, RAMP_TOP), Vector3(x, 0, RAMP_FOOT), Vector3(x, 0, RAMP_TOP), Vector3(x, 0, RAMP_TOP))
		for i: int in 8: # Beside the ramp, up through the hull.
			var a := lerpf(RAMP_TOP, 4.74, i / 8.0)
			var b := lerpf(RAMP_TOP, 4.74, (i + 1) / 8.0)
			_quad(faces, Vector3(x, minf(under(a), FLOOR_Y), a), Vector3(x, minf(under(b), 2.5), b), Vector3(x, 3.2, b), Vector3(x, 3.2, a))
	for i: int in 40:
		var a := TAU * i / 40.0
		var b := TAU * (i + 1) / 40.0
		var one := Vector3(sin(a), 0, cos(a))
		var two := Vector3(sin(b), 0, cos(b))
		if not (one.z > 0.0 and absf(one.x + two.x) / 2.0 * FLOOR_R < HATCH):
			_quad(faces, one * FLOOR_R + Vector3(0, FLOOR_Y, 0), two * FLOOR_R + Vector3(0, FLOOR_Y, 0), two * FLOOR_R + Vector3(0, 4.0, 0), one * FLOOR_R + Vector3(0, 4.0, 0))
		var rings: Array[Vector2] = [Vector2(0.01, under(0.0)), Vector2(3.0, under(3.0)), Vector2(4.1, under(4.1)), Vector2(4.6, under(4.6)), Vector2(4.8, 2.7), Vector2(4.4, over(4.4)), Vector2(3.0, over(3.0)), Vector2(0.01, 4.6)]
		for ring: int in rings.size() - 1:
			var low := rings[ring]
			var high := rings[ring + 1]
			if one.z > 0.0 and absf(one.x + two.x) / 2.0 * 4.4 < HATCH + 0.3 and low.x > 2.0 and ring < 4:
				continue # The way in. Its own sides close it.
			_quad(faces, one * low.x + Vector3(0, low.y, 0), two * low.x + Vector3(0, low.y, 0), two * high.x + Vector3(0, high.y, 0), one * high.x + Vector3(0, high.y, 0))
	return faces


static func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append_array([a, b, c, a, c, d])
