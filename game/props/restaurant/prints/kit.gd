class_name RestPrintsKit
## What the posters, the pasted ones and the folder share: the list that
## tools/restaurant/prints.py writes, and the paint of its sheets.

const LIST := "res://data/restaurant/prints.json"
const SHEETS := "res://art/textures/rest_prints/%s.webp"
const PIXELS := 2048.0

static var _list: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


## Every print by its id, in the order of the folder.
static func all() -> Dictionary:
	if _list.is_empty():
		_list = Building.read_json(LIST)
	return _list


## One print's sheet, size, title, artist, year and line.
static func about(id: String) -> Dictionary:
	if not all().has(id):
		push_error("No print called " + id)
		return _list.values()[0]
	return _list[id]


## Its height and width in meters.
static func size_of(id: String) -> Vector2:
	var size: Array = about(id).size
	return Vector2(float(size[0]), float(size[1]))


## Where it is on its sheet.
static func place_of(id: String) -> Rect2:
	var at: Array = about(id).at
	return Rect2(float(at[0]) / PIXELS, float(at[1]) / PIXELS, float(at[2]) / PIXELS, float(at[3]) / PIXELS)


## "Tournée du Chat Noir. Théophile Alexandre Steinlen, 1896."
static func label(id: String) -> String:
	var known := about(id)
	return "%s. %s, %s." % [known.title, known.artist, known.year]


## The paint of a print's sheet. Behind glass it has a faint shine, which is all of the glass there is to see.
static func paint(id: String, glazed: bool) -> StandardMaterial3D:
	var sheet: String = about(id).sheet
	var key := sheet + (" glass" if glazed else "")
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS % sheet) as Texture2D
		made.roughness = 0.3 if glazed else 0.85
		made.metallic_specular = 0.35 if glazed else 0.2
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if not glazed: # Loose paper is seen from behind where it curls.
			made.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paints[key] = made
	return _paints[key]


## A flat print in x and y, facing +z.
static func add_flat(tool: SurfaceTool, id: String, size: Vector2, z: float) -> void:
	var from := place_of(id)
	var half := size / 2.0
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(from.position + from.size * Vector2(corner.x + 1.0, 1.0 - corner.y) / 2.0)
		tool.add_vertex(Vector3(corner.x * half.x, corner.y * half.y, z))


## A smooth path through some points.
static func bend(points: Array[Vector3], steps := 5) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in points.size() - 1:
		for j: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(j) / steps))
	path.append(points[points.size() - 1])
	return path


## Adds a mesh made by Shapes or Blocks to a surface.
static func add(tool: SurfaceTool, mesh: Mesh, place := Transform3D.IDENTITY) -> void:
	var arrays := Shapes.arrays_of(mesh)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	for i: int in order:
		tool.set_normal((place.basis * normals[i]).normalized())
		tool.set_uv(Vector2.ZERO)
		tool.add_vertex(place * points[i])


## Words that shrink until they fit a width.
static func fitted(prop: Prop, text: String, height: float, at: Vector3, color: Color, font: String, width: float, parent: Node3D) -> Label3D:
	var wide := Lettering.font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * height / 64.0
	return prop.words(text, height * minf(1.0, width / wide), at, color, font, parent)
