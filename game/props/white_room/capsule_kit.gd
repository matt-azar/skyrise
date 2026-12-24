class_name WhiteRoomCapsuleKit
## Shapes for the capsule and the space suit: many parts drawn as one mesh, and
## skins that curve around the capsule with real openings in them.
##
## Around the capsule, angles are in degrees from its window (+Z) toward its
## hatch (+X).

const COLUMNS := 144
const EDGE := 64

static var _shaders: Dictionary[String, ShaderMaterial] = {}

var _tools: Dictionary[Material, SurfaceTool] = {}


## A material made from one of the capsule's shaders, kept for all who ask.
static func shader(file: String, values: Dictionary = {}) -> ShaderMaterial:
	var key := file + str(values)
	if not _shaders.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/white_room/%s.gdshader" % file) as Shader
		for name: String in values:
			made.set_shader_parameter(name, values[name])
		_shaders[key] = made
	return _shaders[key]


static func around(degrees: float, radius: float, height: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return Vector3(sin(angle) * radius, height, cos(angle) * radius)


## Turned to face outward at that angle, with X along the hull.
static func facing(degrees: float, radius: float, height: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), around(degrees, radius, height))


func add(mesh: Mesh, at := Transform3D.IDENTITY) -> void:
	for i: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null # Surfaces that differ in these can't be joined.
		var plain := SurfaceTool.new()
		plain.create_from_arrays(arrays)
		plain.deindex() # Or parts without an index vanish beside those with one.
		_tool(mesh.surface_get_material(i)).append_from(plain.commit(), 0, at)


func box(size: Vector3, at: Transform3D, material: String, radius := 0.0) -> void:
	add(Blocks.rounded_mesh(size, radius, material) if radius > 0.0 else Blocks.box_mesh(size, material), at)


func ball(size: Vector3, at: Vector3, material: Material, turn := Basis.IDENTITY) -> void:
	add(Shapes.sphere(size, material), Transform3D(turn, at))


func lathe(outline: Array[Vector2], at: Transform3D, material: Material, segments := 32) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), material, segments), at)


func tube(path: Array[Vector3], radius: float, material: Material, sides := 10) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, material, sides))


## A limb or pipe that changes width along its way.
func limb(from: Vector3, to: Vector3, start: float, end: float, material: Material) -> void:
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var outline: Array[Vector2] = []
	var long := from.distance_to(to)
	for i: int in 5: # Round at both ends.
		var a := PI / 2.0 * i / 4.0
		outline.append(Vector2(sin(a) * start, -cos(a) * start * 0.6))
	for i: int in 5:
		var a := PI / 2.0 * i / 4.0
		outline.append(Vector2(cos(a) * end, long + sin(a) * end * 0.6))
	lathe(outline, Transform3D(Basis(side, up, side.cross(up)), from), material, 20)


func finish() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for material: Material in _tools:
		_tools[material].commit(mesh)
	_tools.clear()
	return mesh


# --- Skins ---

## A turned skin, `outline` running upward as [radius, height]. Each opening is
## {"from", "to", "low", "high", "round"}: degrees, meters, and how square.
func skin(outline: Array[Vector2], openings: Array[Dictionary], material: Material, inward := false) -> void:
	var tool := _tool(material)
	var heights: Array[float] = []
	for point: Vector2 in outline:
		heights.append(point.y)
	for opening: Dictionary in openings:
		for level: float in [opening.low, opening.high]:
			if not heights.has(level):
				heights.append(level)
	heights.sort()
	for row: int in heights.size() - 1:
		for column: int in COLUMNS:
			var a := 360.0 * column / COLUMNS - 180.0
			var b := a + 360.0 / COLUMNS
			var middle := Vector2((a + b) / 2.0, (heights[row] + heights[row + 1]) / 2.0)
			var cut := openings.any(func(one: Dictionary) -> bool:
				return middle.x > one.from and middle.x < one.to and middle.y > one.low and middle.y < one.high)
			if not cut:
				_patch(tool, outline, [Vector2(a, heights[row]), Vector2(b, heights[row]), Vector2(b, heights[row + 1]), Vector2(a, heights[row + 1])], inward)
	for opening: Dictionary in openings: # From the square cut to the round one.
		for i: int in EDGE:
			_patch(tool, outline, [_square(opening, i), _square(opening, i + 1), rim(opening, i + 1), rim(opening, i)], inward)


## The lid that fits an opening.
func lid(outline: Array[Vector2], opening: Dictionary, material: Material, inward := false, size := 1.0, origin := Vector3.ZERO) -> void:
	var tool := _tool(material)
	var center := _center(opening)
	for ring: int in 4:
		for i: int in EDGE:
			var near := size * ring / 4.0
			var far := size * (ring + 1) / 4.0
			var a := rim(opening, i)
			var b := rim(opening, i + 1)
			_patch(tool, outline, [center.lerp(a, far), center.lerp(b, far), center.lerp(b, near), center.lerp(a, near)], inward, origin)


## The thickness of a skin around an opening, or around its lid.
func reveal(outer: Array[Vector2], inner: Array[Vector2], opening: Dictionary, material: Material, of_lid := false, size := 1.0, origin := Vector3.ZERO) -> void:
	var tool := _tool(material)
	var center := _center(opening)
	for i: int in EDGE:
		var a := center.lerp(rim(opening, i), size)
		var b := center.lerp(rim(opening, i + 1), size)
		var corners: Array[Vector3] = [on(outer, a), on(outer, b), on(inner, b), on(inner, a)]
		var normal := (on(outer, b) - on(outer, a)).cross(on(inner, a) - on(outer, a)).normalized()
		if (normal.dot(on(outer, center) - corners[0]) > 0.0) == of_lid:
			normal = -normal
		_quad(tool, corners, [normal, normal, normal, normal], normal, origin)


## The path of a frame around an opening.
static func frame(outline: Array[Vector2], opening: Dictionary, size := 1.0, out := 0.0) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in EDGE + 1:
		var at := _center(opening).lerp(rim(opening, i), size)
		path.append(on(outline, at) + around(at.x, out, 0.0))
	return path


static func rim(opening: Dictionary, step: int) -> Vector2:
	var way := Vector2.from_angle(TAU * step / EDGE)
	var power: float = opening.round
	return _center(opening) + way / pow(pow(absf(way.x), power) + pow(absf(way.y), power), 1.0 / power) * _half(opening) * 0.94


static func radius_at(outline: Array[Vector2], height: float) -> float:
	for i: int in outline.size() - 1:
		if height <= outline[i + 1].y:
			return remap(height, outline[i].y, outline[i + 1].y, outline[i].x, outline[i + 1].x)
	return outline[-1].x


static func on(outline: Array[Vector2], at: Vector2) -> Vector3:
	return around(at.x, radius_at(outline, at.y), at.y)


static func _square(opening: Dictionary, step: int) -> Vector2:
	var way := Vector2.from_angle(TAU * step / EDGE)
	return _center(opening) + way / maxf(absf(way.x), absf(way.y)) * _half(opening)


static func _center(opening: Dictionary) -> Vector2:
	return Vector2(opening.from + opening.to, opening.low + opening.high) / 2.0


static func _half(opening: Dictionary) -> Vector2:
	return Vector2(opening.to - opening.from, opening.high - opening.low) / 2.0


static func _normal(outline: Array[Vector2], at: Vector2) -> Vector3:
	var low := at.y - 0.03
	var high := at.y + 0.03
	var lean := Vector2(radius_at(outline, high) - radius_at(outline, low), minf(high, outline[-1].y) - maxf(low, outline[0].y)).normalized()
	return (around(at.x, 1.0, 0.0) * lean.y - Vector3.UP * lean.x).normalized()


func _patch(tool: SurfaceTool, outline: Array[Vector2], places: Array[Vector2], inward: bool, origin := Vector3.ZERO) -> void:
	var corners: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for place: Vector2 in places:
		corners.append(on(outline, place))
		normals.append(_normal(outline, place) * (-1.0 if inward else 1.0))
	_quad(tool, corners, normals, normals[0], origin)


## Wound so that `toward` is its front, whichever way the corners run.
func _quad(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3], toward: Vector3, origin: Vector3) -> void:
	for three: Array in [[0, 1, 2], [0, 2, 3]]:
		var turn := (corners[three[1]] - corners[three[0]]).cross(corners[three[2]] - corners[three[0]])
		if turn.length_squared() < 1e-14:
			continue
		if turn.dot(toward) > 0.0: # Godot's front faces wind clockwise.
			three = [three[0], three[2], three[1]]
		for i: int in three:
			tool.set_normal(normals[i])
			tool.add_vertex(corners[i] - origin)


func _tool(material: Material) -> SurfaceTool:
	if not _tools.has(material):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		made.set_material(material)
		_tools[material] = made
	return _tools[material]
