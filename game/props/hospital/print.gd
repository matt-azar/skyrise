extends Prop
## A real old poster, plate or photograph on a hospital wall, with a typed card
## that says what it is. Framed, mounted, pinned or taped. The pictures share a
## few sheets, so each one is a single thing to draw. tools/hospital/prints.py
## makes the sheets and data/hospital/prints.json.
##
## The origin is the middle of the picture, on the wall.

const SHEETS := "res://art/textures/hospital_prints/%s.webp"
const PLACES := "res://data/hospital/prints.json"
const PIXELS := 2048.0
const DEEP := 0.022 # The frame, in meters.
const WIDE := 0.02
const MOUNT := 0.055
const CARD := Vector2(0.25, 0.082)
const CARD_GAP := 0.035
const NEAR := 0.42 # No closer than this to look at a small one.

## Which picture, by its name in tools/hospital/prints.py.
@export var picture := "elephant"

static var _sheets: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}

var _tool: SurfaceTool
var _colors: Dictionary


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
	_colors = places.paints
	var frame := String(data.frame)
	var image := Vector2(data.size[0], data.size[1])
	var outside := image
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if frame == "pins" or frame == "tape":
		_paper(image, _place(data.at))
		_fasten(image, frame)
	else:
		var inside := image + Vector2.ONE * (MOUNT * 2.0 if frame.ends_with("+") else 0.0)
		outside = inside + Vector2.ONE * WIDE * 2.0
		if inside != image:
			_flat(Vector2.ZERO, inside, 0.008, _middle("paper"))
		_flat(Vector2.ZERO, image, 0.009, _place(data.at))
		var wood := _place(_colors[frame.trim_suffix("+")])
		for i: int in 4:
			_side(i, inside / 2.0, outside / 2.0, wood)
	var low := -outside.y / 2.0 - CARD_GAP - CARD.y
	_flat(Vector2(0, low + CARD.y / 2.0), CARD, 0.004, _place(data.card))
	_card_edge(Vector2(0, low + CARD.y / 2.0), _middle("paper"))
	_tool.set_material(_paint(sheet))
	part(_tool.commit(), Vector3.ZERO)
	_tool = null
	# Stand back far enough to see the picture and its card together.
	var whole := Vector2(maxf(outside.x, CARD.x), outside.y / 2.0 - low)
	var middle := Vector3(0, low + whole.y / 2.0, 0.02)
	var away := maxf(maxf(whole.y, whole.x / 1.6) * 0.53 / tan(deg_to_rad(Settings.field_of_view) / 2.0), NEAR)
	station("Look closely", "[Esc]  Step away", Vector3(whole.x, whole.y, 0.05), middle, middle + Vector3(0, 0, away), middle)


static func _paint(sheet: String) -> StandardMaterial3D:
	if not _paints.has(sheet):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS % sheet)
		made.roughness = 0.55
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true # A little glow, so that words can be read in dim corners.
		made.emission = Color.BLACK
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = 0.1
		_paints[sheet] = made
	return _paints[sheet]


static func _place(at: Array) -> Rect2:
	return Rect2(at[0] / PIXELS, at[1] / PIXELS, at[2] / PIXELS, at[3] / PIXELS)


## One spot of plain color.
func _middle(paint: String) -> Rect2:
	return Rect2(_place(_colors[paint]).get_center(), Vector2.ZERO)


## Bare paper, flat at the top and lifting a little from the wall at the bottom.
func _paper(size: Vector2, from: Rect2) -> void:
	var half := size / 2.0
	const ROWS := 6
	for i: int in ROWS:
		var a := float(i) / ROWS
		var b := float(i + 1) / ROWS
		var above := 0.003 + 0.013 * a * a * a
		var below := 0.003 + 0.013 * b * b * b
		_quad([Vector3(-half.x, half.y - size.y * a, above), Vector3(half.x, half.y - size.y * a, above),
				Vector3(half.x, half.y - size.y * b, below), Vector3(-half.x, half.y - size.y * b, below)],
				[Vector2(from.position.x, from.position.y + from.size.y * a), Vector2(from.end.x, from.position.y + from.size.y * a),
				Vector2(from.end.x, from.position.y + from.size.y * b), Vector2(from.position.x, from.position.y + from.size.y * b)])
	# The sides, so that nobody sees behind the lifted end.
	var white := _middle("paper").position
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * half.x, half.y, 0.003)
		var out := Vector3(side * half.x, -half.y, 0.016)
		var back := Vector3(side * half.x, -half.y, 0.0)
		if side < 0.0:
			_triangle([top, out, back], white)
		else:
			_triangle([top, back, out], white)
	_quad([Vector3(-half.x, -half.y, 0.016), Vector3(half.x, -half.y, 0.016), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)],
			[white, white, white, white])


## Cobalt drawing pins in the upper corners, or strips of old tape across them.
func _fasten(size: Vector2, how: String) -> void:
	var color := _middle("pin" if how == "pins" else "tape").position
	for side: float in [-1.0, 1.0]:
		if how == "pins":
			var at := Vector3(side * (size.x / 2.0 - 0.018), size.y / 2.0 - 0.018, 0.004)
			const SIDES := 10
			for i: int in SIDES:
				var a := Vector3.UP.rotated(Vector3.BACK, -TAU * i / SIDES) * 0.0075
				var b := Vector3.UP.rotated(Vector3.BACK, -TAU * (i + 1) / SIDES) * 0.0075
				_triangle([at + Vector3(0, 0, 0.0055), at + a * 0.7 + Vector3(0, 0, 0.0045), at + b * 0.7 + Vector3(0, 0, 0.0045)], color)
				_quad([at + a * 0.7 + Vector3(0, 0, 0.0045), at + a, at + b, at + b * 0.7 + Vector3(0, 0, 0.0045)], [color, color, color, color])
		else:
			var turn := Basis(Vector3.BACK, -side * PI / 4.0)
			var at := Vector3(side * (size.x / 2.0 - 0.008), size.y / 2.0 - 0.008, 0.0045)
			var half := Vector2(0.045, 0.011)
			_quad([at + turn * Vector3(-half.x, half.y, 0), at + turn * Vector3(half.x, half.y, 0),
					at + turn * Vector3(half.x, -half.y, 0), at + turn * Vector3(-half.x, -half.y, 0)], [color, color, color, color])


func _flat(at: Vector2, size: Vector2, z: float, from: Rect2) -> void:
	var half := size / 2.0
	_quad([Vector3(at.x - half.x, at.y + half.y, z), Vector3(at.x + half.x, at.y + half.y, z),
			Vector3(at.x + half.x, at.y - half.y, z), Vector3(at.x - half.x, at.y - half.y, z)],
			[from.position, Vector2(from.end.x, from.position.y), from.end, Vector2(from.position.x, from.end.y)])


## One mitered side of the frame: its outer face, a flat front and a step down
## to the picture. `turns` counts quarter turns from the top.
func _side(turns: int, inner: Vector2, outer: Vector2, wood: Rect2) -> void:
	var turn := Basis(Vector3.BACK, turns * PI / 2.0)
	if turns % 2 == 1:
		inner = Vector2(inner.y, inner.x)
		outer = Vector2(outer.y, outer.x)
	var ridge := inner + (outer - inner) * 0.15
	var profile: Array[Vector3] = [Vector3(outer.x, outer.y, 0), Vector3(outer.x, outer.y, DEEP - 0.003),
			Vector3(outer.x - 0.003, outer.y - 0.003, DEEP), Vector3(ridge.x, ridge.y, DEEP), Vector3(inner.x, inner.y, 0.008)]
	var length := minf(outer.x * 2.0 / 1.0, 1.0) # The strip of wood is 1 m long.
	for i: int in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var top := wood.position.y + wood.size.y * i / 4.0
		var low := top + wood.size.y / 4.0
		var right := wood.position.x + wood.size.x * length
		_quad([turn * Vector3(-a.x, a.y, a.z), turn * Vector3(a.x, a.y, a.z), turn * Vector3(b.x, b.y, b.z), turn * Vector3(-b.x, b.y, b.z)],
				[Vector2(wood.position.x, top), Vector2(right, top), Vector2(right, low), Vector2(wood.position.x, low)])


func _card_edge(at: Vector2, from: Rect2) -> void:
	for i: int in 4:
		var turn := Basis(Vector3.BACK, i * PI / 2.0)
		var half := CARD / 2.0 if i % 2 == 0 else Vector2(CARD.y, CARD.x) / 2.0
		var middle := Vector3(at.x, at.y, 0)
		_quad([middle + turn * Vector3(-half.x, half.y, 0), middle + turn * Vector3(half.x, half.y, 0),
				middle + turn * Vector3(half.x, half.y, 0.004), middle + turn * Vector3(-half.x, half.y, 0.004)],
				[from.position, from.position, from.position, from.position])


## Corners go clockwise as seen from the front.
func _quad(corners: Array[Vector3], places: Array[Vector2]) -> void:
	var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_normal(normal)
		_tool.set_uv(places[i])
		_tool.add_vertex(corners[i])


func _triangle(corners: Array[Vector3], color: Vector2) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for corner: Vector3 in corners:
		_tool.set_normal(normal)
		_tool.set_uv(color)
		_tool.add_vertex(corner)
