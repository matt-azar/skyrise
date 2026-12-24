class_name PenthouseGreens
## Grows the clipped trees, grasses, palms and orchids of the terrace and the
## conservatory. Each shape is built once and shared by every copy.

const SHADER := "res://game/props/penthouse/terrace_leaf.gdshader"
const STEPS := 4

static var _grown: Dictionary[String, ArrayMesh] = {}
static var _materials: Dictionary[float, ShaderMaterial] = {}


## `kind` is one of the functions below. The same seed always grows the same plant.
static func grow(kind: String, seed_number: int, wind: float) -> ArrayMesh:
	var key := "%s %d %.2f" % [kind, seed_number, wind]
	if not _grown.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(leaf_material(wind))
		var dice := RandomNumberGenerator.new()
		dice.seed = seed_number + 1
		match kind:
			"ball":
				_clipped(tool, dice, func(way: Vector3) -> Vector3: return way * 0.36 + Vector3.UP * 0.36, 800)
			"cone":
				_clipped(tool, dice, func(way: Vector3) -> Vector3:
					var up := (way.y + 1.0) * 0.5
					var out := Vector3(way.x, 0, way.z).normalized() * lerpf(0.34, 0.03, up)
					return out + Vector3.UP * up * 1.3, 1100)
			"hedge":
				_clipped(tool, dice, func(way: Vector3) -> Vector3:
					var on := way / maxf(absf(way.x), maxf(absf(way.y), absf(way.z)))
					return on * Vector3(0.44, 0.17, 0.15) + Vector3.UP * 0.17, 850)
			"grass":
				_grass(tool, dice)
			"palm":
				_palm(tool, dice)
			"orchid":
				_orchid(tool, dice)
			"straps":
				_straps(tool, dice)
			"crown":
				_crown(tool, dice)
			"trail":
				_trail(tool, dice, false)
			"trail_dry":
				_trail(tool, dice, true)
			"orchid_bud":
				_orchid(tool, dice, false)
			"sprout":
				_sprout(tool, dice)
			"lily":
				_lily(tool, dice)
			_:
				push_error("No plant called " + kind)
		_grown[key] = tool.commit()
	return _grown[key]


static func leaf_material(wind: float) -> ShaderMaterial:
	if not _materials.has(wind):
		var material := ShaderMaterial.new()
		material.shader = load(SHADER) as Shader
		material.set_shader_parameter(&"wind", wind)
		_materials[wind] = material
	return _materials[wind]


## A leaf that starts at `from`, sets out along `way` and bends down as it goes.
static func leaf(tool: SurfaceTool, from: Vector3, way: Vector3, length: float, width: float, droop: float,
		tint: Color, sway: float, steps := STEPS, blunt := false) -> Vector3:
	var at := from
	var heading := way.normalized()
	var across := heading.cross(Vector3.UP)
	across = Vector3.RIGHT if across.length_squared() < 0.001 else across.normalized()
	var old: Array[Vector3] = []
	var old_normal := Vector3.UP
	for i: int in steps + 1:
		var part := float(i) / steps
		var half := width * 0.5 * (sin(PI * minf(part * 0.86 + 0.14, 1.0)) if not blunt else 1.0 - pow(part, 4.0))
		var normal := across.cross(heading).normalized()
		var pair: Array[Vector3] = [at - across * half, at + across * half]
		if i > 0:
			var low := tint.darkened(0.3 * (1.0 - part + 1.0 / steps))
			var high := tint.darkened(0.3 * (1.0 - part))
			low.a = sway * (part - 1.0 / steps)
			high.a = sway * part
			_corner(tool, old[0], old_normal, low)
			_corner(tool, pair[0], normal, high)
			_corner(tool, old[1], old_normal, low)
			_corner(tool, old[1], old_normal, low)
			_corner(tool, pair[0], normal, high)
			_corner(tool, pair[1], normal, high)
		old = pair
		old_normal = normal
		if i < steps:
			at += heading * length / steps
			heading = (heading + Vector3.DOWN * droop / steps).normalized()
	return at


static func stalk(tool: SurfaceTool, path: Array[Vector3], thick: float, thin: float, tint: Color, sway := 0.0) -> void:
	const SIDES := 6
	for i: int in path.size() - 1:
		var along := (path[i + 1] - path[i]).normalized()
		var side := along.cross(Vector3.RIGHT if absf(along.x) < 0.8 else Vector3.BACK).normalized()
		var front := side.cross(along)
		var low := lerpf(thick, thin, float(i) / (path.size() - 1))
		var high := lerpf(thick, thin, float(i + 1) / (path.size() - 1))
		var shade_low := Color(tint, sway * i / (path.size() - 1))
		var shade_high := Color(tint, sway * (i + 1) / (path.size() - 1))
		for turn: int in SIDES:
			var a := side * cos(TAU * turn / SIDES) + front * sin(TAU * turn / SIDES)
			var b := side * cos(TAU * (turn + 1) / SIDES) + front * sin(TAU * (turn + 1) / SIDES)
			_corner(tool, path[i] + a * low, a, shade_low)
			_corner(tool, path[i + 1] + a * high, a, shade_high)
			_corner(tool, path[i] + b * low, b, shade_low)
			_corner(tool, path[i] + b * low, b, shade_low)
			_corner(tool, path[i + 1] + a * high, a, shade_high)
			_corner(tool, path[i + 1] + b * high, b, shade_high)


static func _corner(tool: SurfaceTool, at: Vector3, normal: Vector3, tint: Color) -> void:
	tool.set_color(tint)
	tool.set_normal(normal)
	tool.add_vertex(at)


static func _anywhere(dice: RandomNumberGenerator) -> Vector3:
	var up := dice.randf_range(-1, 1)
	var angle := dice.randf() * TAU
	var out := sqrt(1.0 - up * up)
	return Vector3(cos(angle) * out, up, sin(angle) * out)


static func _green(dice: RandomNumberGenerator, base := Color(0.07, 0.125, 0.05)) -> Color:
	return base.lerp(Color(0.13, 0.2, 0.07), dice.randf() * 0.7).darkened(dice.randf() * 0.25)


## Many small leaves over the surface that `outline` gives for each direction,
## with a dark shape behind them so no light comes through.
static func _clipped(tool: SurfaceTool, dice: RandomNumberGenerator, outline: Callable, count: int) -> void:
	const RINGS := 9
	const SIDES := 14
	var middle: Vector3 = (outline.call(Vector3.UP) + outline.call(Vector3.DOWN)) * 0.5
	var dark := Color(0.025, 0.045, 0.02, 0.0)
	for ring: int in RINGS:
		for side: int in SIDES:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var tilt := PI * (ring + step.y) / RINGS - PI / 2.0
				var angle := TAU * (side + step.x) / SIDES
				var way := Vector3(cos(tilt) * cos(angle), sin(tilt), cos(tilt) * sin(angle))
				if way.length_squared() < 0.0001:
					way = Vector3.UP
				corners.append(middle + (outline.call(way.normalized()) - middle) * 0.93)
			for corner: Vector3 in corners:
				_corner(tool, corner, (corner - middle).normalized(), dark)
	for i: int in count:
		var way := _anywhere(dice)
		var at: Vector3 = outline.call(way)
		var out := (at - middle).normalized()
		var lean := (out * 0.55 + _anywhere(dice) * 0.8).normalized()
		leaf(tool, middle + (at - middle) * dice.randf_range(0.9, 0.98), lean, dice.randf_range(0.045, 0.075), dice.randf_range(0.022, 0.034), 0.2,
				_green(dice), 0.25, 2)


static func _grass(tool: SurfaceTool, dice: RandomNumberGenerator) -> void:
	for i: int in 90:
		var angle := dice.randf() * TAU
		var out := Vector3(cos(angle), 0, sin(angle))
		var tint := Color(0.2, 0.24, 0.1).lerp(Color(0.36, 0.33, 0.18), dice.randf())
		leaf(tool, out * dice.randf() * 0.07, Vector3.UP + out * dice.randf_range(0.05, 0.5), dice.randf_range(0.45, 0.85), 0.011,
				dice.randf_range(0.3, 1.5), tint, 1.6, 5)
	for i: int in 9: # Feathery heads.
		var angle := dice.randf() * TAU
		var out := Vector3(cos(angle), 0, sin(angle)) * dice.randf_range(0.05, 0.22)
		var tall := dice.randf_range(0.8, 1.05)
		var top := out + Vector3.UP * tall
		stalk(tool, [out * 0.2, out * 0.6 + Vector3.UP * tall * 0.5, top], 0.003, 0.002, Color(0.4, 0.36, 0.2), 1.3)
		for feather: int in 14:
			var side := _anywhere(dice)
			var from := top - Vector3.UP * feather * 0.012
			_feather(tool, from, (Vector3.UP * 1.4 + side * Vector3(1, 0.2, 1)).normalized(), 0.05, Color(0.62, 0.54, 0.38))


## A stiff little blade that moves with the tip it sits on.
static func _feather(tool: SurfaceTool, from: Vector3, way: Vector3, length: float, tint: Color) -> void:
	var across := way.cross(Vector3.RIGHT).normalized() * 0.005
	var shade := Color(tint, 1.35)
	for corner: Vector3 in [from - across, from + way * length, from + across]:
		_corner(tool, corner, Vector3.UP, shade)


static func _palm(tool: SurfaceTool, dice: RandomNumberGenerator) -> void:
	var tall := dice.randf_range(0.9, 1.15)
	for trunk: int in 3:
		var angle := TAU * trunk / 3.0 + dice.randf()
		var foot := Vector3(cos(angle), 0, sin(angle)) * 0.06
		var top := foot * 3.2 + Vector3.UP * tall * (1.0 - trunk * 0.22)
		stalk(tool, [foot, foot * 1.6 + Vector3.UP * top.y * 0.5, top], 0.024, 0.014, Color(0.2, 0.19, 0.1), 0.05)
		for frond: int in 7:
			var turn := TAU * frond / 7.0 + dice.randf() * 0.5
			var out := Vector3(cos(turn), 0, sin(turn))
			_frond(tool, top, out + Vector3.UP * dice.randf_range(0.6, 1.9), dice.randf_range(0.75, 1.05), _green(dice, Color(0.08, 0.15, 0.055)))


## An arching rib with a comb of leaflets on both sides.
static func _frond(tool: SurfaceTool, from: Vector3, way: Vector3, length: float, tint: Color) -> void:
	const PAIRS := 17
	var at := from
	var heading := way.normalized()
	var path: Array[Vector3] = [at]
	for i: int in PAIRS:
		at += heading * length / PAIRS
		heading = (heading + Vector3.DOWN * 1.5 / PAIRS).normalized()
		path.append(at)
		if i < 2:
			continue
		var part := float(i) / PAIRS
		var across := heading.cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			leaf(tool, at, heading * 0.7 + across * side + Vector3.UP * 0.25, length * 0.34 * sin(PI * (part * 0.85 + 0.12)), 0.026, 0.9, tint, 0.5, 3)
	stalk(tool, path, 0.007, 0.002, tint.lightened(0.1), 0.1)


static func _orchid(tool: SurfaceTool, dice: RandomNumberGenerator, open := true) -> void:
	for i: int in 5:
		var angle := TAU * i / 5.0 + dice.randf() * 0.4
		leaf(tool, Vector3.ZERO, Vector3(cos(angle), 0.8, sin(angle)), 0.2, 0.055, 1.6, Color(0.07, 0.14, 0.06), 0.02, 5)
	for stem: int in 2:
		var turn := dice.randf_range(-0.5, 0.5) + stem * 2.2
		var out := Vector3(cos(turn), 0, sin(turn))
		var path: Array[Vector3] = []
		for i: int in 9:
			var part := i / 8.0
			path.append(out * 0.26 * part * part + Vector3.UP * (0.46 * sin(part * 1.9)))
		stalk(tool, path, 0.004, 0.002, Color(0.16, 0.2, 0.09), 0.1)
		for i: int in range(4, 9):
			if not open:
				leaf(tool, path[i], (out + Vector3.DOWN).normalized(), 0.018, 0.013, 0.2, Color(0.32, 0.36, 0.2), 0.1, 3)
				continue
			_flower(tool, path[i] + Vector3.DOWN * 0.016, (out + Vector3(dice.randf_range(-0.6, 0.6), -0.1, dice.randf_range(-0.6, 0.6))).normalized(), 0.036 - i * 0.0018)


static func _flower(tool: SurfaceTool, at: Vector3, face: Vector3, size: float) -> void:
	var side := face.cross(Vector3.UP).normalized()
	var up := side.cross(face).normalized()
	for petal: int in 5:
		var angle := TAU * petal / 5.0 + PI / 2.0
		var way := side * cos(angle) + up * sin(angle)
		var across := face.cross(way).normalized() * size * (0.62 if petal % 5 in [1, 4] else 0.42)
		var tip := at + way * size * 1.15 + face * size * 0.15
		var middle := at + way * size * 0.65
		var pale := Color(0.86, 0.8, 0.66, 0.1)
		for corner: Vector3 in [at, middle - across, middle + across, middle - across, tip, middle + across]:
			_corner(tool, corner, face, pale if corner != at else Color(0.5, 0.2, 0.1, 0.1))
	leaf(tool, at + face * 0.002, face + Vector3.DOWN * 0.5, size * 0.7, size * 0.5, 1.0, Color(0.55, 0.2, 0.09), 0.1, 2)


## Broad upright leaves, like an aspidistra.
static func _straps(tool: SurfaceTool, dice: RandomNumberGenerator) -> void:
	for i: int in 26:
		var angle := dice.randf() * TAU
		var out := Vector3(cos(angle), 0, sin(angle))
		leaf(tool, out * dice.randf() * 0.08, Vector3.UP * 1.3 + out * dice.randf_range(0.2, 1.0), dice.randf_range(0.42, 0.72), dice.randf_range(0.06, 0.085), dice.randf_range(0.6, 1.5),
				_green(dice), 0.35, 6)


## The rounded head of a small tree, with its trunk.
static func _crown(tool: SurfaceTool, dice: RandomNumberGenerator) -> void:
	stalk(tool, [Vector3.ZERO, Vector3(0.015, 0.4, 0.01), Vector3(-0.01, 0.8, 0)], 0.032, 0.024, Color(0.17, 0.14, 0.1))
	var middle := Vector3(0, 1.3, 0)
	for branch: int in 9:
		var way := _anywhere(dice)
		way.y = absf(way.y) * 0.9 + 0.1
		var end := middle + way * Vector3(0.42, 0.36, 0.42) - Vector3.UP * 0.16
		stalk(tool, [Vector3(-0.01, 0.78, 0), (Vector3(0, 0.95, 0) + end) * 0.5, end], 0.016, 0.004, Color(0.17, 0.14, 0.1))
	for i: int in 900:
		var way := _anywhere(dice)
		var at := middle + way * Vector3(0.52, 0.45, 0.52) * pow(dice.randf(), 0.28)
		leaf(tool, at, way + _anywhere(dice) * 0.9 + Vector3.UP * 0.2, dice.randf_range(0.08, 0.125), dice.randf_range(0.036, 0.052), 0.7,
				_green(dice, Color(0.065, 0.13, 0.04)), 0.3, 3)


## Stems that spill over the edge of a pot. Dry ones hang straight down, brown.
static func _trail(tool: SurfaceTool, dice: RandomNumberGenerator, dry: bool) -> void:
	for i: int in 16:
		var angle := TAU * i / 16.0 + dice.randf() * 0.4
		var out := Vector3(cos(angle), 0, sin(angle))
		var path: Array[Vector3] = [Vector3.ZERO]
		var at := Vector3.ZERO
		var heading := out + Vector3.UP * (0.3 if dry else dice.randf_range(0.5, 1.6))
		for step: int in dice.randi_range(5, 9):
			at += heading.normalized() * 0.055
			heading += Vector3.DOWN * (0.9 if dry else 0.42) + _anywhere(dice) * 0.18
			if Vector2(at.x, at.z).length() < 0.11: # Past the rim before it falls.
				heading.y = maxf(heading.y, 0.1)
			path.append(at)
			var tint := _green(dice, Color(0.09, 0.16, 0.07))
			if dry:
				tint = Color(0.2, 0.15, 0.07).lerp(Color(0.13, 0.13, 0.06), dice.randf())
			leaf(tool, at, out + _anywhere(dice) * 0.9 + (Vector3.DOWN * 1.4 if dry else Vector3.UP * 0.5), dice.randf_range(0.05, 0.07), 0.028 if dry else 0.05, 0.6, tint, 0.25, 3)
		stalk(tool, path, 0.003, 0.002, Color(0.2, 0.17, 0.09) if dry else Color(0.16, 0.2, 0.09), 0.1)


## A thin stem with a few pairs of leaves.
static func _sprout(tool: SurfaceTool, dice: RandomNumberGenerator) -> void:
	stalk(tool, [Vector3.ZERO, Vector3(0.004, 0.05, 0.002), Vector3(0.0, 0.1, 0.004)], 0.0022, 0.0014, Color(0.18, 0.25, 0.09), 0.2)
	for i: int in 6:
		var angle := i * 2.4
		leaf(tool, Vector3(0.002, 0.045 + i * 0.011, 0.002), Vector3(cos(angle), 0.8, sin(angle)), dice.randf_range(0.03, 0.045), 0.018, 0.9, Color(0.12, 0.22, 0.07), 0.2, 3)


## Round pads that lie on water, and one flower.
static func _lily(tool: SurfaceTool, dice: RandomNumberGenerator) -> void:
	const SIDES := 18
	for pad: int in 4:
		var angle := TAU * pad / 4.0 + dice.randf()
		var middle := Vector3(cos(angle), 0, sin(angle)) * 0.16 * (1.0 if pad > 0 else 0.2) + Vector3.UP * 0.002 * pad
		var radius := dice.randf_range(0.075, 0.11)
		var tint := Color(_green(dice, Color(0.09, 0.17, 0.07)), 0.0)
		for side: int in SIDES - 1: # The missing slice is the notch.
			var a := angle + TAU * side / SIDES
			var b := angle + TAU * (side + 1) / SIDES
			_corner(tool, middle, Vector3.UP, tint.lightened(0.1))
			_corner(tool, middle + Vector3(cos(a), 0.0, sin(a)) * radius, Vector3.UP, tint)
			_corner(tool, middle + Vector3(cos(b), 0.0, sin(b)) * radius, Vector3.UP, tint)
	for petal: int in 12:
		var turn := TAU * petal / 12.0
		var steep := 1.8 if petal % 2 == 0 else 0.8
		leaf(tool, Vector3(0.05, 0.004, 0.02), Vector3(cos(turn), steep, sin(turn)), 0.055, 0.024, -0.6, Color(0.88, 0.82, 0.7), 0.0, 3)
