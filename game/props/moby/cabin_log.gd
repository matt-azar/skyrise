class_name MobyCabinLog
extends Prop
## The ship's log, open on its sloping desk. It shows what Pequod.enter has put
## in it, as it happens. The desk is the prop's boxes; the book is made here.

const HEIGHT := 1.0 ## Of the middle of the book, above the ground.
const SLOPE := 0.33
const BOOK := Vector2(0.7, 0.474)

var page: MobyCabinLogPage

var _station: PropStation
var _view: SubViewport
var _book: Node3D
var _seen := 0


func _ready() -> void:
	_book = pivot(Vector3(0, HEIGHT, 0.02))
	_book.rotation.x = SLOPE
	page = MobyCabinLogPage.new()
	page.size = MobyCabinLogPage.PIXELS
	_view = SubViewport.new()
	_view.size = Vector2i(MobyCabinLogPage.PIXELS)
	_view.disable_3d = true
	add_child(_view)
	_view.add_child(page)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _view.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _view.get_texture()
	paper.emission_energy_multiplier = 0.12
	paper.roughness = 0.85
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	part(_open_leaves(paper), Vector3(0, 0.012, 0), _book)
	part(HotelParts.merge([
		HotelParts.box(BOOK.x + 0.03, 0.01, BOOK.y + 0.024, 0, 0, 0, "#3a2418 r0.6", 0.004),
		HotelParts.box(BOOK.x - 0.01, 0.017, BOOK.y - 0.006, 0, 0.008, 0, "#c9b98f r0.95"),
		HotelParts.box(0.012, 0.0015, BOOK.y + 0.11, 0.015, 0.043, 0.055, "#6e2a22 r0.8"),
	]), Vector3.ZERO, _book)
	var normal := Vector3(0, cos(SLOPE), sin(SLOPE))
	var middle := Vector3(0, HEIGHT + 0.03, 0.03)
	_station = station("Read the ship's log", "", Vector3(0.76, 0.12, 0.5), middle, middle + normal * 0.47, middle)
	_station.field_of_view = 60.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1)
		elif event.is_action_pressed(&"interact") and not turn(1):
			_station.leave())
	_station.began.connect(func() -> void: sound("page", Vector3(0, HEIGHT, 0), -14.0))
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var ship := Pequod.of(self)
	if ship == null:
		_draw_pages()
		return
	ship.changed.connect(_written)
	ship.restored.connect(_opened)
	_opened()


## Open at the last thing written.
func _opened() -> void:
	page.entries = Pequod.of(self).entries()
	_seen = page.entries.size()
	page.spread = MobyCabinLogPage.spreads(page.entries.size()) - 1
	_draw_pages()


func _written() -> void:
	var before := _seen
	_opened()
	if _seen > before and global_position.distance_to(get_viewport().get_camera_3d().global_position) < 9.0:
		sound("moby_cabin_quill", Vector3(0, HEIGHT, 0), -8.0)


func turn(step: int) -> bool:
	var next := page.spread + step
	if next < 0 or next >= MobyCabinLogPage.spreads(page.entries.size()):
		return false
	page.spread = next
	sound("page", Vector3(0, HEIGHT, 0), -10.0, randf_range(0.85, 0.95))
	_draw_pages()
	return true


func _draw_pages() -> void:
	var many := MobyCabinLogPage.spreads(page.entries.size()) > 1
	_station.say_hint(("[A] [D]  Turn the leaves      " if many else "") + "[Esc]  Leave")
	page.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Two leaves that rise from the gutter and fall to the edges.
func _open_leaves(paper: Material) -> ArrayMesh:
	const STEPS := 28
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paper)
	for i: int in STEPS + 1:
		var u := float(i) / STEPS
		var out := absf(u - 0.5) * 2.0
		var rise := 0.012 + 0.03 * sqrt(out) * (1.0 - out * 0.72)
		for v: float in [0.0, 1.0]:
			tool.set_uv(Vector2(u, v))
			tool.add_vertex(Vector3((u - 0.5) * BOOK.x, rise, (v - 0.5) * BOOK.y))
	for i: int in STEPS:
		var a := i * 2
		for index: int in [a, a + 2, a + 1, a + 2, a + 3, a + 1]:
			tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
