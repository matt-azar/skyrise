class_name MoonLivingKit
## Shapes and small helpers the galley and the bunks share.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const Pieces := preload("res://game/props/mall/pieces.gd")
const PICTURES := "res://art/textures/moon_living/"
const G := 1.62
const CREW: Array[String] = ["BRANDYWINE", "CALLOWAY", "POKORNY", "SORRELL", "ACHTERBERG", "LAMB", "IVY"]

static var _shell: ArrayMesh
static var _plane: ArrayMesh
static var _pieces: Dictionary[String, Mesh] = {}
static var _cloths: Dictionary[String, StandardMaterial3D] = {}


## One sculpted part of the files in art/models/moon_living, such as piece("parts_galley", "tap").
static func piece(file: String, node: String) -> Mesh:
	var key := file + " " + node
	if not _pieces.has(key):
		var whole := (load("res://art/models/moon_living/%s.glb" % file) as PackedScene).instantiate()
		for found: Node in whole.find_children("*", "MeshInstance3D", true, false):
			_pieces[file + " " + found.name] = (found as MeshInstance3D).mesh
		whole.free()
	if not _pieces.has(key):
		push_error("No part called %s in moon_living/%s" % [node, file])
	return _pieces.get(key)


## Woven cloth in a color, seen from both sides, for curtains.
static func drape(color: String) -> StandardMaterial3D:
	var key := "drape " + color
	if not _cloths.has(key):
		var made := SuburbKit.dyed(color).duplicate() as StandardMaterial3D
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		made.vertex_color_use_as_albedo = false
		_cloths[key] = made
	return _cloths[key]


## A curtain gathered in deep pleats, hanging from y 0 and reaching along +X. `lean` pulls its foot in.
static func curtain(wide: float, high: float, pleats: float, deep: float, cloth: Material) -> ArrayMesh:
	return sheet(func(u: float, v: float) -> Vector3:
		var turn := u * TAU * pleats
		var fall := 0.55 + 0.45 * smoothstep(0.0, 0.25, v)
		var fold := (sin(turn + 0.5 * sin(v * 2.4 + u * 9.0)) + 0.22 * sin(turn * 2.0 + v * 3.0)) * deep * fall
		return Vector3(u * wide + 0.35 * deep * sin(turn * 2.0), -v * high + 0.004 * sin(turn * 1.5), fold), roundi(pleats * 10.0), 8, cloth)


## A sealed pouch lying flat: flat at its edges, `thick` each way at the middle, and a little creased.
static func pillow(wide: float, long: float, thick: float, crease: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0
	for side: float in [1.0, -1.0]:
		first = add_sheet(tool, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var z := v * 2.0 - 1.0
			var full := pow(maxf(1.0 - x * x, 0.0), 0.5) * pow(maxf(1.0 - z * z, 0.0), 0.45)
			var folds := (sin(x * 9.0 + z * 4.0) + sin(z * 13.0 - x * 6.0)) * crease * full
			return Vector3(x * side * wide / 2.0 * (1.0 - 0.05 * (1.0 - z * z)), side * (full * thick + folds), z * long / 2.0), 12, 14, first)
	tool.generate_normals()
	tool.set_material(material)
	return tool.commit()


## Paint seen from both sides, for thin things.
static func thin(color: String, roughness := 0.8) -> StandardMaterial3D:
	var key := "%s %.2f" % [color, roughness]
	if not _cloths.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(color)
		made.roughness = roughness
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloths[key] = made
	return _cloths[key]


## A lettuce's paint: the model's own shading and pale ribs, dyed, and seen from both sides.
static func leaf(color: String) -> StandardMaterial3D:
	var key := "leaf " + color
	if not _cloths.has(key):
		var made := lettuce().surface_get_material(0).duplicate() as StandardMaterial3D
		made.albedo_color = Color(color).lightened(0.12)
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloths[key] = made
	return _cloths[key]


## One part of a model, with the paint that is meant for dyeing in `color`.
static func dyed(model: String, node: String, color: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = node
	made.mesh = Pieces.of(model, node)
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for i: int in made.mesh.get_surface_count():
		var paint := made.mesh.surface_get_material(i) as StandardMaterial3D
		if absf(paint.roughness - TintedModel.SHELL) < 0.002:
			made.set_surface_override_material(i, TintedModel.painted(paint, color))
	return made


static func picture(id: String) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(PICTURES + id + ".jpg") as Texture2D
	made.roughness = 0.75
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


static func shape_of(id: String) -> float:
	var texture := load(PICTURES + id + ".jpg") as Texture2D
	return float(texture.get_height()) / texture.get_width()


## A sheet of points, `rows` by `columns`, with smooth normals.
static func sheet(at: Callable, columns: int, rows: int, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_sheet(tool, at, columns, rows, 0)
	tool.generate_normals()
	tool.set_material(material)
	return tool.commit()


static func add_sheet(tool: SurfaceTool, at: Callable, columns: int, rows: int, first: int) -> int:
	for row: int in rows + 1:
		for column: int in columns + 1:
			tool.set_uv(Vector2(float(column) / columns, float(row) / rows))
			tool.add_vertex(at.call(float(column) / columns, float(row) / rows) as Vector3)
	for row: int in rows:
		for column: int in columns:
			var a := first + row * (columns + 1) + column
			for i: int in [a, a + 1, a + columns + 1, a + 1, a + columns + 2, a + columns + 1]:
				tool.add_index(i)
	return first + (rows + 1) * (columns + 1)


## The molded shell of a pedestal chair, open toward +Z. Its origin is under the middle of the seat.
static func shell() -> ArrayMesh:
	if _shell == null:
		_shell = sheet(func(around: float, out: float) -> Vector3:
			var turn := around * TAU
			var front := 0.5 + 0.5 * cos(turn) # 1 at the knees, 0 at the back.
			var rim := lerpf(0.4, 0.035, smoothstep(0.12, 0.88, front))
			var wide := minf(out / 0.62, 1.0)
			var rise := maxf(out - 0.5, 0.0) / 0.5
			var reach := wide * (1.0 + 0.16 * rise)
			return Vector3(sin(turn) * 0.265 * reach, 0.05 * wide * wide + rim * pow(rise, 1.35), cos(turn) * 0.25 * reach), 28, 10, null)
	return _shell


## A head of lettuce, 20 cm across.
static func lettuce() -> Mesh:
	return Pieces.of("moon_lettuce", "moon_lettuce")


## A paper plane, nose toward -Z.
static func plane() -> ArrayMesh:
	if _plane == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nose := Vector3(0, 0, -0.15)
		var tail := Vector3(0, 0, 0.13)
		var keel := Vector3(0, -0.045, 0.11)
		for side: float in [-1.0, 1.0]:
			var tip := Vector3(side * 0.095, 0.022, 0.13)
			var root := Vector3(side * 0.008, 0.004, 0.13)
			for point: Vector3 in [nose, root, tip, nose, keel, root]:
				tool.add_vertex(point)
			tool.add_vertex(nose)
			tool.add_vertex(tip)
			tool.add_vertex(root + Vector3(side * 0.03, 0.004, 0))
		tool.add_vertex(nose)
		tool.add_vertex(keel)
		tool.add_vertex(tail)
		tool.generate_normals()
		tool.set_material(thin("#ece8da", 0.9))
		_plane = tool.commit()
	return _plane


## Something that can be used now, or passed through by the player's aim.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## A door, tray or lid that eases to an angle.
static func swing(node: Node3D, axis: String, to: float, seconds := 0.6) -> void:
	node.create_tween().tween_property(node, "rotation:" + axis, to, seconds).set_trans(Tween.TRANS_SINE)
