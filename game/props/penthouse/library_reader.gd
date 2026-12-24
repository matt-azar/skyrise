extends ActivityStation
## A bound book, standing on a shelf or lying about. Using it opens it before
## the eyes, two pages at a time, and A and D turn them. The words are in
## data/documents/, with an even number of pages. A block may be a "plate",
## which library_plate.gd draws.
##
## Standing, its origin is the bottom of the spine. Lying, it is the middle of
## its underside, with the top of the cover toward -Z.

const Shelves := preload("res://game/props/penthouse/library_shelves.gd")
const Plate := preload("res://game/props/penthouse/library_plate.gd")
const LIFT_SECONDS := 0.45
const TURN_SECONDS := 0.4
const THICK := 0.034

var text := ""
var spine := ""
var cloth := "#5a1f1c"
var standing := false
## Lies open at the first pages even when nobody reads it, as on a stand.
var lies_open := false

var data: Dictionary = {}
var spread := 0

var _closed: Node3D
var _book: Node3D
var _turner: Node3D
var _faces: Dictionary[StringName, MeshInstance3D] = {}
var _sheets: Dictionary[int, SubViewport] = {}
var _tween: Tween
var _turn: Tween


func _init() -> void:
	super()
	event_name = &"item_read"
	wants_mouse = true
	hint = "[A] [D]  Turn pages      [Esc]  Put down"


func _ready() -> void:
	data = Document.find(text)
	if data.is_empty():
		push_error("No document called " + text)
		return
	var title: String = spine if not spine.is_empty() else String(data.get("name", "book"))
	prompt = "Read \"%s\"" % title
	var page := page_size()
	if standing:
		var size := Vector3(0.042, page.y + 0.012, 0.165)
		_closed = Shelves.single(self, title, cloth, size, Vector3.ZERO)
		Blocks.add_shape(self, "Shape", Vector3(0.05, size.y, 0.075), Vector3(0, size.y / 2.0, 0))
	else:
		_closed = Node3D.new()
		add_child(_closed)
		if not lies_open:
			_build_closed(title, page)
		Blocks.add_shape(self, "Shape", Vector3(page.x * (2.0 if lies_open else 1.0), 0.05, page.y), Vector3(0, 0.03, 0))
	if lies_open:
		spread = 1 # Past the title, where there is something to see.
		_open_up()
		_book.transform = _home()
		_closed.hide()
	Blocks.light_from_probes(self)


func page_size() -> Vector2:
	var shape: Array = data.get("size", [0.15, 0.21])
	return Vector2(shape[0], shape[1])


func turn(step: int) -> bool:
	var next := spread + step
	if player == null or next < 0 or next * 2 >= (data.pages as Array).size() or _is_moving():
		return false
	var low := mini(spread, next)
	_show(&"left", low * 2)
	_show(&"right", low * 2 + 3)
	_show(&"front", low * 2 + 1)
	_show(&"back", low * 2 + 2)
	spread = next
	_turner.show()
	_turner.rotation.z = 0.0 if step > 0 else PI
	Sounds.play(self, "page", Vector3.ZERO, -10.0, randf_range(0.92, 1.05))
	_turn = create_tween()
	_turn.tween_property(_turner, "rotation:z", PI if step > 0 else 0.0, TURN_SECONDS).set_trans(Tween.TRANS_SINE)
	_turn.tween_callback(_settle)
	return true


func _is_moving() -> bool:
	return _turn != null and _turn.is_running()


func _begin() -> void:
	_open_up()
	_closed.hide()
	enabled = false
	Sounds.play(self, "page", Vector3.ZERO, -12.0, 0.9)
	var page := page_size()
	var away := maxf(page.y, page.x * 2.0 / 1.7) * 0.57 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	var eye := global_transform.affine_inverse() * player.camera.global_transform
	var held := eye * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -away))
	_move(_book.transform if lies_open else _home(), held)


func _finish() -> void:
	if not is_inside_tree():
		return
	if _turn != null:
		_turn.kill()
	_settle()
	_move(_book.transform, _home())
	_tween.tween_callback(_put_down)


func _station_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif event is InputEventMouseButton and event.is_pressed():
		var click := event as InputEventMouseButton
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				turn(1 if click.position.x > get_viewport().get_visible_rect().size.x / 2.0 else -1)
			MOUSE_BUTTON_WHEEL_DOWN:
				turn(1)
			MOUSE_BUTTON_WHEEL_UP:
				turn(-1)
	elif event.is_action_pressed(&"interact") and not _is_moving() and not turn(1):
		leave()


## Where the open book is when it is about to become the closed one.
func _home() -> Transform3D:
	var page := page_size()
	if standing:
		return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, page.y / 2.0, -0.06))
	return Transform3D(Basis.IDENTITY, Vector3(0.0 if lies_open else -page.x / 2.0, 0.006, 0))


func _move(from: Transform3D, to: Transform3D) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(part: float) -> void:
		_book.transform = from.interpolate_with(to, part), 0.0, 1.0, LIFT_SECONDS)


func _put_down() -> void:
	enabled = true
	if lies_open:
		return
	_book.queue_free()
	_book = null
	_sheets.clear()
	_faces.clear()
	_closed.show()


func _settle() -> void:
	_turner.hide()
	_show(&"left", spread * 2)
	_show(&"right", spread * 2 + 1)
	for page: int in range(maxi(spread * 2 - 2, 0), mini(spread * 2 + 4, (data.pages as Array).size())):
		_picture(page) # Ready before the page turns.


func _build_closed(title: String, page: Vector2) -> void:
	var board := Vector3(page.x + 0.008, 0.003, page.y + 0.01)
	for y: float in [0.0015, THICK - 0.0015]:
		Blocks.add_mesh(_closed, "Board", Blocks.rounded_mesh(board, 0.0012, cloth + " r0.65"), Vector3(0, y, 0))
	Blocks.add_mesh(_closed, "Back", Blocks.rounded_mesh(Vector3(0.006, THICK, board.z), 0.0028, cloth + " r0.65"), Vector3(-board.x / 2.0, THICK / 2.0, 0))
	Blocks.add_mesh(_closed, "Pages", Blocks.box_mesh(Vector3(page.x - 0.004, THICK - 0.006, page.y - 0.004), "#cdbd97 r0.9"), Vector3(-0.001, THICK / 2.0, 0))
	var gilt := "#a98646 r0.4 m0.6"
	for side: float in [-1.0, 1.0]:
		Blocks.add_mesh(_closed, "Line", Blocks.box_mesh(Vector3(page.x - 0.022, 0.0004, 0.0012), gilt), Vector3(0, THICK + 0.0001, side * (page.y / 2.0 - 0.012)))
		Blocks.add_mesh(_closed, "Line", Blocks.box_mesh(Vector3(0.0012, 0.0004, page.y - 0.024), gilt), Vector3(side * (page.x / 2.0 - 0.011), THICK + 0.0001, 0))
	var words := Label3D.new()
	words.text = title
	words.font = Lettering.font("deco")
	words.font_size = 64
	words.pixel_size = page.x * 0.1 / 64.0
	words.outline_size = 0
	words.shaded = true
	words.modulate = Color("e2c27a")
	words.width = page.x * 0.78 / words.pixel_size
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.rotation.x = -PI / 2.0
	words.position = Vector3(0, THICK + 0.0008, -page.y * 0.12)
	_closed.add_child(words)


func _open_up() -> void:
	if _book != null:
		return
	var page := page_size()
	_book = Node3D.new()
	_book.name = "Open"
	add_child(_book)
	Blocks.add_mesh(_book, "Boards", Blocks.rounded_mesh(Vector3(page.x * 2.0 + 0.014, 0.003, page.y + 0.01), 0.0012, cloth + " r0.65"), Vector3(0, -0.0045, 0))
	for side: float in [-1.0, 1.0]:
		Blocks.add_mesh(_book, "Block", Blocks.box_mesh(Vector3(page.x - 0.001, 0.0056, page.y), "#cdbd97 r0.9"), Vector3(side * page.x / 2.0, -0.0002 - 0.0028, 0))
	_face(&"left", _book, Vector3(-page.x / 2.0, 0, 0))
	_face(&"right", _book, Vector3(page.x / 2.0, 0, 0))
	_turner = Node3D.new()
	_book.add_child(_turner)
	_face(&"front", _turner, Vector3(page.x / 2.0, 0.0006, 0))
	_face(&"back", _turner, Vector3(page.x / 2.0, -0.0006, 0))
	_faces[&"back"].rotation.z = PI
	Blocks.light_from_probes(_book)
	_settle()


func _face(id: StringName, parent: Node3D, at: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = page_size()
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.6
	paper.emission_enabled = true # A little glow keeps small print readable.
	paper.emission_energy_multiplier = 0.2
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = paper
	_faces[id] = Blocks.add_mesh(parent, String(id).capitalize(), plane, at)


func _show(id: StringName, page: int) -> void:
	var paper := (_faces[id].mesh as PlaneMesh).material as StandardMaterial3D
	paper.albedo_texture = _picture(page)
	paper.emission_texture = paper.albedo_texture


func _picture(page: int) -> ViewportTexture:
	if not _sheets.has(page):
		var sheet := SubViewport.new()
		sheet.size = DocumentPage.pixels(data)
		sheet.disable_3d = true
		sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		_book.add_child(sheet)
		var words := DocumentPage.new(data, page)
		sheet.add_child(words)
		var blocks: Array = data.pages[page]
		for i: int in blocks.size():
			if (blocks[i] as Dictionary).has("plate"):
				var plate := Plate.new()
				plate.kind = blocks[i].plate
				plate.custom_minimum_size = plate.wanted_size()
				words.column.add_child(plate)
				words.column.move_child(plate, i)
		sheet.add_child(_fold(page, sheet.size))
		_sheets[page] = sheet
	return _sheets[page].get_texture()


## The shadow where a page runs into the spine, and a faint one at its edge.
func _fold(page: int, size: Vector2) -> TextureRect:
	var shade := Gradient.new()
	shade.offsets = PackedFloat32Array([0.0, 0.05, 0.16, 0.96, 1.0])
	shade.colors = PackedColorArray([Color(0.12, 0.07, 0.03, 0.75), Color(0.2, 0.12, 0.06, 0.3), Color(0.2, 0.12, 0.06, 0.0), Color(0.2, 0.12, 0.06, 0.0), Color(0.2, 0.12, 0.06, 0.18)])
	var texture := GradientTexture2D.new()
	texture.gradient = shade
	texture.width = 256
	texture.height = 4
	var fold := TextureRect.new()
	fold.texture = texture
	fold.flip_h = page % 2 == 0
	fold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fold.size = size
	return fold
