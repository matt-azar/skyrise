class_name GymPrint
extends Prop
## A sign, poster or photograph from the club's printed sheets, which
## tools/gym/graphics_sheets.py makes. The origin is the middle of its back, or
## of the ceiling above it when it `hangs`, and then it shows on both sides.

const TABLE := "res://data/gym/graphics.json"
const FOLDER := "res://art/textures/gym_graphics/"
const CHROME := "#c9ccd0"
const INK := "#1c2b4a"
const WHITE := "#f1ece0"

static var _table: Dictionary = {}
static var _papers: Dictionary[String, StandardMaterial3D] = {}

## A print in data/gym/graphics.json.
@export var art := "swim"
## "plate" (a flat sign), "frame" (a thin metal one) or "dark" (the same, in ink).
@export var mount := "plate"
## How far below the ceiling the top of a hanging sign is. 0 is for walls.
@export var hangs := 0.0
## Can be stopped at and read closely.
@export var look := false
@export var prompt := "Look closer"
## Lit from behind, for dark rooms.
@export var lit := false
@export var enlarge := 1.0


func _ready() -> void:
	var entry: Dictionary = table()[art]
	var size := Vector2(entry.size[0], entry.size[1]) * enlarge
	var middle := Vector3(0, -hangs - size.y / 2.0 if hangs > 0.0 else 0.0, 0)
	var printed := part(_mesh(entry, size, middle), Vector3.ZERO)
	printed.material_override = _paper(entry.sheet, lit)
	printed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if look:
		var away := maxf(size.y, size.x / 1.6) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
		var spot := station(prompt, "[Esc]  Step back", Vector3(size.x, size.y, 0.03), middle, middle + Vector3(0, 0, away), middle)
		spot.pressed.connect(func(event: InputEvent) -> void:
			if event.is_action_pressed(&"interact"):
				spot.leave())
		spot.began.connect(func() -> void: Facts.announce(&"item_read", "gym_graphics/" + art))


static func table() -> Dictionary:
	if _table.is_empty():
		_table = Building.read_json(TABLE)
	return _table


## One material for each sheet, so signs share it.
static func _paper(sheet: String, glows: bool) -> StandardMaterial3D:
	var key := sheet + str(glows)
	if not _papers.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(FOLDER + sheet + ".webp")
		made.roughness = 0.5
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true # A little, so words can be read in the dark.
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = 0.55 if glows else 0.08
		_papers[key] = made
	return _papers[key]


## The print, its edges and what holds it, in one mesh.
func _mesh(entry: Dictionary, size: Vector2, middle: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chips: Dictionary = table()["#" + String(entry.sheet)].chips
	var area := Rect2(entry.at[0], entry.at[1], entry.at[2], entry.at[3])
	if mount == "plate":
		var thick := 0.018 if hangs > 0.0 else 0.012
		var back := thick / 2.0 if hangs > 0.0 else 0.0
		var outline := _rounded(size, minf(size.y * 0.16, 0.05))
		_face(tool, outline, size, middle + Vector3(0, 0, thick - back), area, 1.0)
		if hangs > 0.0:
			_face(tool, outline, size, middle - Vector3(0, 0, back), area, -1.0)
		for i: int in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			_quad(tool, middle + Vector3(a.x, a.y, thick - back), middle + Vector3(b.x, b.y, thick - back),
					middle + Vector3(b.x, b.y, -back), middle + Vector3(a.x, a.y, -back), chips[WHITE])
		if hangs > 0.0:
			for side: float in [-1.0, 1.0]:
				_block(tool, Vector3(0.012, hangs, 0.012), Vector3(side * (size.x / 2.0 - 0.14), -hangs / 2.0, 0), chips[CHROME])
	else:
		var edge := 0.016
		var color: Array = chips[CHROME if mount == "frame" else INK]
		_face(tool, PackedVector2Array([-size / 2.0, Vector2(size.x, -size.y) / 2.0, size / 2.0, Vector2(-size.x, size.y) / 2.0]), size, middle + Vector3(0, 0, 0.012), area, 1.0)
		for side: float in [-1.0, 1.0]:
			_block(tool, Vector3(edge, size.y + edge * 2.0, 0.024), middle + Vector3(side * (size.x + edge) / 2.0, 0, 0.012), color)
			_block(tool, Vector3(size.x, edge, 0.024), middle + Vector3(0, side * (size.y + edge) / 2.0, 0.012), color)
	return tool.commit()


func _rounded(size: Vector2, radius: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for corner: int in 4:
		var at := Vector2(1 if corner in [0, 3] else -1, 1 if corner < 2 else -1) * (size / 2.0 - Vector2(radius, radius))
		for step: int in 7:
			outline.append(at + Vector2.from_angle((corner + step / 6.0) * PI / 2.0) * radius)
	return outline


## A convex face with its part of the sheet. `way` is -1 for the back.
func _face(tool: SurfaceTool, outline: PackedVector2Array, size: Vector2, at: Vector3, area: Rect2, way: float) -> void:
	for i: int in range(1, outline.size() - 1):
		for index: int in ([0, i + 1, i] if way > 0.0 else [0, i, i + 1]):
			var point := outline[index]
			tool.set_normal(Vector3(0, 0, way))
			tool.set_uv(area.position + area.size * Vector2(0.5 + way * point.x / size.x, 0.5 - point.y / size.y))
			tool.add_vertex(at + Vector3(point.x, point.y, 0))


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, chip: Array) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(chip[0], chip[1]))
		tool.add_vertex(corner)


func _block(tool: SurfaceTool, size: Vector3, at: Vector3, chip: Array) -> void:
	for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0)]:
		var half := (turn.inverse() * size).abs() / 2.0
		var corners: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(at + turn * Vector3(corner.x * half.x, corner.y * half.y, half.z))
		_quad(tool, corners[0], corners[1], corners[2], corners[3], chip)
