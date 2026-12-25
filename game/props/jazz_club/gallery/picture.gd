class_name LullGalleryPicture
extends Prop
## A photograph, a poster or a sheet music cover in a frame, by its name in
## data/jazz_club/pictures.json: P("hall_photo_1", "jazz_picture", x, z, yaw, y, picture="monk").
## tools/jazz_club/gallery_pictures.py fetches them. The origin is the middle of the
## frame, on the wall. Looking at one shows its caption.

const SHEETS := "res://art/textures/jazz_gallery/%s.webp"
const PLACES := "res://data/jazz_club/pictures.json"
const PIXELS := 2048.0
const DEEP := 0.022
const CARD := Vector2(0.2, 0.071)
const CARD_GAP := 0.045
const CREAM := Color("ddd3bb")
## Frame: color, width, mat.
const FRAMES: Dictionary[String, Array] = {
	"black": [Color("16151a"), 0.016, 0.05],
	"copper": [Color("a8623f"), 0.026, 0.0],
	"oak": [Color("5a3a22"), 0.026, 0.0],
	"none": [CREAM, 0.0, 0.0], # Tacked straight to the wall.
}
const AWAY := 900.0 # Seconds before a picture may have changed.

@export var picture := "monk"
## The longer side in meters, or 0 for its own size.
@export var long := 0.0
## "black" with a mat, "copper", "oak", "none", or empty for what suits it.
@export var frame := ""
## Photographs have a typed card under them.
@export var caption := true
## Degrees it hangs crooked, until somebody straightens it.
@export var tilt := 0.0
## A small brass lamp over it. Add a glow to the floor beside it.
@export var lamplit := false
## Another picture of the same shape, which it may have become when nobody was looking.
@export var becomes := ""
## How far in front of it the player stands, where a table or a bench is in the way.
@export var across := 0.0

static var _known: Dictionary = {}
static var _papers: Dictionary[String, StandardMaterial3D] = {}
static var _paint: StandardMaterial3D

var straight := true
var changed := false

var _hung: Node3D
var _view: PropStation
var _away := 0.0


func _ready() -> void:
	if _known.is_empty():
		_known = Building.read_json(PLACES)
	if not _known.has(picture):
		push_error("No picture called " + picture)
		return
	straight = tilt == 0.0
	_hang()
	set_process(false)
	if not straight or not becomes.is_empty():
		remember()


func shown() -> String:
	return becomes if changed else picture


## The outside of the frame, in meters.
func outside() -> Vector2:
	var style: Array = FRAMES[_style()]
	return _size() + Vector2.ONE * 2.0 * (float(style[1]) + float(style[2]))


func capture() -> Variant:
	return {"straight": straight, "changed": changed}


func restore(state: Variant) -> void:
	straight = bool((state as Dictionary).get("straight", straight))
	var was := changed
	changed = bool((state as Dictionary).get("changed", false)) and not becomes.is_empty()
	if was != changed:
		_hang()
	_hung.rotation_degrees.z = 0.0 if straight else tilt


func _style() -> String:
	if not frame.is_empty():
		return frame
	return {"photo": "black", "wpa": "copper", "music": "oak"}[_known[picture].kind]


func _size() -> Vector2:
	var size := Vector2(_known[shown()].size[0], _known[shown()].size[1])
	return size * (long / maxf(size.x, size.y)) if long > 0.0 else size


func _hang() -> void:
	if _hung != null:
		_hung.queue_free()
	_hung = pivot(Vector3.ZERO)
	_hung.rotation_degrees.z = 0.0 if straight else tilt
	var data: Dictionary = _known[shown()]
	var size := _size()
	var style: Array = FRAMES[_style()]
	var inside := size + Vector2.ONE * 2.0 * float(style[2])
	var out := outside()
	var picture_tool := SurfaceTool.new()
	picture_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	picture_tool.set_material(paper(data.sheet))
	flat(picture_tool, Vector3(0, 0, 0.012 if style[1] > 0.0 else 0.003), size, place(data.at))
	part(picture_tool.commit(), Vector3.ZERO, _hung).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_plain())
	tool.set_color(CREAM)
	flat(tool, Vector3(0, 0, 0.0115 if style[1] > 0.0 else 0.0025), inside)
	if style[1] > 0.0:
		for i: int in 4:
			_side(tool, i, inside / 2.0, out / 2.0, style[0])
	if lamplit:
		_add_lamp(tool, out)
	part(tool.commit(), Vector3.ZERO, _hung).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low := -out.y / 2.0
	if caption and data.has("card"):
		low -= CARD_GAP + CARD.y
		if get_node_or_null(^"Card") != null:
			get_node(^"Card").free()
		var card := SurfaceTool.new()
		card.begin(Mesh.PRIMITIVE_TRIANGLES)
		card.set_material(paper(data.sheet))
		flat(card, Vector3(0, low + CARD.y / 2.0, 0.004), CARD, place(data.card))
		part(card.commit(), Vector3.ZERO).name = "Card"
	if _view != null:
		_view.hint = _words()
		return
	var whole := Vector2(maxf(out.x, CARD.x), out.y / 2.0 - low)
	var middle := Vector3(0, low + whole.y / 2.0, 0.02)
	var away := maxf(whole.y, whole.x / 1.6) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	_view = station("Look at the " + {"photo": "photograph", "wpa": "poster", "music": "sheet music"}[data.kind] if straight else "Straighten it",
			_words(), Vector3(whole.x, whole.y, 0.05), middle, middle + Vector3(0, 0, away), middle)
	if across > 0.0:
		_view.position.z += across
		for piece: Node in _view.get_children():
			(piece as Node3D).position.z -= across
	_view.used.connect(_look)
	_view.finished.connect(_left)


func _words() -> String:
	var data: Dictionary = _known[shown()]
	var said := PackedStringArray([data.title])
	for more: String in [data.get("place", ""), data.get("line", "")]:
		if not more.is_empty():
			said.append(more)
	return ".  ".join(said).trim_suffix(".") + "."


func _look(_by: Player) -> void:
	fact("jazz_picture")
	if straight:
		return
	straight = true
	_view.prompt = "Look at the photograph"
	sound("click", Vector3.ZERO, -26.0, 0.7)
	create_tween().tween_property(_hung, ^"rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _left() -> void:
	if becomes.is_empty():
		return
	_away = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_away += delta
	if _away < AWAY:
		return
	_away = AWAY - 1.0
	var club := Lull.of(self)
	if club == null or club.is_watched(global_position):
		return
	set_process(false)
	changed = not changed
	_hang()


static func paper(sheet: String) -> StandardMaterial3D:
	if not _papers.has(sheet):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS % sheet) as Texture2D
		made.roughness = 0.5
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true # A little glow, for the dark rooms they hang in.
		made.emission = Color.BLACK
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = 0.14
		_papers[sheet] = made
	return _papers[sheet]


## Paint in the colors of the corners, shared by every frame.
static func _plain() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.4
	return _paint


## A picture's place on its sheet, from 0 to 1.
static func place(at: Array) -> Rect2:
	return Rect2(at[0] / PIXELS, at[1] / PIXELS, at[2] / PIXELS, at[3] / PIXELS)


static func flat(tool: SurfaceTool, at: Vector3, size: Vector2, from := Rect2()) -> void:
	var x := size.x / 2.0
	var y := size.y / 2.0
	_quad(tool, [at + Vector3(-x, y, 0), at + Vector3(x, y, 0), at + Vector3(x, -y, 0), at + Vector3(-x, -y, 0)],
			[from.position, Vector2(from.end.x, from.position.y), from.end, Vector2(from.position.x, from.end.y)])


## One mitered side of the frame. `turns` counts quarter turns from the top.
static func _side(tool: SurfaceTool, turns: int, inner: Vector2, outer: Vector2, color: Color) -> void:
	var turn := Basis(Vector3.BACK, turns * PI / 2.0)
	if turns % 2 == 1:
		inner = Vector2(inner.y, inner.x)
		outer = Vector2(outer.y, outer.x)
	var ridge := inner + (outer - inner) * 0.35
	var profile: Array[Vector3] = [Vector3(outer.x, outer.y, 0), Vector3(outer.x, outer.y, DEEP - 0.003),
			Vector3(outer.x - 0.003, outer.y - 0.003, DEEP), Vector3(ridge.x, ridge.y, DEEP), Vector3(inner.x, inner.y, 0.012)]
	for i: int in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		tool.set_color(color.lightened(0.12) if i == 3 else color)
		_quad(tool, [turn * Vector3(-a.x, a.y, a.z), turn * Vector3(a.x, a.y, a.z), turn * Vector3(b.x, b.y, b.z), turn * Vector3(-b.x, b.y, b.z)],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## A brass tube on two arms over the frame.
func _add_lamp(tool: SurfaceTool, out: Vector2) -> void:
	var wide := minf(out.x * 0.55, 0.32)
	tool.set_color(Color("b8924e"))
	for x: float in [-wide * 0.3, wide * 0.3]:
		_block(tool, Vector3(x, out.y / 2.0 + 0.045, 0.055), Vector3(0.006, 0.006, 0.11))
	_block(tool, Vector3(0, out.y / 2.0 + 0.045, 0.006), Vector3(wide * 0.8, 0.02, 0.012))
	var ring := 8
	for i: int in ring:
		var a := TAU * i / ring
		var b := TAU * (i + 1) / ring
		var r := 0.018
		var middle := Vector3(0, out.y / 2.0 + 0.045, 0.115)
		var p := middle + Vector3(0, cos(a) * r, sin(a) * r)
		var q := middle + Vector3(0, cos(b) * r, sin(b) * r)
		var half := Vector3(wide / 2.0, 0, 0)
		_quad(tool, [p - half, p + half, q + half, q - half], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		for side: float in [-1.0, 1.0]:
			var one := q if side > 0.0 else p
			var other := p if side > 0.0 else q
			_quad(tool, [middle + half * side, one + half * side, other + half * side, other + half * side],
					[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	box(Vector3(wide * 0.92, 0.004, 0.016), Vector3(0, out.y / 2.0 + 0.0255, 0.115), "#ffd9a0 g2.4", _hung)


static func _block(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var half := size / 2.0
	for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0)]:
		var reach := (turn.inverse() * half).abs()
		_quad(tool, [at + turn * Vector3(-reach.x, reach.y, reach.z), at + turn * Vector3(reach.x, reach.y, reach.z), at + turn * Vector3(reach.x, -reach.y, reach.z), at + turn * Vector3(-reach.x, -reach.y, reach.z)],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func _quad(tool: SurfaceTool, corners: Array[Vector3], uvs: Array[Vector2]) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	if normal == Vector3.ZERO:
		normal = Vector3.BACK
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal)
		tool.set_uv(uvs[i])
		tool.add_vertex(corners[i])
