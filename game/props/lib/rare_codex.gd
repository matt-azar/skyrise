class_name LibRareCodex
extends Prop
## A manuscript lying open in its cradle, with real pages to turn and look into.
## Its pages are pictures in art/grand_library/rare/<codex>.zip and its openings
## are in data/grand_library/rare_<codex>.json, both from tools/assets/lib_rare.py.
## The pictures are unpacked on another thread. Only three openings are kept
## while it is read, and one small one otherwise.

const PAGES := "res://art/grand_library/rare/%s.zip"
const OPENINGS := "res://data/grand_library/rare_%s.json"
const TURN := 0.75 ## Seconds.
const FIELD := 40.0
const DEEP := 7.0 ## How far one can look into a page.
const SMALL := 520 ## Dots of a page's height while nobody reads it.

@export var codex := "belles"
## Degrees that the cradle leans toward the reader, and how high it stands.
@export var lean := 14.0
@export var high := 0.0
## Shows the reader's lamp.
@export var lit := true

var opening := 0
var about: Dictionary = {}

var _station: PropStation
var _body: Node3D
var _left: ShaderMaterial
var _right: ShaderMaterial
var _leaf: ShaderMaterial
var _leaf_node: MeshInstance3D
var _piles: Array[MeshInstance3D] = []
var _page := Vector2(0.2, 0.3)
var _thick := 0.05
var _pictures: Dictionary[String, Texture2D] = {}
var _asked: Dictionary[String, bool] = {}
var _jobs: Array[int] = []
var _turning := 0.0 # Seconds left.
var _way := 1 # 1 when the leaf goes from right to left.
var _zoom := 0.0
var _zoom_goal := 0.0
var _look := Vector2.ZERO
var _look_goal := Vector2.ZERO
var _light: OmniLight3D
var _stare := 0.0
var _seen: Dictionary[int, bool] = {}
var _word_read := false

static var _sheet: ArrayMesh


## Reads what needs no scene tree. FloorManager calls it on another thread.
func prepare() -> void:
	if about.is_empty():
		about = JSON.parse_string(FileAccess.get_file_as_string(OPENINGS % codex))


func _ready() -> void:
	remember()
	prepare()
	_page = Vector2(about.page[0], about.page[1])
	_thick = float(about.thick) * 0.5
	_body = pivot(Vector3(0, high, 0))
	_body.name = "Body"
	_body.rotation.x = deg_to_rad(lean)
	_cradle()
	_left = _paint(1.0)
	_right = _paint(0.0)
	_leaf = _paint(0.0)
	for paint: ShaderMaterial in [_right, _left, _leaf]:
		var node := part(_flat(), Vector3(0, 0.012, 0), _body)
		node.material_override = paint
		node.custom_aabb = AABB(Vector3(-_page.x, -0.02, -_page.y), Vector3(_page.x * 2.0, _page.x + 0.1, _page.y * 2.0))
		node.visibility_range_end = 0.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if paint == _leaf:
			_leaf_node = node
	_leaf_node.visible = false
	var away := _page.y * 1.62
	_station = station("Read %s" % _title(), "[A] [D]  Turn the leaf     [W] [S]  Look closer     [Mouse]  Look about", Vector3(_page.x * 2.05, 0.09, _page.y * 1.02), Vector3.ZERO, Vector3.UP, Vector3.ZERO)
	_station.get_parent().remove_child(_station)
	_body.add_child(_station)
	_station.position = Vector3(0, 0.03, 0)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, away, 0))
	_station.field_of_view = FIELD
	_station.wants_mouse = true
	_station.event_name = &"item_read"
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_event)
	if lit:
		_light = lamp(Vector3(-_page.x * 0.9, _page.y * 1.3, -_page.y * 0.5), Color("ffdcae"), 0.5, 1.5, _body)
		_light.visible = false
	set_process(false)
	FloorManager.when_complete(_show_small)


func _title() -> String:
	var name_ := String(about.title)
	return name_[0].to_lower() + name_.substr(1)


func capture() -> Dictionary:
	return {"opening": opening, "word": _word_read, "seen": _seen.keys()}


func restore(state: Dictionary) -> void:
	opening = clampi(int(state.get("opening", 0)), 0, count() - 1)
	_word_read = bool(state.get("word", false))
	for number: Variant in state.get("seen", []):
		_seen[int(number)] = true
	if is_node_ready():
		_show_small()


func count() -> int:
	return (about.openings as Array).size()


func is_turning() -> bool:
	return _turning > 0.0


## How many openings the player has looked at.
func seen() -> int:
	return _seen.size()


# Turning

## Turns one leaf on, or back with -1. False at the end of the book.
func turn(step: int) -> bool:
	if is_turning() or opening + step < 0 or opening + step >= count():
		return false
	var before := opening
	opening += step
	_way = -step if about.get("backward", false) else step
	var old: Dictionary = about.openings[before]
	var new: Dictionary = about.openings[opening]
	_want()
	if _way > 0: # Off the right pile, over, and down on the left.
		_dress(_leaf, true, old, "right")
		_dress(_leaf, false, new, "left")
		_dress(_right, true, new, "right")
	else:
		_dress(_leaf, false, old, "left")
		_dress(_leaf, true, new, "right")
		_dress(_left, false, new, "left")
	_turning = TURN
	_leaf.set_shader_parameter(&"turn", 0.0 if _way > 0 else 1.0)
	_leaf_node.visible = true
	set_process(true)
	sound("lib_rare_parchment", Vector3(0, high, 0), -7.0, randf_range(0.9, 1.1))
	return true


func _settle() -> void:
	_turning = 0.0
	_leaf_node.visible = false
	_pile()
	_dress_all()
	if _station.in_use():
		_tell()
	else:
		set_process(false)


func _tell() -> void:
	_seen[opening] = true
	var words_: String = about.openings[opening].get("say", "")
	if words_.is_empty():
		Captions.hush(self)
	else:
		Captions.say(self, words_, 4.0 + words_.length() * 0.05)


# Reading

func _begin() -> void:
	Hands.of(_station.player) # So that F has a meaning before anything was carried.
	_zoom_goal = 0.0
	_zoom = 0.0
	_look = Vector2.ZERO
	_look_goal = Vector2.ZERO
	if _light != null:
		_light.visible = true
	_want()
	set_process(true)
	if _seen.is_empty():
		Captions.say(self, "%s. %s" % [about.title, about.line], 7.0)
		_seen[opening] = true
	else:
		_tell()


func _end() -> void:
	if _light != null:
		_light.visible = false
	Captions.hush(self)
	if not is_inside_tree():
		return
	if is_turning():
		_settle()
	set_process(false)
	_show_small()


func _event(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var size := get_viewport().get_visible_rect().size
		_look_goal = ((event as InputEventMouseMotion).position / size * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_closer(0.12)
			MOUSE_BUTTON_WHEEL_DOWN:
				_closer(-0.12)
			MOUSE_BUTTON_LEFT:
				_zoom_goal = 0.55 if _zoom_goal < 0.3 else 0.0
	elif event.is_action_pressed(&"right"):
		_go(1)
	elif event.is_action_pressed(&"left"):
		_go(-1)


func _closer(by: float) -> void:
	_zoom_goal = clampf(_zoom_goal + by, 0.0, 1.0)


## A turn to the right, on the page: in a book that opens from the other side that is back.
func _go(side: int) -> void:
	if not turn(-side if about.get("backward", false) else side) and not is_turning():
		sound("lib_rare_parchment", Vector3(0, high, 0), -16.0, 0.7)


func _process(delta: float) -> void:
	if _turning > 0.0:
		_turning = maxf(_turning - delta, 0.0)
		var part_ := smoothstep(0.0, 1.0, 1.0 - _turning / TURN)
		_leaf.set_shader_parameter(&"turn", part_ if _way > 0 else 1.0 - part_)
		if _turning <= 0.0:
			_settle()
	if not _station.in_use():
		return
	_closer((Input.get_action_strength(&"forward") - Input.get_action_strength(&"back")) * delta * 0.7)
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	stick += Vector2(float(Input.is_physical_key_pressed(KEY_KP_6)) - float(Input.is_physical_key_pressed(KEY_KP_4)), 0)
	_look_goal = (_look_goal + stick * delta * 0.9).clampf(-1.0, 1.0)
	_zoom = lerpf(_zoom, _zoom_goal, 1.0 - exp(-7.0 * delta))
	var still := _look.distance_to(_look_goal) < 0.02
	_look = _look.lerp(_look_goal, 1.0 - exp(-9.0 * delta))
	var times := pow(DEEP, _zoom)
	_station.field_of_view = rad_to_deg(2.0 * atan(tan(deg_to_rad(FIELD / 2.0)) / times))
	var free := 1.0 - 1.0 / times
	var at := Vector2(_look.x * _page.x, _look.y * _page.y / 2.0) * free
	_station.view.position = Vector3(at.x, _page.y * 1.62, at.y)
	_stare = _stare + delta if still and _zoom > 0.6 and not is_turning() else 0.0
	if codex == "voynich" and not _word_read and seen() >= 5 and _stare > 5.0:
		_word_read = true
		Captions.say(self, "For a moment one word of this is plain. It says “stay.” You look again, and it is only ink.", 7.0)


# Pictures

func _names(number: int) -> Array[String]:
	var found: Array[String] = []
	if number >= 0 and number < count():
		for key: String in ["left", "right", "wide"]:
			var name_: String = about.openings[number].get(key, "")
			if not name_.is_empty():
				found.append(name_)
	return found


## Fetches the pictures of this opening and the ones beside it, and forgets the rest.
func _want() -> void:
	var needed: Array[String] = []
	for number: int in [opening, opening + 1, opening - 1]:
		needed.append_array(_names(number))
	for name_: String in _pictures.keys():
		if name_ not in needed:
			_pictures.erase(name_)
	for name_: String in needed:
		if not _pictures.has(name_) or _pictures[name_].get_height() <= SMALL:
			_ask(name_, 0)


func _show_small() -> void:
	if not is_inside_tree():
		return
	_pictures.clear()
	for name_: String in _names(opening):
		_ask(name_, SMALL)
	_pile()
	_dress_all()


func _ask(name_: String, tall: int) -> void:
	var key := "%s:%d" % [name_, tall]
	if _asked.has(key):
		return
	_asked[key] = true
	_jobs.append(WorkerThreadPool.add_task(_unpack.bind(name_, tall)))


## On another thread.
func _unpack(name_: String, tall: int) -> void:
	var file := ZIPReader.new()
	var image := Image.new()
	if file.open(PAGES % codex) == OK:
		image.load_webp_from_buffer(file.read_file(name_ + ".webp"))
		file.close()
	if not image.is_empty():
		if tall > 0:
			image.resize(roundi(image.get_width() * float(tall) / image.get_height()), tall, Image.INTERPOLATE_BILINEAR)
		image.generate_mipmaps()
	_came.call_deferred(name_, tall, image)


func _came(name_: String, tall: int, image: Image) -> void:
	_asked.erase("%s:%d" % [name_, tall])
	if image.is_empty() or not is_inside_tree():
		return
	var reading := _station.in_use()
	if reading == (tall > 0): # The reader came or left meanwhile.
		if not (reading and not _pictures.has(name_)):
			return
	_pictures[name_] = ImageTexture.create_from_image(image)
	_dress_all()


func _exit_tree() -> void:
	for job: int in _jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()


## Gives a leaf the picture of one side of an opening.
func _dress(paint: ShaderMaterial, front: bool, one: Dictionary, side: String) -> void:
	var wide: String = one.get("wide", "")
	var name_: String = wide if not wide.is_empty() else one.get(side, "")
	var picture: Texture2D = _pictures.get(name_)
	var which := "front" if front else "back"
	paint.set_shader_parameter("has_" + which, 0.0 if picture == null else 1.0)
	if picture != null:
		paint.set_shader_parameter(which, picture)
	paint.set_shader_parameter(which + "_part", Vector2(0, 1) if wide.is_empty() else Vector2(0, 0.5) if side == "left" else Vector2(0.5, 1))


func _dress_all() -> void:
	if is_turning():
		var old: Dictionary = about.openings[opening - (_way if not about.get("backward", false) else -_way)]
		var new: Dictionary = about.openings[opening]
		_dress(_right, true, new if _way > 0 else old, "right")
		_dress(_left, false, old if _way > 0 else new, "left")
		_dress(_leaf, true, old if _way > 0 else new, "right")
		_dress(_leaf, false, new if _way > 0 else old, "left")
		return
	_dress(_right, true, about.openings[opening], "right")
	_dress(_left, false, about.openings[opening], "left")


# The book itself

func _paint(turned: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/lib/rare_page.gdshader") as Shader
	paint.set_shader_parameter(&"page", _page)
	paint.set_shader_parameter(&"turn", turned)
	return paint


## The heaps of leaves on both sides, by how far the book is read.
func _pile() -> void:
	var read := (opening + 0.5) / count()
	if about.get("backward", false):
		read = 1.0 - read
	var heaps := Vector2(_thick * (0.18 + 0.64 * read), _thick * (0.82 - 0.64 * read))
	for paint: ShaderMaterial in [_left, _right, _leaf]:
		paint.set_shader_parameter(&"heaps", heaps)
	for i: int in 2:
		_piles[i].scale.y = heaps[i]


func _cradle() -> void:
	var cloth := "%s r0.6" % String(about.cloth)
	var pieces: Array[Array] = []
	var felt := "#d8cdb2 r1"
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(_page.x + 0.01, 0.006, _page.y + 0.014), 0.002, cloth), Vector3(side * (_page.x / 2.0 + 0.007), 0.006, 0)])
		pieces.append([Ironwork.box(Vector3(_page.x * 0.92, 0.05, _page.y * 0.92), 0.012, felt), Vector3(side * (_page.x / 2.0 + 0.02), -0.022, 0)])
	pieces.append([Ironwork.box(Vector3(0.034, 0.005, _page.y + 0.014), 0.0, cloth), Vector3(0, 0.004, 0)])
	var body := part(Ironwork.join(pieces), Vector3.ZERO, _body)
	body.visibility_range_end = 0.0
	for side: float in [-1.0, 1.0]: # Each is a unit high, about its foot, and is scaled to its heap.
		var pile := part(_block(Vector3(_page.x - 0.012, 0.96, _page.y - 0.003)), Vector3(side * (_page.x / 2.0 + 0.0045), 0.0095, 0), _body)
		pile.visibility_range_end = 0.0
		_piles.append(pile)
	Blocks.light_from_probes(body)


func _block(size: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.append_from(Blocks.box_mesh(size, "#cdbd96 r0.95"), 0, Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2.0, 0)))
	tool.set_material(Blocks.material("#cdbd96 r0.95"))
	return tool.commit()


## One flat sheet, a page wide and high, shared by all.
static func _flat() -> ArrayMesh:
	if _sheet != null:
		return _sheet
	const ACROSS := 28
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in ACROSS + 1:
		var x := pow(float(i) / ACROSS, 1.35)
		for k: int in 2:
			points.append(Vector3(x, 0, k - 0.5))
			normals.append(Vector3.UP)
			uvs.append(Vector2(x, k))
		if i < ACROSS:
			var a := i * 2
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	_sheet = ArrayMesh.new()
	_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _sheet
