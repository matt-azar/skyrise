class_name CathedralNaveStation
extends Prop
## One of the fourteen Stations of the Cross: its picture, number, title and a verse, in the frame
## that tools/cathedral/nave_stone.py makes. The words are in data/cathedral/nave_stations.json.

const DATA := "res://data/cathedral/nave_stations.json"
const PICTURE := "res://art/pictures/cathedral_nave_stations/%02d.jpg"
const NUMERALS: Array[String] = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV"]
const WIDE := 0.40 ## The picture.
const TALL := 0.467
const FOOT := 0.275
const CARD := Vector3(0.415, 0.180, 0.003)
const CARD_AT := Vector3(0, 0.143, 0.0355)
const INK := Color("2a2018")

@export_range(1, 14) var number := 1

var _station: PropStation


func _ready() -> void:
	var here: Dictionary = (Building.read_json(DATA).stations as Array)[number - 1]
	var print_ := StandardMaterial3D.new()
	print_.albedo_texture = load(PICTURE % number) as Texture2D
	print_.roughness = 0.75
	print_.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	print_.emission_enabled = true # The piers stand with their backs to the windows.
	print_.emission_texture = print_.albedo_texture
	print_.emission_energy_multiplier = 0.10
	var sheet := QuadMesh.new()
	sheet.size = Vector2(WIDE, TALL)
	sheet.material = print_
	part(sheet, Vector3(0, FOOT + TALL / 2.0, 0.0085))
	box(CARD, CARD_AT, "#e6dcc2 r0.9")
	var front := CARD_AT.z + CARD.z / 2.0 + 0.0008
	words(NUMERALS[number - 1], 0.052 if NUMERALS[number - 1].length() < 4 else 0.042, Vector3(0, 0.855, 0.0430), Color("e2bd68"), "serif_bold").visibility_range_end = 14.0
	_text(here.title, 0.0245, 0.016, "serif_bold", Vector3(0, 0.208, front), 0.032)
	_text(here.verse, 0.0185, 0.011, "serif", Vector3(0, 0.139, front), 0.088)
	_text(here.from, 0.0145, 0.010, "serif_italic", Vector3(0, 0.073, front), 0.022)
	_station = station("Look at the station", "[Esc]  Step away", Vector3(0.5, 1.0, 0.12), Vector3(0, 0.55, 0.05), Vector3(0, 0.50, 0.92), Vector3(0, 0.46, 0.0))
	_station.field_of_view = 58.0


## Words that wrap on the card, as large as `high` meters allows and not larger than `most`.
func _text(text: String, most: float, least: float, font: String, at: Vector3, high: float) -> void:
	const DOTS := 64
	var face := Lettering.font(font)
	var size := most
	while size > least and face.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, (CARD.x - 0.024) / size * DOTS, DOTS).y / DOTS * size > high:
		size -= 0.0005
	var label := words(text, size, at, INK, font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.width = (CARD.x - 0.024) / label.pixel_size
	label.visibility_range_end = 4.0
