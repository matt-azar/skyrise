class_name Flora
## Builds plants as single meshes from leaves, stems and petals. One plant is one
## surface with painted vertices, so a whole plant is one draw.
##
##   var sprig := Flora.new(7)            # The same seed always grows the same plant.
##   sprig.stem([Vector3.ZERO, Vector3(0, 0.3, 0)], 0.01, 0.004, Color("4a6a34"))
##   sprig.leaf(Flora.aim(at, heading, 40.0), 0.2, 0.08, 50.0, Color("2f5a30"))
##   part(sprig.mesh(), Vector3.ZERO)

const SHADER := preload("res://game/props/greenhouse/leaf.gdshader")

static var _materials: Dictionary[String, ShaderMaterial] = {}

var random := RandomNumberGenerator.new()

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _init(seed_number := 1) -> void:
	random.seed = seed_number


static func material(gloss := 0.45, glow := 0.0, sway := 1.0) -> ShaderMaterial:
	var key := "%.2f %.2f %.2f" % [gloss, glow, sway]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"gloss", gloss)
		made.set_shader_parameter(&"glow", glow)
		made.set_shader_parameter(&"sway", sway)
		_materials[key] = made
	return _materials[key]


## Where a leaf starts and points: -Z runs along the leaf and +Y is its upper
## side. `heading` is degrees around the plant, `rise` degrees above level.
static func aim(at: Vector3, heading: float, rise := 0.0, roll := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(rise), deg_to_rad(heading), deg_to_rad(roll))), at)


func vary(middle: float, by: float) -> float:
	return middle + random.randf_range(-by, by)


func shade(color: Color, by := 0.08) -> Color:
	return color.lightened(random.randf_range(0.0, by)) if random.randf() < 0.5 else color.darkened(random.randf_range(0.0, by))


## One leaf, petal or blade that bends down by `droop` degrees over its length.
## `profile` is the width at even steps from base to tip, from 0 to 1. `fold`
## raises the edges into a V, in degrees. Returns the point at its tip.
func leaf(start: Transform3D, length: float, width: float, droop: float, color: Color, tip_color := Color(0, 0, 0, 0),
		profile: Array[float] = [0.15, 0.8, 1.0, 0.7, 0.0], fold := 12.0, sway := 1.0) -> Transform3D:
	var tip := tip_color if tip_color.a > 0.0 else color.lightened(0.12)
	var pose := start
	var steps := profile.size() - 1
	var first := _points.size()
	var rise := tan(deg_to_rad(fold))
	var dark := color.darkened(0.12)
	for i: int in steps + 1:
		var part := float(i) / steps
		var half := width * profile[i] / 2.0
		var paint := color.lerp(tip, part)
		paint.a = sway * part * part * clampf(length * 2.0, 0.1, 1.5) / 1.5
		var middle := dark.lerp(tip, part)
		middle.a = paint.a
		for side: int in [-1, 0, 1]:
			_points.append(pose * Vector3(side * half, absf(side) * half * rise, 0))
			_normals.append((pose.basis * Vector3(-side * rise * 0.8, 1, 0)).normalized())
			_colors.append(middle if side == 0 else paint)
		if i < steps:
			pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-droop / steps)), Vector3(0, 0, -length / steps))
	for i: int in steps:
		var row := first + i * 3
		for side: int in 2:
			_quad(row + side, row + side + 3, row + side + 4, row + side + 1)
	return pose


## A round stem along a path, from one thickness to another.
func stem(path: Array[Vector3], thick: float, thin: float, color: Color, sides := 5, sway := 0.0, tip_color := Color(0, 0, 0, 0)) -> void:
	var first := _points.size()
	var tip := tip_color if tip_color.a > 0.0 else color
	var across := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := across.cross(along)
		var part := float(i) / maxf(path.size() - 1, 1)
		var paint := color.lerp(tip, part)
		paint.a = sway * part * part
		for side: int in sides:
			var out := across * cos(TAU * side / sides) + up * sin(TAU * side / sides)
			_points.append(path[i] + out * lerpf(thick, thin, part))
			_normals.append(out)
			_colors.append(paint)
	for i: int in path.size() - 1:
		for side: int in sides:
			var next := (side + 1) % sides
			var row := first + i * sides
			_quad(row + side, row + next, row + sides + next, row + sides + side)


## A frond with leaflets down both sides, for palms and ferns. Fern leaflets are
## short and close; palm leaflets are long and few. Returns the pose at its tip.
func frond(start: Transform3D, length: float, droop: float, pairs: int, leaflet: float, leaflet_width: float,
		color: Color, sweep := 55.0, leaflet_droop := 25.0, rib := 0.006) -> Transform3D:
	var pose := start
	var path: Array[Vector3] = [pose.origin]
	for i: int in pairs:
		pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-droop / pairs)), Vector3(0, 0, -length / pairs))
		path.append(pose.origin)
		var part := float(i + 1) / pairs
		var size := leaflet * sin(PI * clampf(part * 0.86 + 0.12, 0.0, 1.0)) + leaflet * 0.08
		for side: float in [-1.0, 1.0]:
			var turned := pose * Transform3D(Basis(Vector3.UP, side * deg_to_rad(-sweep)) * Basis(Vector3.RIGHT, deg_to_rad(vary(8.0, 6.0))), Vector3.ZERO)
			leaf(turned, size, leaflet_width, leaflet_droop, shade(color), Color(0, 0, 0, 0), [0.6, 1.0, 0.0], 10.0, 0.4 + part)
	stem(path, rib, rib * 0.3, color.darkened(0.15), 4, 0.6)
	return pose


## A ring of petals. `open` runs from 0 for a bud to 1 for wide open.
func flower(at: Transform3D, petals: int, length: float, width: float, open: float, color: Color, heart := Color("e8c050")) -> void:
	for i: int in petals:
		var turn := Basis(Vector3.UP, TAU * i / petals + random.randf_range(-0.06, 0.06))
		var lean := Basis(Vector3.RIGHT, deg_to_rad(lerpf(84.0, 14.0, open)))
		leaf(at * Transform3D(turn * lean, Vector3.ZERO), length, width, lerpf(-14.0, 34.0, open), shade(color, 0.05), color.lightened(0.18), [0.35, 0.85, 1.0, 0.0], 16.0, 0.4)
	blob(at.origin + at.basis.y * length * 0.05, Vector3.ONE * length * 0.16, heart)


## A small rounded lump: a bud, fruit, pebble or a clump of moss.
func blob(at: Vector3, radii: Vector3, color: Color, rings := 4, sides := 6, sway := 0.0) -> void:
	var first := _points.size()
	for i: int in rings + 1:
		var angle := PI * i / rings - PI / 2.0
		for side: int in sides:
			var way := Vector3(cos(angle) * cos(TAU * side / sides), sin(angle), cos(angle) * sin(TAU * side / sides))
			_points.append(at + way * radii)
			_normals.append((way / radii).normalized())
			var paint := color.darkened(0.25 * (1.0 - float(i) / rings))
			paint.a = sway
			_colors.append(paint)
	for i: int in rings:
		for side: int in sides:
			var next := (side + 1) % sides
			var row := first + i * sides
			_quad(row + side, row + next, row + sides + next, row + sides + side)


## The finished plant. Pass a material from `Flora.material` to change its shine.
func mesh(paint: Material = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var made := ArrayMesh.new()
	if _points.is_empty():
		return made
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint if paint != null else material())
	return made


## How many triangles so far. Keep a common plant under about 3,000.
func triangles() -> int:
	return floori(_indices.size() / 3.0)


func _quad(a: int, b: int, c: int, d: int) -> void:
	_indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
