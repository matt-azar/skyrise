class_name MoonLivingKit
## Shapes and small helpers the galley and the bunks share.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const PICTURES := "res://art/textures/moon_living/"
const G := 1.62
const CREW: Array[String] = ["BRANDYWINE", "CALLOWAY", "POKORNY", "SORRELL", "ACHTERBERG", "LAMB", "IVY"]

static var _shell: ArrayMesh
static var _leaves: ArrayMesh
static var _plane: ArrayMesh
static var _cloths: Dictionary[String, StandardMaterial3D] = {}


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


## A head of lettuce, 20 cm across, whose parts all come from one mesh.
static func lettuce() -> ArrayMesh:
	if _leaves == null:
		var dice := RandomNumberGenerator.new()
		dice.seed = 8
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var first := 0
		for i: int in 17:
			var ring := i / 17.0 # The outer leaves come first.
			var turn := i * 2.399
			var length := lerpf(0.115, 0.05, ring) * dice.randf_range(0.9, 1.1)
			var lean := lerpf(1.05, 0.12, ring)
			var phase := dice.randf() * TAU
			first = add_sheet(tool, func(u: float, v: float) -> Vector3:
				var side := u * 2.0 - 1.0
				var width := length * 0.62 * sin(PI * pow(v, 0.72) * 0.93 + 0.12)
				var bend := lean * (0.35 + 0.9 * v)
				var ruffle := sin(side * 7.0 + phase) * 0.009 * v * absf(side) + sin(side * 13.0 + phase * 2.0) * 0.004 * v
				var up := cos(bend) * length * v + ruffle + side * side * 0.02 * v
				var out := sin(bend) * length * v + 0.006
				return Vector3(side * width, up, out).rotated(Vector3.UP, turn), 9, 6, first)
		tool.generate_normals()
		_leaves = tool.commit()
	return _leaves


## A slice of a round cake with its point at the origin, opening toward +Z: icing, then sponge.
static func wedge(radius: float, height: float, angle: float, icing: String) -> ArrayMesh:
	var made := ArrayMesh.new()
	for cut: bool in [false, true]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		tool.set_material(Blocks.material("#e8c878 r0.95" if cut else icing + " r0.55"))
		var top := Vector3(0, height, 0)
		var steps := 6
		if cut:
			for side: float in [-1.0, 1.0]:
				var edge := Vector3(sin(side * angle / 2.0) * radius, 0, cos(angle / 2.0) * radius)
				var corners: Array[Vector3] = [Vector3.ZERO, edge, edge + top, Vector3.ZERO, edge + top, top]
				if side > 0.0:
					corners.reverse()
				for corner: Vector3 in corners:
					tool.add_vertex(corner)
		else:
			for i: int in steps:
				var from := -angle / 2.0 + angle * i / steps
				var to := from + angle / steps
				var a := Vector3(sin(from), 0, cos(from)) * radius
				var b := Vector3(sin(to), 0, cos(to)) * radius
				for corner: Vector3 in [top, b + top, a + top, a, a + top, b + top, a, b + top, b]:
					tool.add_vertex(corner)
		tool.generate_normals()
		tool.commit(made)
	return made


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


static func mug(parent: Prop, node: Node3D, color: String) -> void:
	parent.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.006), Vector2(0.039, 0.085), Vector2(0.036, 0.087), Vector2(0.034, 0.08), Vector2(0.033, 0.012), Vector2(0, 0.01)], Vector3.ZERO, color, node)
	parent.tube([Vector3(0.036, 0.07, 0), Vector3(0.06, 0.066, 0), Vector3(0.064, 0.045, 0), Vector3(0.054, 0.024, 0), Vector3(0.036, 0.02, 0)], 0.005, color, node)


## Something that can be used now, or passed through by the player's aim.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## A door, tray or lid that eases to an angle.
static func swing(node: Node3D, axis: String, to: float, seconds := 0.6) -> void:
	node.create_tween().tween_property(node, "rotation:" + axis, to, seconds).set_trans(Tween.TRANS_SINE)
