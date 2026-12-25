class_name LibMaps
## What the things in Dr. Halloran's map room share: the words in
## data/grand_library/maps.json and the pictures they go with.

const FOLDER := "res://art/grand_library/maps/"
const INK := Color("33291f")
const FADED := Color("6f5f4a")
const PAPER := Color("e9dfc6")

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/grand_library/maps.json")
	return _data


## The title, maker and note of a sheet.
static func sheet(id: String) -> Dictionary:
	return (data().sheets as Dictionary).get(id, {})


## Where a sheet's picture is.
static func path_of(id: String) -> String:
	if id == "castello":
		return FOLDER + "table/1660.webp"
	if id == "viele":
		return FOLDER + "table/1865.webp"
	return FOLDER + ("frames/" if id in ["gores", "cook"] else "drawers/") + id + ".webp"


## Paint for a picture that lies on paper, with a little light of its own so that
## it can be read before the lamps are lit.
static func paint(picture: Texture2D, glow := 0.12) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = picture
	made.roughness = 0.85
	made.emission_enabled = true
	made.emission_texture = picture
	made.emission_energy_multiplier = glow
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made
