class_name MuseumInsects
## Builds pinned butterflies, moths and beetles for the Hall of Small Things.
## The wings are cells of one picture, listed in data/museum_small_wings.json.

const SPECIES := "res://data/museum_small_wings.json"
const WINGS := "res://art/textures/museum_small_wings.webp"
const COLUMNS := 8
const ROWS := 4
const WING_STEPS := 3

static var _species: Array = []
static var _wing_material: StandardMaterial3D
static var _body_material: StandardMaterial3D
static var _shell_material: ShaderMaterial
static var _beetle: ArrayMesh


static func species() -> Array:
	if _species.is_empty():
		_species = Building.read_json(SPECIES).species
	return _species


static func wing_material() -> StandardMaterial3D:
	if _wing_material == null:
		_wing_material = StandardMaterial3D.new()
		_wing_material.albedo_texture = load(WINGS) as Texture2D
		_wing_material.vertex_color_use_as_albedo = true
		_wing_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_wing_material.alpha_scissor_threshold = 0.45
		_wing_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_wing_material.roughness = 0.5
		_wing_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _wing_material


static func body_material() -> StandardMaterial3D:
	if _body_material == null:
		_body_material = StandardMaterial3D.new()
		_body_material.vertex_color_use_as_albedo = true
		_body_material.vertex_color_is_srgb = true
		_body_material.roughness = 0.75
	return _body_material


static func shell_material() -> ShaderMaterial:
	if _shell_material == null:
		_shell_material = ShaderMaterial.new()
		_shell_material.shader = load("res://game/props/museum/small/shell.gdshader") as Shader
	return _shell_material


static func pen(material: Material) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	return tool


## Adds one butterfly lying in the XY plane, head up and facing +Z. `half` is
## the length of one forewing in meters. `lift` is how far the wings are raised.
static func add_butterfly(wings: SurfaceTool, bodies: SurfaceTool, kind: int, place: Transform3D, half: float,
		lift := 0.22, shade := 1.0) -> void:
	var one: Dictionary = species()[kind]
	add_wing(wings, kind, place, half, lift, shade, 1.0)
	add_wing(wings, kind, place, half, lift, shade, -1.0)
	var fur := Color(String(one.body)) * shade
	fur.a = 1.0
	var is_long := String(one.latin).contains("Acherontia") or String(one.latin).contains("Deilephila")
	var thick := half * (0.1 if is_long else 0.065)
	add_blob(bodies, place * Transform3D(Basis.IDENTITY, Vector3(0, half * 0.03, thick * 0.4)), Vector3(thick * 1.15, half * 0.28, thick * 1.2), fur)
	add_blob(bodies, place * Transform3D(Basis.IDENTITY, Vector3(0, -half * (0.38 if is_long else 0.28), thick * 0.2)),
			Vector3(thick * 0.85, half * (0.64 if is_long else 0.46), thick * 0.85), fur.darkened(0.25))
	add_blob(bodies, place * Transform3D(Basis.IDENTITY, Vector3(0, half * 0.19, thick * 0.4)), Vector3.ONE * thick * 0.75, fur.darkened(0.4))
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * thick * 0.2, half * 0.2, thick * 0.4)
		add_line(bodies, place * from, place * (from + Vector3(side * half * 0.2, half * 0.36, half * 0.02)), half * 0.006, Color("1a1512"))


static func add_wing(tool: SurfaceTool, kind: int, place: Transform3D, half: float, lift: float, shade: float, side: float) -> void:
	var one: Dictionary = species()[kind]
	var width: float = float(one.width) * half
	var root: float = float(one.root)
	var cell := Vector2(1.0 / COLUMNS, 1.0 / ROWS)
	var corner := Vector2(kind % COLUMNS, kind / COLUMNS) * cell
	var tint := Color(shade, shade, shade)
	for step: int in WING_STEPS:
		var points: Array[Vector3] = []
		var spots: Array[Vector2] = []
		for along: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var u := float(step + along.x) / WING_STEPS
			var out := u * width
			var rise := sin(lift) * out * (1.0 - 0.3 * u)
			points.append(place * Vector3(side * out * cos(lift), (root - along.y) * width, rise))
			spots.append(corner + Vector2(clampf(u, 0.008, 0.996), clampf(along.y, 0.004, 0.996)) * cell)
		var normal := (points[1] - points[0]).cross(points[3] - points[0]).normalized() * -side
		for i: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
			tool.set_normal(normal)
			tool.set_color(tint)
			tool.set_uv(spots[i])
			tool.add_vertex(points[i])


## An egg shape of `size` at a place, in one color.
static func add_blob(tool: SurfaceTool, place: Transform3D, size: Vector3, tint: Color, around := 8, up := 5) -> void:
	for i: int in up:
		for j: int in around:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * (j + corner.x) / around
				var b := PI * (i + corner.y) / up - PI / 2.0
				var way := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
				points.append(place * (way * size * 0.5))
				normals.append((place.basis * (way / size)).normalized())
			for k: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(normals[k])
				tool.set_color(tint)
				tool.add_vertex(points[k])


## A thin three-sided stick, for legs, feelers and pins.
static func add_line(tool: SurfaceTool, from: Vector3, to: Vector3, radius: float, tint: Color) -> void:
	var along := (to - from).normalized()
	var across := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := along.cross(across)
	for i: int in 3:
		var a := across * cos(TAU * i / 3.0) + other * sin(TAU * i / 3.0)
		var b := across * cos(TAU * (i + 1) / 3.0) + other * sin(TAU * (i + 1) / 3.0)
		var points: Array[Vector3] = [from + a * radius, from + b * radius, to + b * radius, to + a * radius]
		for k: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal((a + b).normalized())
			tool.set_color(tint)
			tool.add_vertex(points[k])


## A beetle one meter long with its back up and its head toward -Z. White parts
## take the color of each copy.
static func beetle_mesh() -> ArrayMesh:
	if _beetle != null:
		return _beetle
	var tool := pen(shell_material())
	var shell := Color.WHITE
	var dark := Color(0.04, 0.04, 0.045)
	for side: float in [-1.0, 1.0]: # Two wing cases that meet in a seam.
		add_blob(tool, Transform3D(Basis(Vector3.UP, side * -0.05), Vector3(side * 0.115, 0.14, 0.17)), Vector3(0.265, 0.25, 0.66), shell, 14, 9)
	add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.14, -0.2)), Vector3(0.38, 0.2, 0.24), shell, 14, 7)
	add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, -0.36)), Vector3(0.2, 0.13, 0.16), shell, 10, 5)
	add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0.05)), Vector3(0.4, 0.14, 0.8), dark, 10, 5)
	for side: float in [-1.0, 1.0]:
		add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(side * 0.085, 0.13, -0.38)), Vector3.ONE * 0.045, dark, 6, 4)
		add_line(tool, Vector3(side * 0.05, 0.12, -0.42), Vector3(side * 0.2, 0.15, -0.58), 0.009, dark)
		add_line(tool, Vector3(side * 0.2, 0.15, -0.58), Vector3(side * 0.34, 0.1, -0.56), 0.012, dark)
		for leg: int in 3:
			var hip := Vector3(side * 0.13, 0.08, [-0.2, 0.0, 0.16][leg])
			var knee := Vector3(side * 0.31, 0.15, [-0.32, 0.02, 0.32][leg])
			var foot := Vector3(side * 0.4, 0.0, [-0.46, 0.1, 0.5][leg])
			add_line(tool, hip, knee, 0.02, dark)
			add_line(tool, knee, foot, 0.012, dark)
	_beetle = tool.commit()
	return _beetle
