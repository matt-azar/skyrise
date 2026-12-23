class_name Magazine
extends ActivityStation
## A magazine lying on a table. Using it picks it up, and its pages turn.
##
## The words and pictures come from data/magazines/<issue>.json. The origin is
## the middle of its underside, with the top of the cover toward -Z.

const PAGE := Vector2(0.21, 0.2753)
const THICKNESS := 0.006
const TURN_SECONDS := 0.45
const TILT := deg_to_rad(52)
const HELD_AT := Vector3(0, 0.3, 0.24)
const COVER := -1

@export var issue := ""

var data: Dictionary = {}
## The open pair of pages, counting from 0.
var spread := 0

var _closed: Node3D
var _book: Node3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _turner: Node3D
var _front: MeshInstance3D
var _back: MeshInstance3D
var _sheets: Dictionary[int, SubViewport] = {}
var _tween: Tween


func _init() -> void:
	super()
	prompt = "Read magazine"
	event_name = &"item_read"
	hint = "[A] [D]  Turn pages      [Esc]  Put down"
	wants_mouse = true


func _ready() -> void:
	data = Building.read_json("res://data/magazines/%s.json" % issue)
	prompt = "Read " + String(data.title).capitalize()
	spread = clampi(int(Save.section("stations").get(station_key(), 0)), 0, spreads() - 1)
	Blocks.add_shape(self, "Shape", Vector3(PAGE.x, 0.05, PAGE.y), Vector3(0, 0.025, 0))
	_closed = Node3D.new()
	_closed.name = "Closed"
	add_child(_closed)
	Blocks.add_mesh(_closed, "Pages", Blocks.box_mesh(Vector3(PAGE.x, THICKNESS, PAGE.y), "sill"),
			Vector3(0, THICKNESS / 2.0, 0))
	var cover := _sheet(_closed, "Cover", Vector3(0, THICKNESS + 0.0005, 0))
	_show_page(cover, COVER)
	_build_book()
	view = Marker3D.new()
	add_child(view)
	Blocks.light_from_probes(self)


func spreads() -> int:
	return floori((data.pages as Array).size() / 2.0)


func use(by: Player) -> void:
	# As near as the player's field of view allows with the whole page in sight.
	var away := PAGE.y * 0.58 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	var pose := _held_pose()
	view.transform = Transform3D(Basis(pose.basis.x, -pose.basis.z, pose.basis.y),
			pose.origin + pose.basis.y * away)
	super(by)


## Turns one page forward or back. Returns false at either end.
func turn(step: int) -> bool:
	var next := spread + step
	if player == null or next < 0 or next >= spreads() or _is_moving():
		return false
	var low := mini(spread, next)
	_show_page(_left, low * 2)
	_show_page(_right, low * 2 + 3)
	_show_page(_front, low * 2 + 1)
	_show_page(_back, low * 2 + 2)
	spread = next
	Save.section("stations")[station_key()] = spread
	_swing(0.0 if step > 0 else PI, PI if step > 0 else 0.0)
	_tween.chain().tween_callback(_settle)
	return true


func _begin() -> void:
	enabled = false
	_closed.hide()
	_book.show()
	_left.hide()
	_show_page(_right, spread * 2 + 1)
	_show_page(_front, COVER)
	_show_page(_back, spread * 2)
	_swing(0.0, PI)
	_tween.tween_method(_lift, 0.0, 1.0, TURN_SECONDS)
	_tween.chain().tween_callback(_settle)


func _finish() -> void:
	_left.hide()
	_show_page(_right, spread * 2 + 1)
	_show_page(_front, COVER)
	_show_page(_back, spread * 2)
	_swing(PI, 0.0)
	_tween.tween_method(_lift, 1.0, 0.0, TURN_SECONDS)
	_tween.chain().tween_callback(_put_down)


func _station_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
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


func _is_moving() -> bool:
	return _tween != null and _tween.is_running()


## The turning sheet lies on the right at 0 and on the left at PI.
func _swing(from: float, to: float) -> void:
	if _tween != null:
		_tween.kill()
	_turner.show()
	Sounds.play(self, "page", Vector3.ZERO, -10.0, randf_range(0.95, 1.05))
	_turner.rotation.z = from
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_turner, "rotation:z", to, TURN_SECONDS)


## Moves the book from the table (0) to the reader (1).
func _lift(amount: float) -> void:
	var table := Transform3D(Basis.IDENTITY, Vector3(-PAGE.x / 2.0, THICKNESS, 0))
	_book.transform = table.interpolate_with(_held_pose(), amount)


func _held_pose() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, TILT), HELD_AT)


func _settle() -> void:
	_turner.hide()
	_left.show()
	_show_page(_left, spread * 2)
	_show_page(_right, spread * 2 + 1)
	# Draw the neighbors now, so they are ready when the page turns.
	for page: int in range(spread * 2 - 2, spread * 2 + 4):
		if page >= 0 and page < (data.pages as Array).size():
			_picture(page)


func _put_down() -> void:
	_book.hide()
	_closed.show()
	enabled = true
	for sheet: MeshInstance3D in [_left, _right, _front, _back]:
		_show_page(sheet, COVER)
	for page: int in _sheets.keys():
		if page != COVER:
			_sheets[page].queue_free()
			_sheets.erase(page)


func _build_book() -> void:
	_book = Node3D.new()
	_book.name = "Book"
	add_child(_book)
	_book.hide()
	_left = _sheet(_book, "Left", Vector3(-PAGE.x / 2.0, 0, 0))
	_right = _sheet(_book, "Right", Vector3(PAGE.x / 2.0, 0, 0))
	_turner = Node3D.new()
	_book.add_child(_turner)
	_front = _sheet(_turner, "Front", Vector3(PAGE.x / 2.0, 0.0006, 0))
	_back = _sheet(_turner, "Back", Vector3(PAGE.x / 2.0, -0.0006, 0))
	_back.rotation.z = PI


func _sheet(parent: Node3D, id: String, at: Vector3) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = PAGE
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.4
	paper.emission_enabled = true # A little glow keeps small print readable.
	paper.emission_energy_multiplier = 0.3
	plane.material = paper
	return Blocks.add_mesh(parent, id, plane, at)


func _show_page(sheet: MeshInstance3D, page: int) -> void:
	var paper := (sheet.mesh as PlaneMesh).material as StandardMaterial3D
	paper.albedo_texture = _picture(page)
	paper.emission_texture = paper.albedo_texture


## Draws a page once and keeps it until the magazine is put down.
func _picture(page: int) -> ViewportTexture:
	if not _sheets.has(page):
		var sheet := SubViewport.new()
		sheet.size = MagazinePage.SIZE
		sheet.disable_3d = true
		sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(sheet)
		sheet.add_child(MagazinePage.new(data, page))
		_sheets[page] = sheet
	return _sheets[page].get_texture()
