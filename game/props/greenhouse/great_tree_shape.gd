class_name GreatTreeShape
## Grows the great tree of the conservatory: one mesh of wood, and where its
## leaves and flowers go. It always grows the same tree, and only once.
##
## Boughs keep out of the walkways at 4 m and 8 m: see `blocked`.

const HEIGHT := 10.6
const HOLLOW := Vector2(0.32, 1.36) ## Angle from +Z toward +X, and height.
const HEART := Vector3(0.0, 5.32, 0.3) ## Angle, foot of the heart, size.
const PAINT := Color("a08a70")
const TEXTURE := "greenhouse_bark"
## Angle in degrees, reach at the ground, height, half width in radians.
const BUTTRESSES: Array[Vector4] = [
	Vector4(-27, 2.0, 2.3, 0.15), Vector4(60, 2.15, 2.8, 0.14), Vector4(101, 1.55, 1.7, 0.16), Vector4(146, 2.1, 2.5, 0.15),
	Vector4(196, 1.7, 1.9, 0.17), Vector4(238, 2.15, 2.9, 0.14), Vector4(290, 1.75, 2.0, 0.16),
]
## Angle in degrees, height on the trunk, how far it reaches, thickness, and
## which of the courses below it follows.
const BOUGHS: Array[Array] = [
	[41.0, 2.75, 5.4, 0.33, 0], [133.0, 2.95, 5.6, 0.36, 0], [222.0, 2.8, 5.5, 0.34, 0], [312.0, 3.05, 5.3, 0.3, 0], [156.0, 3.2, 4.7, 0.18, 0],
	[72.0, 5.1, 5.3, 0.26, 1], [118.0, 5.35, 5.0, 0.2, 1], [205.0, 5.15, 5.4, 0.27, 1], [262.0, 5.3, 5.1, 0.22, 1], [310.0, 5.6, 4.6, 0.16, 1],
	[50.0, 6.75, 5.2, 0.18, 2], [128.0, 6.85, 5.4, 0.19, 2], [231.0, 6.7, 5.3, 0.19, 2], [305.0, 6.9, 5.1, 0.17, 2],
	[15.0, 9.05, 4.4, 0.13, 3], [95.0, 9.2, 4.7, 0.14, 3], [170.0, 9.0, 4.5, 0.14, 3], [247.0, 9.25, 4.7, 0.13, 3], [330.0, 9.15, 4.3, 0.12, 3],
	[55.0, 10.3, 2.6, 0.15, 4], [160.0, 10.35, 2.8, 0.14, 4], [280.0, 10.4, 2.7, 0.15, 4],
]
## [distance from the trunk's middle, height]: under a walkway and up beside it,
## or steeply up and out above one.
const COURSES: Array[Array] = [
	[Vector2(1.1, 3.22), Vector2(2.0, 3.32), Vector2(3.0, 3.4), Vector2(3.7, 3.95), Vector2(4.6, 4.75), Vector2(5.6, 5.3)],
	[Vector2(0.75, 5.75), Vector2(1.15, 6.4), Vector2(2.0, 6.75), Vector2(3.2, 6.8), Vector2(4.4, 6.95), Vector2(5.6, 6.85)],
	[Vector2(1.1, 7.15), Vector2(2.0, 7.35), Vector2(3.0, 7.4), Vector2(3.7, 7.95), Vector2(4.6, 8.8), Vector2(5.6, 9.5)],
	[Vector2(0.7, 9.7), Vector2(1.15, 10.3), Vector2(2.0, 10.65), Vector2(3.2, 10.75), Vector2(4.4, 10.8), Vector2(5.6, 10.7)],
	[Vector2(0.6, 10.75), Vector2(1.3, 11.0), Vector2(2.1, 11.1), Vector2(3.0, 11.15)],
]

static var _grown: GreatTreeShape

var wood: ArrayMesh
var wood_triangles := 0
## The thin ends of each bough's branches, which only show up close.
var twigs: Array[ArrayMesh] = []
## One list of places for each bough.
var leaves: Array[Array] = []
var flowers: Array[Transform3D] = []

var _bark := Bark.new(59)
var _twigs: Bark
var _random := RandomNumberGenerator.new()


static func grown() -> GreatTreeShape:
	if _grown == null:
		_grown = GreatTreeShape.new()
		_grown._grow()
	return _grown


## True where people walk: the rings and bridges at 4 m and 8 m, with `margin`.
static func blocked(at: Vector3, margin := 0.0) -> bool:
	var out := Vector2(at.x, at.z).length()
	for level: float in [4.0, 8.0]:
		if at.y < level - 0.3 - margin or at.y > level + 2.05 + margin:
			continue
		if out > 1.35 - margin and out < 3.0 + margin:
			return true
		if out >= 3.0 and minf(absf(at.x), absf(at.z)) < 0.9 + margin:
			return true
	return at.y < 2.2 + margin and out > 1.2 or at.y > 11.7 - margin


## The skin of the trunk. `angle` runs from +Z toward +X.
static func skin(angle: float, height: float) -> Vector3:
	return _middle(height) + Vector3(sin(angle), 0, cos(angle)) * _radius(angle, height)


## The trunk leans a little one way, then the other.
static func _middle(height: float) -> Vector3:
	var high := smoothstep(1.0, 5.0, height)
	return Vector3(sin(height * 0.62 - 1.0) * 0.1 * high, height, cos(height * 0.5 - 0.4) * 0.07 * high)


static func _radius(angle: float, height: float) -> float:
	var column := lerpf(0.72, 0.6, smoothstep(0.0, 4.5, height))
	column = lerpf(column, 0.44, smoothstep(4.5, 9.0, height))
	column = lerpf(column, 0.2, smoothstep(9.0, HEIGHT, height)) * sqrt(1.0 - pow(clampf(1.0 + (height - HEIGHT) / 0.2, 0.0, 1.0), 2.0))
	# Old columns of wood wind slowly around it.
	var wound := angle + height * 0.2
	var fluted := 0.07 * cos(wound * 5.0) + 0.045 * cos(wound * 8.0 + 1.3 + height * 0.3) + 0.02 * sin(wound * 3.0 - height * 1.1)
	column *= 1.0 + fluted * 1.5
	# It swells below where a course of boughs leaves.
	for swell: float in [2.95, 5.2, 6.8, 9.1]:
		column += 0.07 * exp(-pow((height - swell) / 0.45, 2.0))
	for root: Vector4 in BUTTRESSES:
		var rise := clampf(height / root.z, 0.0, 1.0)
		if rise >= 1.0:
			continue
		var away := absf(wrapf(angle - deg_to_rad(root.x) - 0.1 * sin(height * 2.0), -PI, PI))
		var reach := (root.y - 0.72) * (0.8 * pow(1.0 - rise, 3.2) + 0.2 * exp(-height * 9.0))
		var wide := root.w * lerpf(1.0, 2.6, sqrt(rise))
		column += reach * exp(-pow(away / wide, 2.0)) + 0.1 * (1.0 - rise) * exp(-pow(away / (wide * 2.4), 2.0))
	return column


func _grow() -> void:
	_random.seed = 1959
	_grow_trunk()
	_grow_hollow()
	_grow_roots()
	for bough: Array in BOUGHS:
		leaves.append([])
		_twigs = Bark.new(twigs.size())
		_grow_bough(deg_to_rad(bough[0]), bough[1], bough[2], bough[3], COURSES[bough[4]])
		twigs.append(_twigs.mesh(Bark.material(TEXTURE, PAINT, 0.3, HEART)))
	wood = _bark.mesh(Bark.material(TEXTURE, PAINT, 0.3, HEART))
	wood_triangles = _bark.triangles()
	_bark = null


func _grow_trunk() -> void:
	# Many sides where the roots are thin, fewer above.
	_trunk_part(0.0, 3.0, 25, 120, 1.5)
	_trunk_part(2.97, HEIGHT, 30, 40, 1.0)


func _trunk_part(from: float, to: float, steps: int, sides: int, crowd: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var paints: Array[PackedColorArray] = []
	var along: Array[float] = []
	for i: int in steps + 1:
		var height := lerpf(from, to, pow(float(i) / steps, crowd))
		var row := PackedVector3Array()
		var colors := PackedColorArray()
		for side: int in sides + 1:
			var angle := -TAU * (side % sides) / sides
			var point := skin(angle, height)
			var grain := _bark.lumps.get_noise_3dv(point * 2.3)
			point += Vector3(sin(angle), 0, cos(angle)) * grain * 0.035
			row.append(point)
			# Folds between the columns are darker, and moss climbs from the ground.
			var out := Vector2(point.x, point.z).length()
			var fold := out - (skin(angle + 0.16, height).length_squared() - height * height) ** 0.5 / 2.0 \
					- (skin(angle - 0.16, height).length_squared() - height * height) ** 0.5 / 2.0
			var paint := Color.WHITE.darkened(clampf(0.12 - fold * 5.0, 0.0, 0.5))
			paint = paint.lerp(Color(0.88, 0.8, 0.68, 1), clampf(0.5 + _bark.lumps.get_noise_3dv(point * 0.7) * 1.4, 0.0, 1.0))
			paint = paint.darkened(0.35 * exp(-height * 7.0))
			paint.a = clampf(0.55 * exp(-height * 0.9) + 0.16 + 0.25 * _bark.lumps.get_noise_3dv(point * 0.9 + Vector3.ONE * 9.0) \
					+ 0.12 * cos(angle - 2.6), 0.0, 1.0)
			colors.append(paint)
		rows.append(row)
		paints.append(colors)
		along.append(height / Bark.TILE)
	_bark.grid(rows, paints, along, 4.0, func(at: Vector3) -> bool:
		var from_hollow := Vector2(wrapf(atan2(at.x, at.z) - HOLLOW.x, -PI, PI) * 0.75 / 0.8, at.y - HOLLOW.y)
		return at.y > 2.0 or from_hollow.length() > 0.17)


## A hand-size opening with a thick healed lip, where a bough once was.
func _grow_hollow() -> void:
	var rings: Array[Vector2] = [ # Size, and height above the bark.
		Vector2(0.31, -0.03), Vector2(0.25, 0.012), Vector2(0.2, 0.05), Vector2(0.155, 0.07), Vector2(0.12, 0.055),
		Vector2(0.098, 0.01), Vector2(0.092, -0.06), Vector2(0.1, -0.16), Vector2(0.09, -0.26), Vector2(0.004, -0.3),
	]
	var out := Vector3(sin(HOLLOW.x), 0, cos(HOLLOW.x))
	var rows: Array[PackedVector3Array] = []
	var paints: Array[PackedColorArray] = []
	var along: Array[float] = []
	for i: int in range(rings.size() - 1, -1, -1):
		var row := PackedVector3Array()
		var colors := PackedColorArray()
		for side: int in 25:
			var turn := TAU * (side % 24) / 24.0
			var size := rings[i].x * (1.0 + (0.22 * _bark.lumps.get_noise_2d(turn * 1.3, 4.0) if i < 2 else 0.0) + 0.1 * sin(turn * 2.0 + 0.8) + 0.05 * sin(turn * 3.0))
			var angle := HOLLOW.x + cos(turn) * size * 0.8 / 0.75
			var height := HOLLOW.y + sin(turn) * size * 1.12
			var flat := skin(HOLLOW.x, HOLLOW.y) + Vector3(cos(HOLLOW.x), 0, -sin(HOLLOW.x)) * cos(turn) * size * 0.8 + Vector3.UP * (height - HOLLOW.y)
			row.append(skin(angle, height).lerp(flat, clampf(float(i) / 5.0, 0.0, 1.0)) + out * rings[i].y)
			var dark: float = clampf(inverse_lerp(4.0, 7.0, i), 0.0, 0.97) + [0.5, 0.18, 0.0][mini(i, 2)]
			colors.append(Color(1, 0.93, 0.82, 0.12).darkened(dark))
			colors[-1].a = 0.15
		rows.append(row)
		paints.append(colors)
		along.append(rings[i].x * 0.9)
	_bark.grid(rows, paints, along, 1.0)


## Roots that leave the buttresses and dive into the soil.
func _grow_roots() -> void:
	for i: int in 13:
		var angle := TAU * i / 13.0 + _random.randf_range(-0.15, 0.15)
		var reach := _random.randf_range(1.5, 2.12)
		var start := _random.randf_range(0.5, 0.62)
		var path: Array[Vector3] = []
		var thickness: Array[float] = []
		var bend := _random.randf_range(-0.35, 0.35)
		for step: int in 9:
			var part := step / 8.0
			var away := lerpf(start, reach, part)
			var turned := angle + bend * part * part + 0.09 * sin(part * 7.0 + i)
			var height := lerpf(0.24, -0.1, part ** 0.8) + 0.045 * sin(part * 9.0 + i * 2.0) * (1.0 - part)
			path.append(Vector3(sin(turned) * away, height, cos(turned) * away))
			thickness.append(lerpf(0.17, 0.04, part) * (0.75 + 0.05 * (i % 5)))
		_bark.limb(path, thickness, 8, Color(0.8, 0.76, 0.68, 0.34))


func _grow_bough(angle: float, height: float, reach: float, thick: float, course: Array) -> void:
	var way := Vector3(sin(angle), 0, cos(angle))
	var inside := 0.2 if height > 10.0 else 1.0 # The topmost fork from the end of the trunk.
	var points: Array[Vector3] = [_middle(height - 0.55) + way * 0.16 * inside, _middle(height - 0.1) + way * 0.36 * inside]
	var bend := _random.randf_range(-0.12, 0.12)
	for place: Vector2 in course:
		if place.x > reach:
			break
		var part := place.x / 5.6
		var turned := angle + bend * part + 0.05 * sin(place.x * 2.1 + angle * 3.0)
		points.append(Vector3(sin(turned) * place.x, place.y + 0.09 * sin(place.x * 2.7 + angle * 5.0), cos(turned) * place.x))
	var steps := 3 if height < 6.0 else 2
	var path := _curve(points, steps)
	var thickness: Array[float] = []
	for i: int in path.size():
		var part := float(i) / (path.size() - 1)
		thickness.append(thick * (lerpf(1.0, 0.2, part ** 0.8) + 0.55 * exp(-pow((part - 0.12) / 0.1, 2.0))) * (0.6 if i == 0 else 1.0))
	_bark.limb(path, thickness, 9 if thick > 0.15 else 7, Color(0.95, 0.9, 0.82, 0.32))
	# Branches leave it to one side and then the other.
	var side := 1.0 if _random.randf() < 0.5 else -1.0
	var i := ceili(path.size() * (0.3 if height > 9.0 else 0.42))
	while i < path.size() - 1:
		var ahead := (path[i + 1] - path[i - 1]).normalized()
		var part := float(i) / path.size()
		var spread := ahead.rotated(Vector3.UP, side * _random.randf_range(0.6, 1.15))
		_grow_branch(path[i], spread, lerpf(1.75, 0.9, part) * _random.randf_range(0.8, 1.1), thickness[i] * 0.55, 2)
		side = -side
		i += steps - 1
	_grow_branch(path[-1], (path[-1] - path[-3]).normalized(), 0.8, thickness[-1], 2)


## A branch that splits into twigs with leaves at their ends.
func _grow_branch(from: Vector3, way: Vector3, length: float, thick: float, splits: int) -> void:
	var path: Array[Vector3] = [from]
	var thickness: Array[float] = [thick]
	var steps := 3 if splits == 2 else 2
	# Boughs above a walkway let their outer branches hang between the walkways.
	var hangs := Vector2(from.x, from.z).length() > 3.3 and (from.y > 6.0 and from.y < 7.4 or from.y > 10.0)
	var heading := (way * Vector3(1, 0.5, 1) + Vector3.DOWN * (_random.randf_range(0.0, 0.75) if hangs else 0.0)).normalized()
	for step: int in steps:
		heading = (heading + Vector3(_random.randf_range(-0.22, 0.22), _random.randf_range(-0.06, 0.24), _random.randf_range(-0.22, 0.22))).normalized()
		var next := path[-1] + heading * length / steps
		if blocked(next, 0.42) or Vector2(next.x, next.z).length() > 5.9:
			break
		path.append(next)
		thickness.append(maxf(lerpf(thick, 0.008, float(step + 1) / steps), 0.007))
	if path.size() < 2:
		if splits == 2: # No room, so nothing but a leafy shoot.
			_leaf_out(from, (way + Vector3.UP * 0.5).normalized(), true)
		return
	(_bark if splits == 2 else _twigs).limb(path, thickness, 4 if splits == 2 else 3, Color(0.8, 0.78, 0.7, 0.2), 0.05)
	if splits == 1:
		_leaf_out(path[-1], heading, true)
		if _random.randf() < 0.55:
			_leaf_out(path[1], heading, false)
		return
	for i: int in range(1, path.size()):
		var turn := 1.0 if i % 2 == 0 else -1.0
		_grow_branch(path[i], heading.rotated(Vector3.UP, turn * _random.randf_range(0.6, 1.2)), length * _random.randf_range(0.35, 0.55), thickness[i] * 0.7, 1)
	_leaf_out(path[-1], heading, true)
	_leaf_out(path[mini(2, path.size() - 1)], heading, false)


func _leaf_out(at: Vector3, way: Vector3, tip: bool) -> void:
	var out := way if tip else way.rotated(Vector3.UP, _random.randf_range(-1.2, 1.2))
	var size := _random.randf_range(1.1, 1.55)
	if blocked(at + out * 0.25, 0.36):
		return
	var turned := Basis.looking_at(out, Vector3.UP) * Basis(Vector3.BACK, _random.randf_range(-0.5, 0.5))
	(leaves[-1] as Array).append(Transform3D(turned.scaled(Vector3.ONE * size), at))
	if tip and at.y > 8.3 and _random.randf() < 0.11 or tip and at.y > 4.2 and _random.randf() < 0.03:
		flowers.append(Transform3D(Basis.looking_at(out, Vector3.UP) * Basis(Vector3.RIGHT, -0.9), at + out * 0.2 + Vector3.UP * 0.05))


## A smooth path through some points.
static func _curve(points: Array[Vector3], steps: int) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in points.size() - 1:
		for step: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(step) / steps))
	path.append(points[-1])
	return path
