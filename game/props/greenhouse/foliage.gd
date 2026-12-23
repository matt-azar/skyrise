class_name GreenhouseFoliage
extends Flora
## Grows the finer plants: Flora with broad curved leaves, veins and patterns
## drawn by the shader, ribbed cactus, pitchers and small flowers.
##
##   var plant := GreenhouseFoliage.new(3)
##   plant.pattern(GreenhouseFoliage.VEINED, 9)       # For the leaves that follow.
##   plant.broad(Flora.aim(at, heading, 30.0), 0.3, 0.14, 50.0, Color("3f6e38"))
##   part(plant.finish(0.5), Vector3.ZERO)

const WHOLE := preload("res://game/props/greenhouse/plant.gdshader")
const CUT := preload("res://game/props/greenhouse/plant_cut.gdshader")
const NONE := Color(0, 0, 0, 0)

## Patterns, as numbered in plant_shared.gdshaderinc. Those from MONSTERA to
## LOBED cut the leaf's outline, so the plant has to be finished with `cut`.
const PLAIN := 0
const VEINED := 1
const LONG_VEINS := 2
const CALATHEA := 3
const SILVER_SPOTS := 4
const CREAM_EDGE := 5
const FRECKLED := 6
const BANDED := 7
const CROTON := 8
const NET := 9
const MONSTERA := 10
const FERN := 11
const FINE_FERN := 12
const FLORET := 13
const FAN := 14
const TORN := 15
const TOOTHED := 16
const LOBED := 17
const ROUGH := 18
const STRIPED := 19
const MARBLED := 20
const FLECKED := 21
const WEATHERED := 22

const OVAL: Array[float] = [0.06, 0.62, 0.94, 1.0, 0.86, 0.5, 0.0]
const STRAP: Array[float] = [0.7, 0.9, 1.0, 1.0, 0.92, 0.7, 0.0]
const HEART: Array[float] = [0.86, 1.0, 0.92, 0.72, 0.44, 0.16, 0.0]
const SPOON: Array[float] = [0.3, 0.45, 0.72, 0.96, 1.0, 0.78, 0.0]
const PETAL: Array[float] = [0.3, 0.8, 1.0, 0.9, 0.55, 0.0]

static var _paints: Dictionary[String, ShaderMaterial] = {}

## How far the foot of the next leaf moves in a draft, so it stays on its stalk.
var drift := 0.0

## Grows everything with about half the triangles, for beds. Patterns stay as fine.
var lite := false

var _uvs := PackedVector2Array()
var _marks := PackedVector2Array()
var _style := 0
var _fine := 0.0


static func paint(gloss := 0.45, cut := false, glow := 0.0) -> ShaderMaterial:
	var key := "%.2f %s %.2f" % [gloss, cut, glow]
	if not _paints.has(key):
		var made := ShaderMaterial.new()
		made.shader = CUT if cut else WHOLE
		made.set_shader_parameter(&"gloss", gloss)
		made.set_shader_parameter(&"glow", glow)
		_paints[key] = made
	return _paints[key]


## Sets the pattern of the leaves that follow. `fine` is how many veins, spots or
## leaflets they have.
func pattern(style := PLAIN, fine := 0.0) -> void:
	_style = style
	_fine = fine


## Flora's leaf, with a pattern.
func leaf(start: Transform3D, length: float, width: float, droop: float, color: Color, tip_color := NONE,
		profile: Array[float] = [0.15, 0.8, 1.0, 0.7, 0.0], fold := 12.0, sway := 1.0) -> Transform3D:
	return broad(start, length, width, droop, color, profile, profile.size() - 1, 1, fold, 0.0, 0.0, tip_color, sway)


## A leaf with a curved surface. `profile` is its width along the way, smoothed
## over `rows` steps, with `halves` steps from the middle to each edge. `cup`
## raises the edges, in degrees, `wave` ruffles them, and `lobe` lets the foot
## reach back past the stalk, as in a heart. The last two are shares of its length.
func broad(start: Transform3D, length: float, width: float, droop: float, color: Color, profile: Array[float] = OVAL,
		rows := 6, halves := 2, cup := 10.0, lobe := 0.0, wave := 0.0, tip_color := NONE, sway := 1.0) -> Transform3D:
	var tip := tip_color if tip_color.a > 0.0 else color.lightened(0.08)
	var pose := start
	if lite:
		rows = maxi(ceili(rows * 0.6), mini(rows, 3))
		halves = 1
	var first := _points.size()
	var across := halves * 2 + 1
	var phase := random.randf() * TAU
	var rise := tan(deg_to_rad(cup))
	var ups: Array[Vector3] = []
	for row: int in rows + 1:
		var part := float(row) / rows
		var half := width * _along(profile, part) / 2.0
		var paint_here := color.lerp(tip, part)
		paint_here.a = drift + sway * part * part * clampf(length * 2.0, 0.1, 1.5) / 1.5
		for column: int in across:
			var side := float(column - halves) / halves
			var off := absf(side)
			var lift := off * half * rise + wave * length * off * off * sin(part * 15.0 + phase + (1.9 if side < 0.0 else 0.0))
			var back := lobe * length * pow(off, 1.4) * pow(1.0 - part, 3.0)
			_points.append(pose * Vector3(side * half, lift, back))
			_colors.append(paint_here)
			_uvs.append(Vector2(side, part))
			_marks.append(Vector2(_style, _fine))
			ups.append(pose.basis.y)
		if row < rows:
			pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-droop / rows)), Vector3(0, 0, -length / rows))
	for row: int in rows + 1:
		for column: int in across:
			var here := row * across + column
			var right := _points[first + here + (1 if column < across - 1 else 0)] - _points[first + here - (1 if column > 0 else 0)]
			var ahead := _points[first + here + (across if row < rows else 0)] - _points[first + here - (across if row > 0 else 0)]
			var normal := right.cross(ahead)
			_normals.append(normal.normalized() if normal.length_squared() > 1e-14 else ups[here])
	for row: int in rows:
		for column: int in halves * 2:
			var here := first + row * across + column
			_quad(here, here + across, here + across + 1, here + 1)
	return pose


## A flat narrow blade, for grass and for plants with very many leaves.
func ribbon(start: Transform3D, length: float, width: float, droop: float, color: Color, rows := 3, tip_color := NONE, sway := 1.0) -> Transform3D:
	var tip := tip_color if tip_color.a > 0.0 else color.lightened(0.12)
	var pose := start
	var first := _points.size()
	for row: int in rows + 1:
		var part := float(row) / rows
		var half := width * (1.0 - part * part) / 2.0
		var paint_here := color.lerp(tip, part)
		paint_here.a = drift + sway * part * part * clampf(length * 2.0, 0.1, 1.5) / 1.5
		for side: float in [-1.0, 1.0]:
			_put(pose * Vector3(side * half, 0, 0), (pose.basis.y + pose.basis.x * side * 0.35).normalized(), paint_here, Vector2(side, part))
			if row == rows:
				break
		if row < rows:
			pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-droop / rows)), Vector3(0, 0, -length / rows))
	for row: int in rows:
		var here := first + row * 2
		if row < rows - 1:
			_quad(here, here + 2, here + 3, here + 1)
		else:
			_indices.append_array(PackedInt32Array([here, here + 2, here + 1]))
	return pose


## A stalk that leaves `at` and bends over by `droop`. Returns the pose at its
## end, to put a leaf or flower on.
func stalk(at: Vector3, heading: float, rise: float, length: float, droop: float, thick: float, thin: float, color: Color,
		steps := 4, sides := 4, tip_color := NONE) -> Transform3D:
	var pose := Flora.aim(at, heading, rise)
	var path: Array[Vector3] = [at]
	if lite:
		steps = ceili(steps / 2.0)
	for i: int in steps:
		pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-droop / steps)), Vector3(0, 0, -length / steps))
		path.append(pose.origin)
	stem(path, thick, thin, color, sides, drift, tip_color)
	return pose


## A hollow or solid body around a path with its own thickness at each step, for
## pitchers, bells and buds. Its pattern runs once around it.
func pipe(path: Array[Vector3], radii: Array[float], color: Color, tip_color := NONE, sides := 8) -> void:
	var tip := tip_color if tip_color.a > 0.0 else color
	var first := _points.size()
	if lite:
		sides = maxi(ceili(sides * 0.6), 4)
	var across := Vector3.ZERO
	var last := path.size() - 1
	for i: int in path.size():
		var along := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along)
		var span := path[mini(i + 1, last)].distance_to(path[maxi(i - 1, 0)])
		var slope := (radii[maxi(i - 1, 0)] - radii[mini(i + 1, last)]) / maxf(span, 0.0001)
		var part := float(i) / last
		var paint_here := color.lerp(tip, part)
		paint_here.a = drift
		for side: int in sides + 1:
			var way := across * cos(TAU * side / sides) + up * sin(TAU * side / sides)
			_put(path[i] + way * radii[i], (way + along * slope).normalized(), paint_here, Vector2(2.0 * side / sides - 1.0, part))
	for i: int in last:
		for side: int in sides:
			var here := first + i * (sides + 1) + side
			_quad(here, here + 1, here + sides + 2, here + sides + 1)


## A small rounded lump. See Flora.blob.
func blob(at: Vector3, radii: Vector3, color: Color, rings := 4, sides := 6, _sway := 0.0) -> void:
	if lite:
		rings = maxi(ceili(rings * 0.6), 2)
		sides = maxi(ceili(sides * 0.7), 4)
	var first := _points.size()
	for i: int in rings + 1:
		var angle := PI * i / rings - PI / 2.0
		for side: int in sides + 1:
			var way := Vector3(cos(angle) * cos(TAU * side / sides), sin(angle), cos(angle) * sin(TAU * side / sides))
			var paint_here := color.darkened(0.25 * (1.0 - float(i) / rings))
			paint_here.a = drift
			var over := Vector2(2.0 * side / sides - 1.0, float(i) / rings)
			_put(at + way * radii, (way / radii).normalized(), paint_here, over)
	for i: int in rings:
		for side: int in sides:
			var here := first + i * (sides + 1) + side
			_quad(here, here + 1, here + sides + 2, here + sides + 1)


## A small open flower, cut out of a square with its middle a little sunk. It
## faces along the pose's +Y.
func floret(at: Transform3D, radius: float, color: Color, petals := 4, sunk := 0.25) -> void:
	var first := _points.size()
	var paint_here := color
	paint_here.a = drift
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_points.append(at * Vector3(corner.x * radius, 0, corner.y * radius))
		_normals.append((at.basis * Vector3(corner.x * -sunk, 1, corner.y * -sunk)).normalized())
		_uvs.append(corner)
	_points.append(at * Vector3(0, -sunk * radius, 0))
	_normals.append(at.basis.y.normalized())
	_uvs.append(Vector2.ZERO)
	for i: int in 5:
		_colors.append(paint_here)
		_marks.append(Vector2(FLORET, petals))
	for i: int in 4:
		_indices.append_array(PackedInt32Array([first + 4, first + i, first + (i + 1) % 4]))


## One sharp triangle: a spine, a thorn or a tuft of moss.
func spine(at: Vector3, tip: Vector3, thick: float, color: Color, tip_color := NONE) -> void:
	if lite and random.randf() < 0.45:
		return
	var along := (tip - at).normalized()
	var across := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized() * thick / 2.0
	var normal := across.cross(along).normalized()
	if normal.y < 0.0:
		normal = -normal
	var first := _points.size()
	var foot := color
	foot.a = drift
	var end := tip_color if tip_color.a > 0.0 else color
	end.a = drift
	_put(at - across, normal, foot, Vector2.ZERO, false)
	_put(at + across, normal, foot, Vector2.ZERO, false)
	_put(tip, normal, end, Vector2.ZERO, false)
	var up := (_points[first + 1] - _points[first]).cross(_points[first + 2] - _points[first]).dot(normal) > 0.0
	_indices.append_array(PackedInt32Array([first, first + 2, first + 1] if up else [first, first + 1, first + 2]))


## A cactus body: an outline of [radius, height] points spun with `ribs` folds as
## deep as `depth`, a share of the radius. Tufts of `spines` stand on each rib,
## `gap` meters apart. `smooth` gives each rib four sides instead of two.
func ribbed(at: Transform3D, outline: Array[Vector2], ribs: int, depth: float, color: Color, crest: Color,
		spines := 5, spine_length := 0.02, gap := 0.03, spine_color := Color("e8dcc0"), smooth := true) -> void:
	var first := _points.size()
	var step := 1 if smooth and not lite else 2
	var sides := ribs * 4 / step
	var last := outline.size() - 1
	for i: int in outline.size():
		var before := outline[maxi(i - 1, 0)]
		var after := outline[mini(i + 1, last)]
		var slope := (after - before).normalized()
		for side: int in sides + 1:
			var angle := TAU * side / sides
			var fold: float = [0.0, 0.62, 1.0, 0.62][side * step % 4]
			var way := Vector3(sin(angle), 0, cos(angle))
			var beside := Vector3(cos(angle), 0, -sin(angle))
			var lean: float = [0.0, 1.0, 0.0, -1.0][side * step % 4]
			var radius := outline[i].x * (1.0 - depth * fold)
			var paint_here := crest.lerp(color.darkened(0.25 * fold), minf(fold * 1.5, 1.0))
			paint_here.a = drift
			_put(at * (way * radius + Vector3.UP * outline[i].y),
					(at.basis * (way * slope.y + Vector3.UP * -slope.x + beside * lean * minf(depth * 3.0, 1.0))).normalized(),
					paint_here, Vector2(angle, outline[i].y), false)
	for i: int in last:
		for side: int in sides:
			var here := first + i * (sides + 1) + side
			_quad(here, here + sides + 1, here + sides + 2, here + 1)
	if spines <= 0:
		return
	for rib: int in ribs:
		var angle := TAU * rib / ribs
		var way := Vector3(sin(angle), 0, cos(angle))
		var beside := Vector3(cos(angle), 0, -sin(angle))
		var since := gap * random.randf()
		for i: int in last:
			var rise := outline[i + 1] - outline[i]
			var out := (way * rise.y - Vector3.UP * rise.x).normalized()
			var up := (way * rise.x + Vector3.UP * rise.y).normalized()
			while since < rise.length():
				var spot := outline[i] + rise * since / rise.length()
				var foot := way * spot.x + Vector3.UP * spot.y
				for spike: int in spines:
					var turn := TAU * spike / spines + random.randf_range(-0.3, 0.3)
					var lie := 0.45 if spike > 0 else 1.6
					var point := out * lie + (beside * cos(turn) + up * sin(turn)) * (0.9 if spike > 0 else 0.1)
					spine(at * foot, at * (foot + point.normalized() * vary(spine_length, spine_length * 0.25)), spine_length * 0.09, spine_color, spine_color.darkened(0.2))
				since += gap
			since -= rise.length()


## Adds the triangles of another mesh in one paint, with the pattern set now.
func take(made: Mesh, at: Transform3D, color: Color) -> void:
	var arrays := made.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var first := _points.size()
	_points.append_array(at * points)
	_normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var paint_here := color
	paint_here.a = drift
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(paint_here)
	_colors.append_array(colors)
	var marks := PackedVector2Array()
	marks.resize(points.size())
	_uvs.append_array(marks)
	marks.fill(Vector2(_style, _fine))
	_marks.append_array(marks)
	if arrays[Mesh.ARRAY_INDEX] == null:
		for i: int in points.size():
			_indices.append(first + i)
	else:
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			_indices.append(first + i)


## Adds a finished plant, paint, patterns and all, so that many draw as one.
func graft(plant: ArrayMesh, at: Transform3D) -> void:
	var arrays := plant.surface_get_arrays(0)
	var first := _points.size()
	_points.append_array(at * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	_normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	_colors.append_array(arrays[Mesh.ARRAY_COLOR] as PackedColorArray)
	_uvs.append_array(arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
	_marks.append_array(arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)
	for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		_indices.append(first + i)


## A dressed stone: a block with its edges taken off.
func block(at: Transform3D, size: Vector3, bevel: float, color: Color) -> void:
	var half := size / 2.0
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = side
			var one := (axis + 1) % 3
			var two := (axis + 2) % 3
			var flat: Array[Vector3] = []
			var edge: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var point := out * half[axis]
				point[one] = corner.x * (half[one] - bevel)
				point[two] = corner.y * (half[two] - bevel)
				flat.append(point)
				var low := out * (half[axis] - bevel)
				low[one] = corner.x * half[one]
				low[two] = corner.y * half[two]
				edge.append(low)
			_face(at, flat, out, color)
			for i: int in 4:
				if (one if i % 2 == 1 else two) < axis:
					continue # The face on the other side of this edge makes it.
				var next := (i + 1) % 4
				var way := out
				way[one if i % 2 == 1 else two] = 1.0 if i == 1 or i == 2 else -1.0
				_face(at, [flat[i], flat[next], edge[next], edge[i]], way.normalized(), color)


func _face(at: Transform3D, corners: Array[Vector3], normal: Vector3, color: Color) -> void:
	var first := _points.size()
	var paint_here := color
	paint_here.a = drift
	for corner: Vector3 in corners:
		_put(at * corner, (at.basis * normal).normalized(), paint_here, Vector2.ZERO)
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		_quad(first, first + 3, first + 2, first + 1)
	else:
		_quad(first, first + 1, first + 2, first + 3)


## Ground on a grid over a rectangle. `height` and `color` get the place as
## Vector2(x, z).
func ground(size: Vector2, step: float, height: Callable, color: Callable) -> void:
	var columns := maxi(roundi(size.x / step), 2)
	var rows := maxi(roundi(size.y / step), 2)
	var first := _points.size()
	for row: int in rows + 1:
		for column: int in columns + 1:
			var at := Vector2((float(column) / columns - 0.5) * size.x, (float(row) / rows - 0.5) * size.y)
			var slope_x: float = height.call(at + Vector2(0.03, 0)) - height.call(at - Vector2(0.03, 0))
			var slope_z: float = height.call(at + Vector2(0, 0.03)) - height.call(at - Vector2(0, 0.03))
			var paint_here: Color = color.call(at)
			paint_here.a = 0.0
			_put(Vector3(at.x, height.call(at), at.y), Vector3(-slope_x, 0.06, -slope_z).normalized(), paint_here, Vector2.ZERO)
	for row: int in rows:
		for column: int in columns:
			var here := first + row * (columns + 1) + column
			_quad(here, here + 1, here + columns + 2, here + columns + 1)


## The finished plant. `cut` is for patterns that cut the leaf's outline.
func finish(gloss := 0.45, cut := false, size := 1.0, glow := 0.0) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	_settle()
	arrays[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO) * _points if size != 1.0 else _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _marks
	arrays[Mesh.ARRAY_INDEX] = _indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint(gloss, cut, glow))
	return made


func stem(path: Array[Vector3], thick: float, thin: float, color: Color, sides := 5, sway := 0.0, tip_color := NONE) -> void:
	super(path, thick, thin, color, 3 if lite else sides, sway, tip_color)
	_settle()


## Fills in the pattern of points that Flora made, which have none.
func _settle() -> void:
	while _uvs.size() < _points.size():
		_uvs.append(Vector2.ZERO)
		_marks.append(Vector2.ZERO)


func _put(at: Vector3, normal: Vector3, color: Color, over: Vector2, patterned := true) -> void:
	_points.append(at)
	_normals.append(normal)
	_colors.append(color)
	_uvs.append(over)
	_marks.append(Vector2(_style, _fine) if patterned else Vector2.ZERO)


## A profile's width at `part` of the way, smoothed. The ends stay exact.
func _along(profile: Array[float], part: float) -> float:
	var last := profile.size() - 1
	var at := part * last
	var i := mini(int(at), last - 1)
	return maxf(cubic_interpolate(profile[i], profile[i + 1], profile[maxi(i - 1, 0)], profile[mini(i + 2, last)], at - i), 0.0)
