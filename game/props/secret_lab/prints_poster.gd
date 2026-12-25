class_name LabPrintsPoster
extends Prop
## A real poster or photograph from data/secret_lab/prints.json. The origin is its
## middle, on the wall. Posters are pinned or taped up, and photographs hang framed
## with an engraved label. tools/assets/lab_prints.py fetches them.
##
## A crooked one can be straightened. The hangar's lifting field tilts the framed
## ones again, once nobody looks.

const SHEETS := "res://art/textures/lab_prints/%s.webp"
const PRINTS := "res://data/secret_lab/prints.json"
## The frame's outline from the mat outward, as (distance, depth) in meters.
const FRAME: Array[Vector2] = [Vector2(0, 0.007), Vector2(0.002, 0.016), Vector2(0.007, 0.02), Vector2(0.016, 0.02), Vector2(0.02, 0.016), Vector2(0.02, 0)]
const BLACK := "#1d1a17 r0.35"
const MAT := 0.045
const PLATE := Vector2(0.3, 0.058)
const ACROSS := 6 # Squares of paper, so that its corners can lift.
const DOWN := 8
const LIFTED := 0.4 # How much of a sheet rolls up, for one with something behind it.
const ROLLS := 5
const ROLL_TURN := 0.62 # Radians for each part.
const STRAIGHT_SECONDS := 0.45
const LIFT_SECONDS := 0.5
const HOLD_SECONDS := 6.0
const PLAY := 3.2 # Degrees that the field tilts a frame.

## A name in data/secret_lab/prints.json.
@export var print := "careless"
## Degrees it hangs crooked, until straightened.
@export var tilt := 0.0
## How a poster is held up.
@export_enum("pins", "tape") var fixing := "pins"
## Makes it larger or smaller than the real one.
@export var enlarge := 1.0
## Pencil on the wall behind a poster. Its lower part can then be lifted.
@export_multiline var behind := ""

static var _prints: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}

var size := Vector2.ONE
var is_straight := true
var is_lifted := false

var _about: Dictionary = {}
var _hung: Node3D
var _look: PropStation
var _nudge: Interactable
var _rolls: Array[Node3D] = []
var _note: Label3D
var _lift: Interactable


func _ready() -> void:
	if _prints.is_empty():
		_prints = Building.read_json(PRINTS)
	assert(_prints.has(print), "no print called " + print)
	_about = _prints[print]
	size = Vector2(_about.size[0], _about.size[1]) * enlarge
	_hung = pivot(Vector3.ZERO)
	var whole := size
	var low := 0.0
	if is_framed():
		whole += Vector2.ONE * (MAT + FRAME[-1].x) * 2.0
		low = 0.035 + PLATE.y
		_build_framed()
	else:
		_build_sheet()
	var middle := Vector3(0, -low / 2.0, 0.02)
	var seen := Vector2(whole.x, whole.y + low)
	var away := maxf(seen.y, seen.x / 1.6) * 0.53 / tan(deg_to_rad(Settings.field_of_view) / 2.0) + 0.04
	_look = station("Look closely", words_for(), Vector3(whole.x, seen.y, 0.05), middle, middle + Vector3(0, 0, away), middle)
	_look.used.connect(func(_by: Player) -> void: fact("lab_print"))
	_nudge = handle("Straighten it", Vector3(whole.x, seen.y, 0.05), middle, func(_by: Player) -> void: straighten())
	_set_straight(tilt == 0.0)
	remember()
	if is_framed():
		FloorManager.when_complete(_listen)


func is_framed() -> bool:
	return _about.get("kind") == "photo"


## The title, year and source, shown while looking closely.
func words_for() -> String:
	return "%s, %s. %s, %s." % [_about.title, _about.year, _about.maker, _about.holder]


func straighten() -> void:
	if is_straight:
		return
	is_straight = true
	sound("lab_prints_straighten" if is_framed() else "lab_prints_paper", Vector3.ZERO, -6.0)
	create_tween().tween_property(_hung, ^"rotation:z", 0.0, STRAIGHT_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swap()


## Lifts the lower part of the sheet for a while, to see the wall behind it.
func lift() -> void:
	if is_lifted or behind.is_empty():
		return
	is_lifted = true
	_lift.enabled = false
	sound("lab_prints_paper", Vector3(0, -size.y * 0.3, 0.05), -4.0)
	_note.visible = true
	_roll(1.0)
	Captions.say(self, "Written on the wall: \"%s\"" % behind.replace("\n", " "), HOLD_SECONDS)
	fact("lab_print_lifted")
	await get_tree().create_timer(HOLD_SECONDS, false).timeout
	_roll(0.0)
	await get_tree().create_timer(LIFT_SECONDS, false).timeout
	_note.visible = false
	_lift.enabled = true
	is_lifted = false


func capture() -> Dictionary:
	return {"straight": is_straight, "tilt": tilt}


func restore(state: Dictionary) -> void:
	tilt = float(state.get("tilt", tilt))
	_set_straight(bool(state.get("straight", is_straight)))


func _set_straight(now: bool) -> void:
	is_straight = now
	_hung.rotation_degrees.z = 0.0 if now else tilt
	_swap()


## Only one of the two is there to be pointed at.
func _swap() -> void:
	_nudge.enabled = not is_straight
	_nudge.collision_layer = 0 if is_straight else Interactable.LAYER
	_look.enabled = is_straight
	_look.collision_layer = Interactable.LAYER if is_straight else 0


func _listen() -> void:
	var lab := SecretLab.of(self)
	if lab != null:
		lab.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"field" and bool(about.get("on", false)) and is_straight:
				lab.when_unseen(self, Vector3.ZERO, _slip))


func _slip() -> void:
	if not is_straight or _look.in_use():
		return
	tilt = PLAY * (1.0 if hash(name) % 2 == 0 else -1.0) * (0.6 + 0.1 * (hash(name) % 5))
	_set_straight(false)


func _roll(amount: float) -> void:
	var tween := create_tween().set_parallel()
	for i: int in _rolls.size():
		tween.tween_property(_rolls[i], ^"rotation:x", -ROLL_TURN * amount, LIFT_SECONDS).set_trans(Tween.TRANS_SINE)


# Making it


func _paint(shiny: bool) -> StandardMaterial3D:
	var id := String(_about.sheet) + ("_glass" if shiny else "")
	if not _paints.has(id):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(SHEETS % _about.sheet) as Texture2D
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paint.roughness = 0.08 if shiny else 0.85 # Glass over a photograph is only its shine.
		paint.metallic_specular = 0.5 if shiny else 0.2
		_paints[id] = paint
	return _paints[id]


## A spot on the picture, from 0 to 1 each way, as a place on its sheet.
func _spot(x: float, y: float) -> Vector2:
	return Vector2((_about.at[0] + _about.at[2] * x) / _about.of[0], (_about.at[1] + _about.at[3] * y) / _about.of[1])


func _build_framed() -> void:
	var inside := size + Vector2.ONE * MAT * 2.0
	part(Blocks.box_mesh(Vector3(inside.x, inside.y, 0.004), "#e2dcc8 r0.9"), Vector3(0, 0, 0.005), _hung)
	var picture := SurfaceTool.new()
	picture.begin(Mesh.PRIMITIVE_TRIANGLES)
	picture.set_material(_paint(true))
	_quad(picture, [Vector3(-size.x / 2, size.y / 2, 0.0078), Vector3(size.x / 2, size.y / 2, 0.0078), Vector3(size.x / 2, -size.y / 2, 0.0078), Vector3(-size.x / 2, -size.y / 2, 0.0078)],
			[_spot(0, 0), _spot(1, 0), _spot(1, 1), _spot(0, 1)])
	part(picture.commit(), Vector3.ZERO, _hung)
	part(_frame(inside / 2.0), Vector3.ZERO, _hung)
	# The plate stays on the wall while the frame tilts.
	var at := Vector3(0, -inside.y / 2.0 - FRAME[-1].x - 0.035 - PLATE.y / 2.0, 0.0)
	part(Blocks.rounded_mesh(Vector3(PLATE.x, PLATE.y, 0.004), 0.0015, "#c2bfb4 r0.45 m0.3"), at)
	var title := words(String(_about.title).to_upper(), 0.0185, at + Vector3(0, 0.0105, 0.0045), Color("1c1b19"), "sign")
	title.visibility_range_end = 6.0
	_fit(title, PLATE.x - 0.022)
	var below := words("%s   %s" % [_about.year, _about.maker], 0.0135, at + Vector3(0, -0.0135, 0.0045), Color("2c2a27"), "sign_light")
	below.visibility_range_end = 6.0
	_fit(below, PLATE.x - 0.022)


## Makes words smaller until they fit.
func _fit(label: Label3D, wide: float) -> void:
	var length := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
	if length > wide:
		label.pixel_size *= wide / length


## Four lengths of the outline, mitred at the corners.
func _frame(half: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(BLACK))
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in FRAME.size() - 1:
			var near := FRAME[i]
			var far := FRAME[i + 1]
			_quad(tool, [turned * Vector3(-reach.x - far.x, reach.y + far.x, far.y), turned * Vector3(reach.x + far.x, reach.y + far.x, far.y),
					turned * Vector3(reach.x + near.x, reach.y + near.x, near.y), turned * Vector3(-reach.x - near.x, reach.y + near.x, near.y)],
					[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	return tool.commit()


func _build_sheet() -> void:
	var rest := 1.0 if behind.is_empty() else 1.0 - LIFTED
	part(_paper(0.0, rest, true), Vector3.ZERO, _hung)
	part(_fixings(rest < 1.0), Vector3.ZERO, _hung).visibility_range_end = SMALL_REACH
	if behind.is_empty():
		return
	# The lower part hangs in a chain, so that it rolls up.
	var tall := LIFTED / ROLLS
	var parent := _hung
	for i: int in ROLLS:
		var from := rest + tall * i
		var roll := pivot(Vector3(0, size.y * (0.5 - rest), 0.004) if i == 0 else Vector3(0, -size.y * tall, 0), parent)
		var strip := part(_paper(from, from + tall, false), Vector3(0, -size.y * (0.5 - from), 0), roll)
		strip.visibility_range_end = 0.0
		_rolls.append(roll)
		parent = roll
	_note = words(behind, 0.032, Vector3(0, size.y * (0.5 - rest - LIFTED * 0.42), 0.002), Color("4a4640"), "hand", _hung)
	_note.line_spacing = -8.0
	for line: String in behind.split("\n"):
		var length := _note.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _note.font_size).x * _note.pixel_size
		if length > size.x * 0.88:
			_note.pixel_size *= size.x * 0.88 / length
	_note.visible = false
	var deep := size.y * 0.16
	_lift = handle("Lift the corner", Vector3(size.x * 0.4, deep, 0.06), Vector3(size.x * 0.32, -size.y / 2.0 + deep / 2.0, 0.03), func(_by: Player) -> void: lift())


## Part of the sheet, between two heights counted down from 0 to 1. The corners of a
## whole one stand off the wall a little.
func _paper(from: float, to: float, is_curled: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint(false))
	var rows := maxi(roundi(DOWN * (to - from)), 1) if is_curled else 1
	var columns := ACROSS if is_curled else 1
	for row: int in rows:
		for column: int in columns:
			var spots: Array[Vector2] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				spots.append(Vector2(float(column + step.x) / columns, lerpf(from, to, float(row + step.y) / rows)))
			var corners: Array[Vector3] = []
			var places: Array[Vector2] = []
			for spot: Vector2 in spots:
				corners.append(Vector3((spot.x - 0.5) * size.x, (0.5 - spot.y) * size.y, _rise(spot) if is_curled else 0.0))
				places.append(_spot(spot.x, spot.y))
			_quad(tool, corners, places)
	if not is_curled: # Its back shows when it is rolled up.
		var back := SurfaceTool.new()
		back.begin(Mesh.PRIMITIVE_TRIANGLES)
		back.set_material(Blocks.material("#d5ccb4 r0.95"))
		var top := (0.5 - from) * size.y
		var low := (0.5 - to) * size.y
		_quad(back, [Vector3(size.x / 2, top, -0.0008), Vector3(-size.x / 2, top, -0.0008), Vector3(-size.x / 2, low, -0.0008), Vector3(size.x / 2, low, -0.0008)],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		return back.commit(tool.commit())
	return tool.commit()


func _rise(spot: Vector2) -> float:
	var out := (spot - Vector2(0.5, 0.5)).abs() * 2.0
	var corner := pow(out.x, 4.0) * pow(out.y, 6.0)
	var loose := 0.013 if spot.x > 0.5 and spot.y > 0.5 else 0.003
	return 0.0035 + 0.0015 * sin(spot.x * 5.0 + spot.y * 3.0) + (corner * loose if behind.is_empty() else 0.0)


## Steel pins, or yellowed tape across the corners.
func _fixings(only_top: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size / 2.0
	for way: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		if way.y < 0 and (only_top or (way.x > 0 and fixing == "pins")): # One corner has come loose.
			continue
		if fixing == "pins":
			var pin := Shapes.lathe(PackedVector2Array([Vector2(0.0055, 0.0), Vector2(0.0055, 0.0015), Vector2(0.004, 0.0032), Vector2(0.0, 0.0042)]), null, 10)
			tool.append_from(Shapes.loose(pin), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(way.x * (half.x - 0.016), way.y * (half.y - 0.016), 0.006)))
		else:
			var strip := BoxMesh.new()
			strip.size = Vector3(0.075, 0.022, 0.0006)
			tool.append_from(Shapes.loose(strip), 0, Transform3D(Basis(Vector3.BACK, -way.x * way.y * PI / 4.0), Vector3(way.x * (half.x - 0.004), way.y * (half.y - 0.004), 0.0085)))
	tool.set_material(Blocks.material("#aeb2b3 r0.3 m0.9" if fixing == "pins" else "#cdbf8f r0.45"))
	return tool.commit()


## Corners go clockwise as seen from the front.
static func _quad(tool: SurfaceTool, corners: Array[Vector3], places: Array[Vector2]) -> void:
	var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal)
		tool.set_uv(places[i])
		tool.add_vertex(corners[i])
