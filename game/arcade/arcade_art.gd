class_name ArcadeArt
## Posters, box art, cartridge labels and marquees for games that never were,
## packed into a few sheets so that a wall of them stays cheap to draw.
##
## data/arcade_art.json maps "poster/moth_hour" to its sheet and place on it.
## tools/arcade/art.py paints them.

const LIST := "res://data/arcade_art.json"
const SHEETS := "res://art/textures/arcade_art/"

static var _list: Dictionary = {}
static var _materials: Dictionary[String, StandardMaterial3D] = {}


## Everything known about a picture: sheet, rect [x, y, w, h] from 0 to 1, title,
## maker and year. Empty if there is none.
static func find(id: String) -> Dictionary:
	if _list.is_empty():
		_list = Building.read_json(LIST).get("pictures", {})
	return _list.get(id, {})


## Width divided by height.
static func shape(id: String) -> float:
	return float(find(id).get("shape", 0.667))


## A flat picture this tall, facing +Z. With `glow` above 0 it is lit from behind.
static func panel(id: String, height: float, glow := 0.0) -> ArrayMesh:
	var entry := find(id)
	if entry.is_empty():
		push_error("No arcade art called " + id)
		return ArrayMesh.new()
	var rect: Array = entry.rect
	var half := Vector2(height * shape(id), height) / 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(rect[0], rect[1]), Vector2(rect[0] + rect[2], rect[1]),
		Vector2(rect[0] + rect[2], rect[1] + rect[3]), Vector2(rect[0], rect[1] + rect[3])])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material(String(entry.sheet), glow))
	return mesh


static func _material(sheet: String, glow: float) -> StandardMaterial3D:
	var key := "%s %.2f" % [sheet, glow]
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS + sheet) as Texture2D
		made.roughness = 0.45
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_materials[key] = made
	return _materials[key]
