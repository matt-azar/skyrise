extends RefCounted
## Gathers many painted shapes into one mesh, with their colors on the points.

static var _materials: Dictionary[String, ShaderMaterial] = {}

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


## One material for everything painted, so the black light dims it all at once.
static func material(id := "paint", copy := "") -> ShaderMaterial:
	if not _materials.has(id + copy):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/mall/golf/%s.gdshader" % id)
		_materials[id + copy] = made
	return _materials[id + copy]


## The black light, from 0 to 1.
static func set_power(amount: float) -> void:
	for id: String in _materials:
		if id != "paint always":
			_materials[id].set_shader_parameter(&"power", amount)


func add(mesh: Mesh, at: Transform3D, color: String, glow := 1.0) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tint := Color(color).srgb_to_linear()
	tint.a = glow
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var spin := at.basis.orthonormalized()
	points = at * points
	for i: int in order:
		_points.append(points[i])
		_normals.append(spin * normals[i])
		_colors.append(tint)


func box(size: Vector3, at: Vector3, color: String, glow := 1.0, turn := Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add(mesh, Transform3D(Basis.from_euler(turn * PI / 180.0), at), color, glow)


func rounded(size: Vector3, radius: float, at: Vector3, color: String, glow := 1.0, turn := Vector3.ZERO) -> void:
	add(Blocks.rounded_mesh(size, radius, "plaster"), Transform3D(Basis.from_euler(turn * PI / 180.0), at), color, glow)


func rod(radius: float, height: float, at: Vector3, color: String, glow := 1.0, turn := Vector3.ZERO, sides := 16) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	add(mesh, Transform3D(Basis.from_euler(turn * PI / 180.0), at), color, glow)


func ball(size: Vector3, at: Vector3, color: String, glow := 1.0, sides := 20) -> void:
	add(Shapes.sphere(size, null, sides), Transform3D(Basis.IDENTITY, at), color, glow)


func lathe(outline: Array[Vector2], at: Vector3, color: String, glow := 1.0, sides := 20, turn := Vector3.ZERO) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), null, sides), Transform3D(Basis.from_euler(turn * PI / 180.0), at), color, glow)


func tube(path: Array[Vector3], radius: float, color: String, glow := 1.0, sides := 8) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, null, sides), Transform3D.IDENTITY, color, glow)


func prism(outline: PackedVector2Array, depth: float, at: Vector3, color: String, glow := 1.0, turn := Vector3.ZERO) -> void:
	add(Shapes.prism(outline, depth, null), Transform3D(Basis.from_euler(turn * PI / 180.0), at), color, glow)


func hoop(inner: float, outer: float, at: Vector3, color: String, glow := 1.0, turn := Vector3.ZERO) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 32
	mesh.ring_segments = 8
	add(mesh, Transform3D(Basis.from_euler(turn * PI / 180.0), at), color, glow)


## A globe in stripes, one color for each.
func globe(radius: float, at: Vector3, colors: Array, turn := Vector3.ZERO, sides := 24) -> void:
	for i: int in colors.size():
		var outline: Array[Vector2] = []
		for j: int in 5:
			var angle := PI * (i + j / 4.0) / colors.size() - PI / 2.0
			outline.append(Vector2(maxf(cos(angle), 0.0), sin(angle)) * radius)
		lathe(outline, at, colors[i], 1.0, sides, turn)


static func star(outer: float, inner := 0.45, points := 5) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i: int in points * 2:
		result.append(Vector2.from_angle(PI / 2.0 + PI * i / points) * outer * (1.0 if i % 2 == 0 else inner))
	return result


## Painted shapes, sharp enough to see by.
func quad(corners: Array[Vector3], normal: Vector3, colors: Array[Color]) -> void:
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		_points.append(corners[i])
		_normals.append(normal)
		_colors.append(colors[i])


func commit(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


## A flat sheet with its texture coordinates in meters, seen from the side the
## two edges turn clockwise toward.
static func sheet(corner: Vector3, along: Vector3, up: Vector3, paint: Material, from: Vector2) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var normal := along.cross(up).normalized()
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([corner, corner + up, corner + up + along, corner + along])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([normal, normal, normal, normal])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([from, from + Vector2(0, up.length()), from + Vector2(along.length(), up.length()), from + Vector2(along.length(), 0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	return mesh
