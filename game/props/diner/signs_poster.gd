class_name DinerSignsPoster
extends Prop
## A real old poster, from tools/diner/posters.py. A closer look says what it is.
## The origin is its middle, on the wall, and it faces +Z.

const FILE := "res://data/diner/signs_posters.json"
const SHEET := "res://art/textures/diner_signs/posters_%d.webp"
const PIXELS := 2048.0
const CHROME := "#c3c8cb r0.28 m0.9"
## How bright the paper is in each kind of mount: its own color, and a glow for dark places.
const LIGHT: Dictionary[String, Vector2] = {"frame": Vector2(1, 0.1), "case": Vector2(0.3, 0.8), "tacks": Vector2(1, 0.08), "paste": Vector2(0.8, 0.12), "peel": Vector2(0.7, 0.12)}

@export var poster := "zion"
## "frame", "case" (glass and light), "tacks", "paste" (on a wall) or "peel" (outdoors for years).
@export var mount := "frame"
@export var grow := 1.0
## Over a case, such as "Now Showing".
@export var heading := ""

static var _about: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


static func about(id: String) -> Dictionary:
	if _about.is_empty():
		_about = Building.read_json(FILE)
	return _about.get(id, {})


func _ready() -> void:
	var facts := about(poster)
	if facts.is_empty():
		push_error("No poster called " + poster)
		return
	var size := Vector2(facts.size[0], facts.size[1]) * grow
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(poster)
	var worn := mount == "peel" or mount == "paste"
	var out := 0.055 if mount == "case" else 0.012 if mount == "frame" else 0.004
	part(_sheet(size, _place(facts), _paint(int(facts.sheet)), luck) if worn or mount == "tacks" else _flat(size, _place(facts), _paint(int(facts.sheet))), Vector3(0, 0, out))
	var deep := 0.03
	match mount:
		"frame":
			_add_frame(size)
		"case":
			_add_case(size)
			deep = 0.11
		"tacks":
			var made := BowlingAssembly.new()
			for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				made.ball(Vector3(0.013, 0.013, 0.009), Vector3(corner.x * (size.x / 2.0 - 0.016), corner.y * (size.y / 2.0 - 0.016), 0.008), ["#c4202b r0.3", "#3fb5ac r0.35", "#f3cf6b r0.4"][luck.randi() % 3] as String, Vector3.ZERO, 8)
			part(made.build(), Vector3.ZERO)
	var away := maxf(size.y, size.x / 1.6) * 0.54 / tan(deg_to_rad(Settings.field_of_view) / 2.0) + out
	var closer := station("Look at the poster", "%s  (%s)      [Esc]  Step away" % [facts.title, facts.maker], Vector3(size.x, size.y, deep), Vector3(0, 0, deep / 2.0 + 0.01), Vector3(0, 0, away), Vector3.ZERO)
	DinerSignsBoard.nearer(closer, self)
	closer.began.connect(func() -> void: Captions.say(self, String(facts.about)))


func _paint(sheet: int) -> StandardMaterial3D:
	var key := "%d %s" % [sheet, mount]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEET % sheet)
		made.albedo_color = Color.WHITE * LIGHT[mount].x
		made.albedo_color.a = 1.0
		made.vertex_color_use_as_albedo = true
		made.roughness = 0.8 if mount in ["paste", "peel", "tacks"] else 0.4
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true
		made.emission = Color.BLACK
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = LIGHT[mount].y
		if mount == "peel":
			made.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paints[key] = made
	return _paints[key]


static func _place(facts: Dictionary) -> Rect2:
	return Rect2(facts.at[0] / PIXELS, facts.at[1] / PIXELS, facts.at[2] / PIXELS, facts.at[3] / PIXELS)


static func _flat(size: Vector2, from: Rect2, paint: Material) -> ArrayMesh:
	return _grid(size, from, paint, Vector2i.ONE, func(_u: float, _v: float) -> float: return 0.0, func(_u: float, _v: float) -> Color: return Color.WHITE)


## Paper that has hung for a while: a little wavy, with corners that have let go, and faded in streaks.
func _sheet(size: Vector2, from: Rect2, paint: Material, luck: RandomNumberGenerator) -> ArrayMesh:
	var curl: Array[float] = []
	for i: int in 4:
		curl.append(luck.randf_range(0.0, 0.09) if mount == "peel" else 0.0)
	if mount == "peel":
		curl[luck.randi() % 2] = 0.16
	var lift := func(u: float, v: float) -> float:
		var high := 0.0015 * (1.0 + sin(u * 9.0 + v * 4.0)) if mount != "paste" else 0.0
		for i: int in 4:
			var near := Vector2(u - float(i % 2), v - float(i / 2)).length()
			high += curl[i] * pow(maxf(0.34 - near, 0.0) / 0.34, 1.6)
		return high
	var streaks := luck.randf_range(0.0, 9.0)
	var fade := func(u: float, v: float) -> Color:
		if mount == "tacks":
			return Color.WHITE
		var dirt := 1.0 - 0.16 * absf(sin(u * 17.0 + streaks)) * v - 0.12 * absf(sin(u * 5.0 + v * 7.0 + streaks))
		return Color(dirt, dirt * 0.985, dirt * 0.94)
	return _grid(size, from, paint, Vector2i(7, 9), lift, fade)


static func _grid(size: Vector2, from: Rect2, paint: Material, cells: Vector2i, lift: Callable, fade: Callable) -> ArrayMesh:
	var points := PackedVector3Array()
	var spots := PackedVector2Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	for j: int in cells.y + 1:
		for i: int in cells.x + 1:
			var u := float(i) / cells.x
			var v := float(j) / cells.y
			var high := lift.call(u, v) as float
			points.append(Vector3((u - 0.5) * size.x * (1.0 - high * 0.3), (0.5 - v) * size.y, high))
			spots.append(from.position + Vector2(u, v) * from.size)
			colors.append(fade.call(u, v) as Color)
			normals.append(Vector3((float(lift.call(u - 0.02, v)) - float(lift.call(u + 0.02, v))) / 0.04 / size.x, (float(lift.call(u, v + 0.02)) - float(lift.call(u, v - 0.02))) / 0.04 / size.y, 1).normalized())
			if i < cells.x and j < cells.y:
				var a := j * (cells.x + 1) + i
				var b := a + cells.x + 1
				corners.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	return mesh


func _add_frame(size: Vector2) -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(size.x, size.y, 0.01), Vector3(0, 0, 0.005), "#2a2a2c r0.8")
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(size.x + 0.05, 0.026, 0.026), 0.009, Vector3(0, side * (size.y / 2.0 + 0.011), 0.013), CHROME)
		made.rounded(Vector3(0.026, size.y + 0.05, 0.026), 0.009, Vector3(side * (size.x / 2.0 + 0.011), 0, 0.013), CHROME)
	part(made.build(), Vector3.ZERO)


func _add_case(size: Vector2) -> void:
	var made := BowlingAssembly.new()
	var top := size.y / 2.0
	made.rounded(Vector3(size.x + 0.16, size.y + 0.34, 0.05), 0.02, Vector3(0, 0.09, 0.025), "#2f9f98 r0.35")
	made.box(Vector3(size.x + 0.04, size.y + 0.04, 0.003), Vector3(0, 0, 0.051), "#17191d r0.6")
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(size.x + 0.09, 0.034, 0.062), 0.012, Vector3(0, side * (top + 0.022), 0.066), CHROME)
		made.rounded(Vector3(0.034, size.y + 0.08, 0.062), 0.012, Vector3(side * (size.x / 2.0 + 0.022), 0, 0.066), CHROME)
	made.box(Vector3(size.x, 0.014, 0.02), Vector3(0, top - 0.006, 0.075), "#fff0d8 r0.3 g2.6")
	if not heading.is_empty():
		made.text(heading, 0.12, Vector3(0, top + 0.128, 0.052), "#f1e7d0 r0.4", "script")
	part(made.build(), Vector3.ZERO)
