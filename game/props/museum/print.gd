extends Prop
## A framed print or an old exhibition poster, with a caption card if it has
## one. The pictures share a few sheets, so each one is a single thing to draw.
## tools/museum/prints.py makes the sheets and data/museum/prints.json.
##
## The origin is the middle of the frame, on the wall.

const SHEETS := "res://art/textures/museum_prints/%s.webp"
const PLACES := "res://data/museum/prints.json"
const PIXELS := 2048.0
const DEEP := 0.03 # The frame, in meters.
const WIDE := 0.034
const MAT := 0.045
const CARD := Vector2(0.34, 0.13)
const CARD_GAP := 0.06

## Which picture, by its name in tools/museum/prints.py.
@export var picture := "rhinoceros"

static var _sheets: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}

var _tool: SurfaceTool
var _wood: Rect2


func _ready() -> void:
	if _sheets.is_empty():
		_sheets = Building.read_json(PLACES)
	for sheet: String in _sheets:
		if (_sheets[sheet].pictures as Dictionary).has(picture):
			_hang(sheet, _sheets[sheet])
			return
	push_error("No print called " + picture)


func _hang(sheet: String, places: Dictionary) -> void:
	var data: Dictionary = places.pictures[picture]
	var image := Vector2(data.size[0], data.size[1])
	var has_card := data.has("card")
	var inside := image + Vector2.ONE * (MAT * 2.0 if has_card else 0.0) # Posters fill their frames.
	var outside := inside + Vector2.ONE * WIDE * 2.0
	_wood = _place(places.wood)
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if has_card:
		_flat(Vector2.ZERO, inside, 0.012, _middle(places.paper))
	_flat(Vector2.ZERO, image, 0.0125, _place(data.at))
	for i: int in 4:
		_side(i, inside / 2.0, outside / 2.0)
	var low := -outside.y / 2.0
	if has_card:
		low -= CARD_GAP + CARD.y
		_flat(Vector2(0, low + CARD.y / 2.0), CARD, 0.005, _place(data.card))
		_card_edge(Vector2(0, low + CARD.y / 2.0), _middle(places.paper))
	_tool.set_material(_paint(sheet))
	part(_tool.commit(), Vector3.ZERO)
	_tool = null
	# Stand back far enough to see the picture and its card together.
	var whole := Vector2(outside.x, outside.y / 2.0 - low)
	var middle := Vector3(0, low + whole.y / 2.0, 0.02)
	var away := maxf(whole.y, whole.x / 1.6) * 0.54 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	station("Look at the " + ("print" if has_card else "poster"), "[Esc]  Step away", Vector3(whole.x, whole.y, 0.05),
			middle, middle + Vector3(0, 0, away), middle)


static func _paint(sheet: String) -> StandardMaterial3D:
	if not _paints.has(sheet):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS % sheet)
		made.roughness = 0.6
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true # A little glow, as plaques have, for the dark galleries.
		made.emission = Color.BLACK
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = 0.16
		_paints[sheet] = made
	return _paints[sheet]


static func _place(at: Array) -> Rect2:
	return Rect2(at[0] / PIXELS, at[1] / PIXELS, at[2] / PIXELS, at[3] / PIXELS)


## One spot of plain color.
static func _middle(at: Array) -> Rect2:
	return Rect2(_place(at).get_center(), Vector2.ZERO)


func _flat(at: Vector2, size: Vector2, z: float, from: Rect2) -> void:
	var half := size / 2.0
	_quad([Vector3(at.x - half.x, at.y + half.y, z), Vector3(at.x + half.x, at.y + half.y, z),
			Vector3(at.x + half.x, at.y - half.y, z), Vector3(at.x - half.x, at.y - half.y, z)],
			[from.position, Vector2(from.end.x, from.position.y), from.end, Vector2(from.position.x, from.end.y)])


## One mitered side of the frame: its outer face, a flat front and a slope in
## to the picture. `turns` counts quarter turns from the top.
func _side(turns: int, inner: Vector2, outer: Vector2) -> void:
	var turn := Basis(Vector3.BACK, turns * PI / 2.0)
	if turns % 2 == 1:
		inner = Vector2(inner.y, inner.x)
		outer = Vector2(outer.y, outer.x)
	var ridge := inner + (outer - inner) * 0.45
	var profile: Array[Vector3] = [Vector3(outer.x, outer.y, 0), Vector3(outer.x, outer.y, DEEP - 0.004),
			Vector3(outer.x - 0.004, outer.y - 0.004, DEEP), Vector3(ridge.x, ridge.y, DEEP), Vector3(inner.x, inner.y, 0.011)]
	var length := minf(outer.x * 2.0 / 1.2, 1.0) # The strip of wood is 1.2 m long.
	for i: int in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var top := _wood.position.y + _wood.size.y * i / 4.0
		var low := top + _wood.size.y / 4.0
		var right := _wood.position.x + _wood.size.x * length
		_quad([turn * Vector3(-a.x, a.y, a.z), turn * Vector3(a.x, a.y, a.z), turn * Vector3(b.x, b.y, b.z), turn * Vector3(-b.x, b.y, b.z)],
				[Vector2(_wood.position.x, top), Vector2(right, top), Vector2(right, low), Vector2(_wood.position.x, low)])


func _card_edge(at: Vector2, from: Rect2) -> void:
	for i: int in 4:
		var turn := Basis(Vector3.BACK, i * PI / 2.0)
		var half := CARD / 2.0 if i % 2 == 0 else Vector2(CARD.y, CARD.x) / 2.0
		var middle := Vector3(at.x, at.y, 0)
		_quad([middle + turn * Vector3(-half.x, half.y, 0), middle + turn * Vector3(half.x, half.y, 0),
				middle + turn * Vector3(half.x, half.y, 0.005), middle + turn * Vector3(-half.x, half.y, 0.005)],
				[from.position, from.position, from.position, from.position])


## Corners go clockwise as seen from the front.
func _quad(corners: Array[Vector3], places: Array[Vector2]) -> void:
	var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_normal(normal)
		_tool.set_uv(places[i])
		_tool.add_vertex(corners[i])
