class_name PressedAlbum
extends ActivityStation
## The open album of pressed flowers. A and D turn its leaves.
##
## The origin is the middle of its spine, with the top of the pages toward -Z.

const PAGE := Vector2(0.2, 0.265)
const DOTS := Vector2i(720, 954)
const TURN_SECONDS := 0.5

## What is on each page: see plant_press.gd.
var pages: Array[Dictionary] = []
## The open pair of pages, counting from 0.
var spread := 0

var _left: MeshInstance3D
var _right: MeshInstance3D
var _turner: Node3D
var _front: MeshInstance3D
var _back: MeshInstance3D
var _sheets: Dictionary[int, SubViewport] = {}
var _tween: Tween


func _init() -> void:
	super()
	prompt = "Look through the album"
	event_name = &"item_read"
	hint = "[A] [D]  Turn pages"
	wants_mouse = true
	field_of_view = 40.0


func _ready() -> void:
	Blocks.add_shape(self, "Shape", Vector3(PAGE.x * 2.1, 0.06, PAGE.y * 1.08), Vector3(0, 0.03, 0))
	_solid(Vector3(PAGE.x * 2.0 + 0.02, 0.008, PAGE.y + 0.018), Vector3(0, 0.004, 0), "#5a2a26 r0.7")
	for side: float in [-1.0, 1.0]: # The rest of the leaves.
		_solid(Vector3(PAGE.x - 0.004, 0.008, PAGE.y - 0.004), Vector3(side * PAGE.x / 2.0, 0.012, 0), "#d9ceb2 r0.95")
	_left = _sheet(self, Vector3(-PAGE.x / 2.0, 0.0165, 0))
	_right = _sheet(self, Vector3(PAGE.x / 2.0, 0.0165, 0))
	_turner = Node3D.new()
	_turner.position.y = 0.0168
	add_child(_turner)
	_front = _sheet(_turner, Vector3(PAGE.x / 2.0, 0.0006, 0))
	_back = _sheet(_turner, Vector3(PAGE.x / 2.0, -0.0006, 0))
	_back.rotation.z = PI
	_turner.hide()
	view = Marker3D.new()
	view.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.44, 0))
	add_child(view)
	_settle()


func spreads() -> int:
	return ceili(pages.size() / 2.0)


## Opens the album at a pair of pages without turning any.
func open_at(new_spread: int) -> void:
	spread = clampi(new_spread, 0, spreads() - 1)
	for page: int in _sheets.keys(): # What they show may have changed.
		_sheets[page].queue_free()
	_sheets.clear()
	_settle()


func turn(step: int) -> bool:
	var next := spread + step
	if next < 0 or next >= spreads() or (_tween != null and _tween.is_running()):
		return false
	var low := mini(spread, next)
	_show_page(_left, low * 2)
	_show_page(_right, low * 2 + 3)
	_show_page(_front, low * 2 + 1)
	_show_page(_back, low * 2 + 2)
	spread = next
	_turner.show()
	_turner.rotation.z = 0.0 if step > 0 else PI
	Sounds.play(self, "page", Vector3.ZERO, -9.0, randf_range(0.8, 0.88))
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_turner, "rotation:z", PI if step > 0 else 0.0, TURN_SECONDS)
	_tween.tween_callback(_settle)
	return true


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		var click := event as InputEventMouseButton
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				turn(1 if click.position.x > get_viewport().get_visible_rect().size.x / 2.0 else -1)
			MOUSE_BUTTON_WHEEL_DOWN:
				turn(1)
			MOUSE_BUTTON_WHEEL_UP:
				turn(-1)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)


func _settle() -> void:
	_turner.hide()
	_show_page(_left, spread * 2)
	_show_page(_right, spread * 2 + 1)
	for page: int in _sheets.keys():
		if absi(page - spread * 2) > 5:
			_sheets[page].queue_free()
			_sheets.erase(page)


func _show_page(sheet: MeshInstance3D, page: int) -> void:
	if not _sheets.has(page):
		var paper := SubViewport.new()
		paper.size = DOTS
		paper.disable_3d = true
		paper.msaa_2d = Viewport.MSAA_4X
		paper.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(paper)
		paper.add_child(PressedPage.new(pages[page] if page < pages.size() else {}, page))
		_sheets[page] = paper
	var look := (sheet.mesh as PlaneMesh).material as StandardMaterial3D
	look.albedo_texture = _sheets[page].get_texture()
	look.emission_texture = look.albedo_texture


func _sheet(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = PAGE
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.85
	paper.emission_enabled = true # A little glow keeps small writing readable.
	paper.emission_energy_multiplier = 0.15
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = paper
	var made := Blocks.add_mesh(parent, "Sheet%d" % parent.get_child_count(), plane, at)
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return made


func _solid(size: Vector3, at: Vector3, material: String) -> void:
	Blocks.add_mesh(self, "Leaves%d" % get_child_count(), Blocks.rounded_mesh(size, 0.002, material), at).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
