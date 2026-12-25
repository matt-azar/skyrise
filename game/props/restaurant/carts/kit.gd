class_name RestCartsKit
## What the trolleys share: things cut from the solid, food paint, fire and sauce.

const FOLDER := "res://game/props/restaurant/carts/"
const SILVER := "#c9c8c2 r0.22 m0.95"
const GILT := "#b08a45 r0.34 m0.85"
const COPPER := "#b8663c r0.28 m0.85"
const CHINA := "#efeadd r0.22"
const GLASS := "#dcebe4 r0.05 a0.28"
const FROST := "#e8f2ec r0.06 a0.09"
const WOOD := "rest_wood_loose"
const DARK := "#2a1a12 r0.4"
const STEEL := "#b9bcbb r0.18 m0.9"

## What each kind of food is painted with. See food.gdshader. Colors are written as words.
const FOODS: Dictionary[String, Dictionary] = {
	"roast": {"base": "a85a22", "other": "7a3410", "spot": "4a1c08", "grain": 22.0, "blots": 0.4, "blot_grain": 46.0, "shine": 0.85, "bumps": 0.3},
	"carcass": {"base": "8a3a24", "other": "b9785a", "spot": "4a1410", "grain": 60.0, "blots": 0.5, "blot_grain": 80.0, "shine": 0.5, "bumps": 0.6},
	"rosy": {"base": "b8524a", "other": "9a3c38", "spot": "7a2a28", "grain": 90.0, "blots": 0.25, "blot_grain": 160.0, "shine": 0.55, "bumps": 0.1},
	"skin": {"base": "8a4216", "other": "5e260a", "spot": "35130a", "grain": 80.0, "blots": 0.4, "blot_grain": 120.0, "shine": 0.8, "bumps": 0.2},
	"crepe": {"base": "ecc985", "other": "dba655", "spot": "a4622a", "grain": 40.0, "blots": 0.52, "blot_grain": 85.0, "shine": 0.35, "bumps": 0.1},
	"orange": {"base": "ea8018", "other": "e06c0e", "spot": "c65a08", "grain": 30.0, "blots": 0.35, "blot_grain": 420.0, "shine": 0.55, "bumps": 0.25},
	"sugar": {"base": "f6f2ea", "other": "e6e0d4", "spot": "ffffff", "grain": 400.0, "blots": 0.4, "blot_grain": 600.0, "shine": 0.3, "bumps": 0.6},
	"butter": {"base": "f3dd86", "other": "eed16c", "spot": "fbeeb0", "grain": 25.0, "blots": 0.2, "blot_grain": 50.0, "shine": 0.5, "bumps": 0.05},
	"bread": {"base": "c88a42", "other": "a4632a", "spot": "ecd3a0", "grain": 40.0, "blots": 0.42, "blot_grain": 60.0, "shine": 0.15, "bumps": 0.7},
	"crumb": {"base": "f0dfba", "other": "e3cd9c", "spot": "caa96a", "grain": 90.0, "holes": 0.7, "hole_grain": 160.0, "shine": 0.05, "bumps": 0.7},
	"sponge": {"base": "4c2817", "other": "5e3520", "spot": "2c140b", "grain": 160.0, "holes": 0.6, "hole_grain": 260.0, "layer_every": 0.0245, "layer_wide": 0.0038, "shine": 0.1, "bumps": 0.5},
	"icing": {"base": "2a130b", "other": "32180e", "spot": "1c0a05", "grain": 12.0, "shine": 0.7, "bumps": 0.02},
	"pastry": {"base": "d9a052", "other": "bd7a34", "spot": "8e5220", "grain": 50.0, "blots": 0.4, "blot_grain": 70.0, "shine": 0.3, "bumps": 0.5},
	"meringue": {"base": "faf6ea", "other": "f1e6cc", "spot": "e2c48e", "grain": 24.0, "blots": 0.3, "blot_grain": 22.0, "shine": 0.25, "bumps": 0.25},
	"custard": {"base": "f2dc94", "other": "edd382", "spot": "3a2a18", "grain": 14.0, "blots": 0.2, "blot_grain": 520.0, "shine": 0.9, "bumps": 0.02},
	"potato": {"base": "e6b75c", "other": "d2953a", "spot": "b0702a", "grain": 50.0, "blots": 0.35, "blot_grain": 60.0, "shine": 0.4, "bumps": 0.2},
}

static var _foods: Dictionary[String, ShaderMaterial] = {}
static var _meshes: Dictionary[String, Mesh] = {}


## A food's paint, or one given as a dictionary in the same form, kept under a name.
static func food(id: String, given: Dictionary = {}) -> ShaderMaterial:
	if not _foods.has(id):
		var made := ShaderMaterial.new()
		made.shader = load(FOLDER + "food.gdshader") as Shader
		var values := given if not given.is_empty() else FOODS[id]
		for key: String in values:
			made.set_shader_parameter(key, Color(String(values[key])) if values[key] is String else values[key])
		_foods[id] = made
	return _foods[id]


static func cached(key: String, maker: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = maker.call() as Mesh
	return _meshes[key]


## Joins meshes into one, with a surface for each material: [[mesh, Vector3 or Transform3D], ...].
static func gather(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in parts:
		var mesh := piece[0] as Mesh
		var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
		for surface: int in mesh.get_surface_count():
			var paint := mesh.surface_get_material(surface)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
				tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[paint].set_material(paint)
			# Shapes differ in what they store, so keep only what all of them have.
			var arrays := Shapes.arrays_of(mesh, surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			tools[paint].append_from(LooseMesh.of(arrays), 0, place)
	var joined := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(joined)
	return joined


static func turned(outline: Array[Vector2], paint: Material, sides := 24) -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array(outline), paint, sides)


static func orb(size: Vector3, paint: Material, sides := 16) -> ArrayMesh:
	return Shapes.sphere(size, paint, sides)


## A place with a turn, in degrees.
static func set_at(at: Vector3, degrees := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * PI / 180.0) * Basis.from_scale(scale), at)


## A smooth path through some points.
static func bend(points: Array[Vector3], steps := 5) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in points.size() - 1:
		for j: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(j) / steps))
	path.append(points[points.size() - 1])
	return path


## Part of something turned, such as a cheese with a wedge gone, from one angle to another in
## degrees, where 0 is +Z. `outline` runs from the middle of the bottom up the outside to the
## middle of the top. `skin` is its rind and `inside` what the knife shows. With `square`,
## the thing has four sides.
static func cut(outline: PackedVector2Array, from: float, to: float, skin: Material, inside: Material, square := false) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var steps := maxi(ceili((to - from) / (9.0 if not square else 7.5)), 1)
	for i: int in outline.size() - 1:
		var along := outline[i + 1] - outline[i]
		if along.length_squared() < 0.0000001:
			continue
		var out := Vector2(along.y, -along.x).normalized()
		for j: int in steps:
			var a := deg_to_rad(lerpf(from, to, float(j) / steps))
			var b := deg_to_rad(lerpf(from, to, float(j + 1) / steps))
			var corners: Array[Vector3] = [_spun(outline[i], a, square), _spun(outline[i], b, square), _spun(outline[i + 1], b, square), _spun(outline[i + 1], a, square)]
			var ways: Array[Vector3] = [_spun(out, a, false), _spun(out, b, false)]
			if square:
				var side := deg_to_rad(floorf(rad_to_deg((a + b) / 2.0) / 90.0) * 90.0 + 45.0)
				ways = [_spun(out, side, false), _spun(out, side, false)]
			Shapes._add(points, normals, corners[0], corners[1], corners[2], ways[0], ways[1], ways[1])
			Shapes._add(points, normals, corners[0], corners[2], corners[3], ways[0], ways[1], ways[0])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Shapes._surface(points, normals))
	mesh.surface_set_material(0, skin)
	if to - from < 359.9:
		points = PackedVector3Array()
		normals = PackedVector3Array()
		var triangles := Geometry2D.triangulate_polygon(outline)
		for end: float in [from, to]:
			var angle := deg_to_rad(end)
			var way := Vector3(cos(angle), 0, -sin(angle)) * (-1.0 if end == from else 1.0)
			for i: int in range(0, triangles.size(), 3):
				Shapes._add(points, normals, _spun(outline[triangles[i]], angle, square), _spun(outline[triangles[i + 1]], angle, square), _spun(outline[triangles[i + 2]], angle, square), way, way, way)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Shapes._surface(points, normals))
		mesh.surface_set_material(1, inside)
	return mesh


static func _spun(point: Vector2, angle: float, square: bool) -> Vector3:
	var far := point.x
	if square:
		far *= cos(PI / 4.0) / cos(fposmod(angle, PI / 2.0) - PI / 4.0)
	return Vector3(sin(angle) * far, point.y, cos(angle) * far)


## A ring of fire, `radius` at its foot and `top` at its tips. Its `strength`, `spread` and
## `turned` can be set with `heat`.
static func flame(radius: float, top: float, tall: float, tongues := 5.0, warmth := 0.25) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = load(FOLDER + "flame.gdshader") as Shader
	paint.set_shader_parameter(&"tall", tall)
	paint.set_shader_parameter(&"tongues", tongues)
	paint.set_shader_parameter(&"warmth", warmth)
	paint.set_shader_parameter(&"seed", radius * 90.0)
	var outline: Array[Vector2] = []
	for i: int in 7:
		outline.append(Vector2(lerpf(radius, top, pow(i / 6.0, 1.4)), tall * i / 6.0))
	var node := MeshInstance3D.new()
	node.mesh = turned(outline, paint, 28)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return node


static func heat(node: MeshInstance3D, key: StringName, value: float) -> void:
	((node.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial).set_shader_parameter(key, value)


## A sheet of steam that rises from `at`, or smoke with another tint.
static func steam(parent: Node3D, at: Vector3, wide := 0.2, tall := 0.3, strength := 0.5, tint := Color("f5eddd")) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = load(FOLDER + "steam.gdshader") as Shader
	paint.set_shader_parameter(&"tint", tint)
	paint.set_shader_parameter(&"strength", strength)
	paint.render_priority = 2
	var sheet := QuadMesh.new()
	sheet.size = Vector2(wide, tall)
	sheet.center_offset = Vector3(0, tall / 2.0, 0)
	sheet.material = paint
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.position = at
	node.custom_aabb = AABB(Vector3(-wide, 0, -wide), Vector3(wide * 2.0, tall, wide * 2.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	parent.add_child(node)
	return node


## The surface of a sauce, `radius` across the middle, facing up.
static func sauce(radius: float) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = load(FOLDER + "sauce.gdshader") as Shader
	paint.set_shader_parameter(&"radius", radius)
	var node := MeshInstance3D.new()
	node.mesh = turned([Vector2(radius, 0.0), Vector2(0, 0.0005)], paint, 32)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## A sprig of green: cress, or mint.
static func sprig(leaves := 7, reach := 0.02) -> Mesh:
	var parts: Array = []
	for i: int in leaves:
		var way := i * 2.4
		var far := reach * (0.35 + 0.65 * float(i) / leaves)
		var at := Vector3(cos(way) * far, 0.004 + 0.012 * (1.0 - float(i) / leaves), sin(way) * far)
		parts.append([orb(Vector3(0.012, 0.0025, 0.009), Blocks.material("#3f7a2c r0.5" if i % 2 == 0 else "#56923a r0.5"), 6), set_at(at, Vector3(18, i * 97, 14))])
	return gather(parts)
