class_name RestDiningCloth
## Linen and velvet as bent surfaces: the finished napkins and the pleats of a curtain.

const LINEN := "rest_linen"
## The folds that can be made, and what they are called.
const NAMES: Dictionary[String, String] = {"mitre": "Bishop's hat", "fan": "Fan", "lily": "Lily", "swan": "Swan"}

static var _made: Dictionary[String, ArrayMesh] = {}


## A finished napkin by its name, or "loose" for one that was shaken out.
static func napkin(kind: String) -> ArrayMesh:
	if not _made.has(kind):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)
		match kind:
			"mitre":
				_mitre(tool)
			"fan":
				_fan(tool)
			"lily":
				_lily(tool)
			"swan":
				_swan(tool)
			_:
				_sheet(tool, _loose, 14, 14)
		tool.generate_normals()
		tool.set_material(Blocks.material(LINEN))
		_made[kind] = tool.commit()
	return _made[kind]


## A finished napkin to carry.
static func held(kind: String, quality := 1.0) -> Held:
	var made := Held.new("napkin:" + kind, "Napkin, folded as a %s" % NAMES[kind].to_lower(), Vector3(0.12, 0.13, 0.12))
	made.data = {"kind": kind, "quality": quality}
	made.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.14, -0.3, -0.5))
	var node := MeshInstance3D.new()
	node.mesh = _made[kind] if _made.has(kind) else napkin(kind)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(node)
	return made


## Pleats that hang from y 0 and run from x 0 to `width`.
static func pleated(width: float, height: float, pleats: int, depth: float, paint: String) -> ArrayMesh:
	var key := "pleats %.2f %.2f %d %s" % [width, height, pleats, paint]
	if not _made.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)
		_sheet(tool, func(u: float, v: float) -> Vector3:
			return Vector3(u * width, -v * height, sin(u * pleats * TAU + 0.4 * sin(v * 3.0 + u * 15.0)) * depth * lerpf(0.6, 1.0, v)), pleats * 6, 5)
		tool.generate_normals()
		tool.set_material(Blocks.material(paint))
		_made[key] = tool.commit()
	return _made[key]


## Adds a grid bent by `shape`, which gets two numbers from 0 to 1.
static func _sheet(tool: SurfaceTool, shape: Callable, columns: int, rows: int) -> void:
	for row: int in rows:
		for column: int in columns:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				corners.append(shape.call(float(column + step.x) / columns, float(row + step.y) / rows))
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[i])


## Rumpled, as it falls when nobody minds it.
static func _loose(u: float, v: float) -> Vector3:
	var x := (u - 0.5) * 0.24
	var z := (v - 0.5) * 0.22
	return Vector3(x + 0.012 * sin(v * 7.0), 0.012 + 0.011 * sin(u * 9.0 + v * 4.0) + 0.008 * sin(v * 13.0 - u * 5.0) + 0.02 * exp(-60.0 * (x * x + z * z)), z + 0.014 * sin(u * 6.0))


static func _mitre(tool: SurfaceTool) -> void:
	_sheet(tool, func(u: float, v: float) -> Vector3:
		var way := u * TAU
		var high := 0.062 + 0.088 * (1.0 - absf(sin(way)))
		var y := v * high
		return Vector3(sin(way) * 0.058 * (1.0 - 1.6 * y), y, cos(way) * (0.04 - 0.09 * maxf(y - 0.05, 0.0))), 32, 6)
	for side: float in [0.0, PI]: # The pocket that keeps it round, cut on a slant.
		_sheet(tool, func(u: float, v: float) -> Vector3:
			var way := lerpf(-1.45, 1.45, u) + side
			var y := v * (0.022 + 0.055 * u)
			return Vector3(sin(way) * 0.0605 * (1.0 - 1.6 * y), y, cos(way) * (0.0435 - 0.09 * maxf(y - 0.05, 0.0))), 14, 3)


static func _fan(tool: SurfaceTool) -> void:
	const PLEATS := 13
	tool.set_smooth_group(0xFFFFFFFF) # Creases stay sharp.
	for layer: int in 2:
		_sheet(tool, func(u: float, v: float) -> Vector3:
			var column := roundi(u * PLEATS * 2)
			var way := lerpf(-0.12, PI + 0.12, u)
			var r := lerpf(0.012, 0.118 - 0.018 * layer, v)
			return Vector3(cos(way) * r, sin(way) * r + 0.022, (0.011 if column % 2 == 0 else -0.011) * (0.25 + v) + 0.007 * layer), PLEATS * 2, 2)
	tool.set_smooth_group(0)
	_sheet(tool, func(u: float, v: float) -> Vector3: # The corner that props it up.
		var wide := lerpf(0.062, 0.012, v)
		return Vector3((u - 0.5) * wide * 2.0, lerpf(0.0, 0.075, v), lerpf(-0.058, -0.006, v)), 4, 3)


static func _lily(tool: SurfaceTool) -> void:
	_sheet(tool, func(u: float, v: float) -> Vector3:
		var way := u * TAU
		return Vector3(sin(way) * (0.042 - 0.007 * v), v * 0.05, cos(way) * (0.042 - 0.007 * v)), 20, 2)
	for ring: int in 2:
		for i: int in 4:
			var turned := Basis(Vector3.UP, i * PI / 2.0 + ring * PI / 4.0)
			var out := 0.085 if ring == 0 else 0.03
			var tall := 0.1 if ring == 0 else 0.15
			_sheet(tool, func(u: float, v: float) -> Vector3:
				var wide := 0.036 * sqrt(maxf(sin(PI * lerpf(0.28, 1.0, v)), 0.0))
				var across := (u - 0.5) * 2.0
				var droop := 0.055 * pow(v, 4.0) if ring == 0 else 0.0
				return turned * Vector3(across * wide, 0.03 + tall * sin(v * 1.45) * 0.9 - droop, 0.028 + out * v * v + 0.012 * across * across * (1.0 - v)), 6, 8)


static func _swan(tool: SurfaceTool) -> void:
	_sheet(tool, func(u: float, v: float) -> Vector3: # The body, open like a boat.
		var along := lerpf(-1.0, 1.0, v)
		var wide := 0.046 * pow(maxf(1.0 - along * along, 0.0), 0.55)
		var way := lerpf(-1.75, 1.75, u)
		return Vector3(sin(way) * wide, 0.036 - cos(way) * 0.036 * (0.35 + 0.65 * (1.0 - along * along)) + 0.03 * maxf(-along, 0.0) * along * along, along * 0.075), 12, 12)
	for side: float in [-1.0, 1.0]: # Wings, a little lifted.
		_sheet(tool, func(u: float, v: float) -> Vector3:
			var along := lerpf(0.045, -0.095, v)
			return Vector3(side * (0.044 + 0.012 * sin(v * PI) - 0.024 * v), 0.028 + u * (0.02 + 0.05 * sin(v * PI * 0.62)), along), 3, 8)
	var path: Array[Vector3] = [Vector3(0, 0.02, 0.055), Vector3(0, 0.045, 0.087), Vector3(0, 0.08, 0.088), Vector3(0, 0.115, 0.066), Vector3(0, 0.145, 0.06), Vector3(0, 0.162, 0.078), Vector3(0, 0.152, 0.1), Vector3(0, 0.135, 0.117)]
	var widths: Array[float] = [0.024, 0.019, 0.014, 0.011, 0.0105, 0.012, 0.008, 0.001]
	_sheet(tool, func(u: float, v: float) -> Vector3:
		var at := v * (path.size() - 1)
		var i := mini(int(at), path.size() - 2)
		var middle := path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], at - i)
		var ahead := path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], minf(at - i + 0.05, 1.05))
		var along := (ahead - middle).normalized()
		var up := along.cross(Vector3.RIGHT)
		var wide := lerpf(widths[i], widths[i + 1], at - i)
		return middle + Vector3.RIGHT * cos(u * TAU) * wide * 0.75 + up * sin(u * TAU) * wide, 10, 28)
	tool.set_smooth_group(0xFFFFFFFF)
	_sheet(tool, func(u: float, v: float) -> Vector3: # The tail is a little fan.
		var way := lerpf(0.5, PI - 0.5, u)
		return Vector3(cos(way) * v * 0.055, 0.032 + sin(way) * v * 0.062, -0.062 - 0.022 * v + (0.005 if roundi(u * 10) % 2 == 0 else -0.005) * v), 10, 2)
