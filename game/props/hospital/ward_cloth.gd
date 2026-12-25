class_name HospitalWardCloth
## Blankets, pillows and curtains for the ward. Each mesh is made once and shared.
##
## A blanket measures from the middle of the bed, with y = 0 on top of the mattress.

enum { MADE, LEFT, TOP } # Tucked in; thrown back by whoever just got up; the part a tucked one has on the backrest.

const WOOL := "#ddd3ba r1"
const COBALT := "#1c3a94 r1"
const LINEN := "#efece2 r0.95"
const HALF := 0.43 # Flat part of the top, from the middle.
const EDGE := 0.05
const HANG := 0.25
const ACROSS: Array[float] = [-0.758, -0.66, -0.56, -0.5085, -0.47, -0.43, -0.34, -0.25, -0.2, -0.17, -0.15, -0.09, -0.05, 0.0,
		0.05, 0.09, 0.15, 0.17, 0.2, 0.25, 0.34, 0.43, 0.47, 0.5085, 0.56, 0.66, 0.758]
const HINGE := -0.15 # Where the backrest bends.
const FLAP := 5 # Rows of the part turned back.

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func blanket(kind: int) -> ArrayMesh:
	var key := "blanket %d" % kind
	if _meshes.has(key):
		return _meshes[key]
	var rows := 24 if kind != TOP else 6
	var tools: Array[SurfaceTool] = []
	for paint: String in [WOOL, COBALT, LINEN]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(paint))
		tools.append(tool)
	for row: int in rows:
		for column: int in ACROSS.size() - 1:
			var middle := absf(ACROSS[column] + ACROSS[column + 1]) / 2.0
			var stripe := middle < 0.05 or (middle > 0.09 and middle < 0.15) or (middle > 0.17 and middle < 0.2)
			var tool := tools[1 if stripe else 0]
			if kind == LEFT and row < FLAP - 1 or kind == TOP and row < 2:
				tool = tools[2]
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var s := ACROSS[column + corner.x]
				var v := float(row + corner.y)
				var along := _point(kind, s, v + 0.02, rows) - _point(kind, s, v - 0.02, rows)
				var over := _point(kind, s + 0.002, v, rows) - _point(kind, s - 0.002, v, rows)
				var out_of := along.cross(over)
				tool.set_normal(out_of.normalized() if out_of.length() > 1e-9 else Vector3.BACK)
				tool.add_vertex(_point(kind, s, v, rows))
	var mesh := ArrayMesh.new()
	for i: int in 3:
		if i < 2 or kind != MADE:
			tools[i].commit(mesh)
	_meshes[key] = mesh
	return mesh


## `s` runs over the blanket from side to side, in meters, and `v` along it in rows.
static func _point(kind: int, s: float, v: float, rows: int) -> Vector3:
	var out := absf(s)
	var x := out
	var y := 0.012
	var round_part := EDGE * PI / 2.0
	var hanging := 0.0
	if out > HALF:
		var angle := minf((out - HALF) / EDGE, PI / 2.0)
		x = HALF + sin(angle) * EDGE
		y -= (1.0 - cos(angle)) * EDGE
		hanging = maxf(0.0, out - HALF - round_part)
		y -= hanging
	x *= signf(s)
	var z := 0.0
	if kind == TOP:
		z = lerpf(-0.56, HINGE + 0.03, v / rows)
		y += 0.012 if v < 2.0 else 0.012 * maxf(0.0, 3.0 - v)
	else:
		var first := HINGE - 0.02
		if kind == LEFT:
			first = -0.13 + 0.24 * smoothstep(-0.5, 0.5, s) + 0.015 * sin(s * 11.0)
			if v < FLAP: # Turned back over itself.
				var turned: Array[Vector2] = [Vector2(0.24, 0.028), Vector2(0.13, 0.05), Vector2(0.03, 0.052), Vector2(-0.02, 0.028), Vector2(0.0, 0.002), Vector2(0.05, 0.0)]
				var low := clampi(floori(v), 0, FLAP - 1)
				var fold := turned[low].lerp(turned[low + 1], v - low)
				z = first + fold.x
				y += fold.y if out < HALF + 0.04 else fold.y * 0.6
				x += signf(s) * fold.y * smoothstep(HALF, HALF + 0.08, out) * 0.8
			else:
				z = lerpf(first + 0.05, 1.05, (v - FLAP) / (rows - FLAP))
		else:
			z = lerpf(first, 1.05, v / rows)
	if z > 0.9: # Over the end of the mattress.
		var down := z - 0.9
		z = 0.9 + minf(down, 0.03)
		y = minf(y, 0.012 - maxf(0.0, down - 0.02)) # The corners hang no lower than the sides.
	x += signf(s) * hanging * (0.05 + 0.09 * sin(z * 21.0 + signf(s)) + 0.05 * sin(z * 37.0))
	if hanging <= 0.0:
		var deep := 0.011 if kind == LEFT else 0.0022
		y += deep * (1.0 + sin(z * 17.0 + s * 9.0) * 0.6 + sin(s * 14.0 - z * 6.0) * 0.6 + sin(z * 31.0 - s * 21.0) * 0.25)
		if kind == LEFT: # Where the knees were.
			y += 0.035 * exp(-pow((s - 0.08) / 0.16, 2.0) - pow((z - 0.62) / 0.13, 2.0))
	return Vector3(x, y, z)


## Its middle is the origin. The dent is where a head was.
static func pillow(dent: bool) -> ArrayMesh:
	var key := "pillow %s" % dent
	if _meshes.has(key):
		return _meshes[key]
	const AROUND := 32
	const RINGS := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(LINEN))
	tool.set_smooth_group(0)
	var place := func(i: int, ring: int) -> Vector3:
		var turn := TAU * float(i % AROUND) / AROUND
		var up := lerpf(-PI / 2.0, PI / 2.0, float(ring) / RINGS)
		var flat := Vector2(_soft(cos(turn), 0.35), _soft(sin(turn), 0.35)) * _soft(cos(up), 0.75)
		var at := Vector3(flat.x * 0.32, _soft(sin(up), 0.9) * 0.065 * (1.0 - 0.35 * pow(maxf(absf(flat.x), absf(flat.y)), 4.0)), flat.y * 0.2)
		if dent and at.y > 0.0:
			at.y -= 0.045 * exp(-pow(at.x / 0.12, 2.0) - pow(at.z / 0.1, 2.0))
			at.y += 0.004 * sin(at.x * 45.0 + at.z * 22.0)
		return at
	for ring: int in RINGS:
		for i: int in AROUND:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				tool.add_vertex(place.call(i + corner.x, ring + corner.y))
	tool.index()
	tool.generate_normals()
	_meshes[key] = tool.commit()
	return _meshes[key]


static func _soft(value: float, power: float) -> float:
	return signf(value) * pow(absf(value), power)


## A curtain pushed to the end of its rail: a few deep folds, hanging from y = 0.
static func gathered(height: float) -> ArrayMesh:
	var key := "gathered %.2f" % height
	if _meshes.has(key):
		return _meshes[key]
	const AROUND := 40
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#ebe4d0 r1"))
	var hem := SurfaceTool.new()
	hem.begin(Mesh.PRIMITIVE_TRIANGLES)
	hem.set_material(Blocks.material(COBALT))
	var place := func(i: int, y: float) -> Vector3:
		var turn := TAU * float(i % AROUND) / AROUND
		var out := 1.0 + 0.3 * sin(turn * 7.0) + 0.1 * sin(turn * 3.0 + 1.0)
		var full := lerpf(0.72, 1.0, clampf(-y / height, 0.0, 1.0))
		return Vector3(cos(turn) * out * 0.105 * full, y, sin(turn) * out * 0.05 * full)
	var levels: Array[float] = [0.0, -height * 0.5, -height + 0.14, -height + 0.07, -height]
	for level: int in levels.size() - 1:
		var into := hem if level == 2 else tool
		for i: int in AROUND:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var here: Vector3 = place.call(i + corner.x, levels[level + corner.y])
				var along: Vector3 = (place.call(i + corner.x + 1, 0.0) as Vector3) - (place.call(i + corner.x + AROUND - 1, 0.0) as Vector3)
				into.set_normal(Vector3(along.z, 0, -along.x).normalized())
				into.add_vertex(here)
	var mesh := ArrayMesh.new()
	tool.commit(mesh)
	hem.commit(mesh)
	_meshes[key] = mesh
	return mesh


## A curtain drawn, from x = 0 to `width`, hanging from y = 0 with a cobalt hem. No
## two folds are alike. Scaling x gathers it.
static func hanging(width: float, height: float) -> ArrayMesh:
	var key := "hanging %.2f %.2f" % [width, height]
	if _meshes.has(key):
		return _meshes[key]
	var folds := roundi(width / 0.16)
	var steps := folds * 9
	var tools: Array[SurfaceTool] = []
	for paint: String in ["#ebe4d0 r1", COBALT]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(paint))
		tools.append(tool)
	var place := func(i: float, y: float) -> Vector3:
		var along := i / steps
		var turn := along * folds * TAU + 0.9 * sin(along * 13.0) + 0.5 * sin(along * 29.0 + 1.0)
		var deep := (0.026 + 0.012 * sin(along * 23.0 + 2.0)) * lerpf(0.55, 1.25, -y / height)
		return Vector3(along * width + 0.012 * sin(turn * 2.0), y, sin(turn) * deep)
	var levels: Array[float] = [0.0, -height * 0.45, -height + 0.14, -height + 0.07, -height]
	for level: int in levels.size() - 1:
		var into := tools[1 if level == 2 else 0]
		for i: int in steps:
			for side: float in [1.0, -1.0]:
				var order: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
				if side < 0.0:
					order.reverse()
				for corner: Vector2i in order:
					var y := levels[level + corner.y]
					var along: Vector3 = (place.call(i + corner.x + 0.5, y) as Vector3) - (place.call(i + corner.x - 0.5, y) as Vector3)
					var out := Vector3(-along.z, 0, along.x).normalized() * side
					into.set_normal(out)
					into.add_vertex((place.call(float(i + corner.x), y) as Vector3) + out * 0.0015)
	var mesh := ArrayMesh.new()
	for tool: SurfaceTool in tools:
		tool.index()
		tool.commit(mesh)
	_meshes[key] = mesh
	return mesh
