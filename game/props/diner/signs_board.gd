class_name DinerSignsBoard
extends Prop
## A painted sign: `plate` names one in data/diner/signs_plates.json, which
## tools/diner/signs_art.py paints. The origin is its middle, on the wall, and it faces +Z.

const FILE := "res://data/diner/signs_plates.json"
const SHEET := "res://art/textures/diner_signs/signs.webp"

@export var plate := "rules"
@export var wide := 0.5
## Lit from behind, like the menu.
@export var lit := false
@export var frame := "#c3c8cb r0.28 m0.9"
## How far a pair of legs goes down from its middle, or 0 for a sign on a wall.
@export var legs := 0.0
## Can be looked at closely.
@export var closer := false
@export var prompt := "Read the sign"

static var _places: Dictionary = {}
static var _paints: Dictionary[bool, StandardMaterial3D] = {}


static func place(id: String) -> Rect2:
	if _places.is_empty():
		_places = Building.read_json(FILE)
	var at: Array = _places.places.get(id, [0, 0, 8, 8])
	return Rect2(at[0], at[1], at[2], at[3])


static func paint(is_lit: bool) -> StandardMaterial3D:
	if not _paints.has(is_lit):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEET)
		made.roughness = 0.45
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true
		made.emission = Color.BLACK
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = 0.85 if is_lit else 0.1
		if is_lit:
			made.albedo_color = Color(0.25, 0.25, 0.25)
		_paints[is_lit] = made
	return _paints[is_lit]


## A flat piece of the sheet, facing +Z, `size.x` meters wide.
static func piece(id: String, width: float, is_lit := false) -> ArrayMesh:
	var at := place(id)
	var sheet := Vector2(_places.size[0], _places.size[1])
	var half := Vector2(width, width * at.size.y / at.size.x) / 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([at.position / sheet, Vector2(at.end.x, at.position.y) / sheet, at.end / sheet, Vector2(at.position.x, at.end.y) / sheet])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint(is_lit))
	return mesh


func _ready() -> void:
	var at := place(plate)
	var size := Vector2(wide, wide * at.size.y / at.size.x)
	var deep := 0.07 if lit else 0.022
	part(piece(plate, wide, lit), Vector3(0, 0, deep + 0.002))
	var made := BowlingAssembly.new()
	if not frame.is_empty():
		made.rounded(Vector3(size.x + 0.04, size.y + 0.04, deep), 0.01, Vector3(0, 0, deep / 2.0), frame)
		for side: float in [-1.0, 1.0]:
			made.rounded(Vector3(size.x + 0.05, 0.022, deep + 0.014), 0.007, Vector3(0, side * (size.y / 2.0 + 0.012), (deep + 0.014) / 2.0), frame)
			made.rounded(Vector3(0.022, size.y + 0.02, deep + 0.014), 0.007, Vector3(side * (size.x / 2.0 + 0.012), 0, (deep + 0.014) / 2.0), frame)
	for side: float in ([-1.0, 1.0] if legs > 0.0 else []):
		made.box(Vector3(0.07, legs + size.y / 2.0, 0.045), Vector3(side * size.x * 0.36, (size.y / 2.0 - legs) / 2.0, -0.024), "#d9cba8 r0.8")
	if not frame.is_empty() or legs > 0.0:
		part(made.build(), Vector3.ZERO)
	if closer:
		var away := maxf(size.y, size.x / 1.7) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
		nearer(station(prompt, "[Esc]  Step away", Vector3(size.x, size.y, deep + 0.03), Vector3(0, 0, deep / 2.0), Vector3(0, 0, away + deep), Vector3.ZERO), self)


## A station stands where the player does, so one high on a wall or far across a table has
## its middle moved to where somebody can stand, and what is aimed at stays in its place.
static func nearer(high: PropStation, on: Node3D, out := 0.7) -> void:
	var step := Vector3(0, 0, out)
	if on.position.y > 1.9:
		step.y = 1.4 - on.position.y
	elif out == 0.7:
		return
	high.position += step
	for child: Node in high.get_children():
		if child is Node3D:
			(child as Node3D).position -= step
