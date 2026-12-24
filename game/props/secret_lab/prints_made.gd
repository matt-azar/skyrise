class_name LabPrintsMade
## The sheet of small things that tools/assets/lab_prints.py draws: clock faces,
## notices, signs and calendar paper.

const PLACES := "res://data/secret_lab/prints_made.json"
const SHEET := "res://art/textures/lab_prints/made.webp"

static var _places: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


static func places() -> Dictionary:
	if _places.is_empty():
		_places = Building.read_json(PLACES)
	return _places


## The size of one in meters.
static func size_of(id: String) -> Vector2:
	var size: Array = places()[id].size
	return Vector2(size[0], size[1])


## "enamel" shines, and anything else is paper.
static func paint(kind := "paper") -> StandardMaterial3D:
	if not _paints.has(kind):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEET) as Texture2D
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.roughness = 0.22 if kind == "enamel" else 0.85
		_paints[kind] = made
	return _paints[kind]


## A flat piece of the sheet that faces +Z, with its middle at the origin.
static func mesh(id: String, kind := "paper", scale := 1.0) -> ArrayMesh:
	var place: Dictionary = places()[id]
	var half := size_of(id) * scale / 2.0
	var from := Vector2(place.at[0], place.at[1]) / Vector2(place.of[0], place.of[1])
	var over := Vector2(place.at[2], place.at[3]) / Vector2(place.of[0], place.of[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([from, from + Vector2(over.x, 0), from + over, from + Vector2(0, over.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint(kind))
	return made
