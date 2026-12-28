class_name LibOpenBook
extends Prop
## A book of the library lying open: on a lectern, a table or in a case. It shows the
## pages at the reader's ribbon, or at a place of its own, and E reads it.
##
## `book` is an id from the catalog. `show_book(id, place)` changes it from a script.
## Its origin is the middle of its underside, or of what it lies on: `high` and `out`
## move it up and forward, and `lean` tips it toward the reader.

const GROUP := &"lib_open_books"
const PIXELS := Vector2i(1400, 1000)
const SETTLE := 0.42
const BENDS := 12
const SEEN_FROM := 9.0 ## Pages are set once the player is this near, so that arriving costs nothing.

@export var book := ""
## Degrees that the book leans back.
@export var lean := 0.0
@export var high := 0.0
@export var out := 0.0
## The width of a page, in meters.
@export var page := 0.2
## The chapter it lies open at while it has no ribbon, counted from 0.
@export var chapter := 0

## The place it was told to show, or nothing to follow the ribbon.
var place: Dictionary = {}
var reader: LibReader

var _station: PropStation
var _sheet: SubViewport
var _leaves: Array[LibLeaf] = []
var _body: Node3D
var _shape := ""
var _waiting := false
var _watch: Timer
var _ahead := 0 ## Pages that `place` still has to move on.
var _setting: Setting
var _task := 0


## Two pages being set, away from the main thread. It must not touch the scene tree.
class Setting extends RefCounted:
	var id := ""
	var size := 1
	var here: Dictionary = {} ## The place to open at.
	var ahead := 0
	var chapter := -1 ## Where it lies open if `here` is in no chapter.
	var pages: LibPages
	var spread := 0 ## The page on the left.

	func run() -> void:
		if pages == null:
			pages = LibPages.new(id, size)
		if ahead > 0:
			here = pages.further(here, ahead)
		elif chapter >= 0 and int(here.get("chapter", -1)) < 0:
			here = {"chapter": mini(chapter, pages.chapters.size() - 1), "block": 0, "at": 0}
		spread = pages.page_of(here) / 2 * 2
		pages.runs(spread) # The two may belong to different chapters.
		pages.runs(spread + 1)


func _ready() -> void:
	add_to_group(GROUP)
	_body = pivot(Vector3(0, high, out))
	_body.rotation.x = deg_to_rad(lean)
	var tall := page * PIXELS.y * 2.0 / PIXELS.x
	var away := page * 2.6
	var normal := _body.basis * Vector3.UP
	var middle := _body.position + normal * 0.02
	_station = station("Read", "", Vector3(page * 2.1, 0.08, tall * 1.05), middle, middle + normal * away, middle)
	_station.basis = _body.basis
	_station.view.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, away, 0))
	_station.field_of_view = 40.0
	_station.wants_mouse = true
	_station.began.connect(_begin)
	_watch = Timer.new()
	_watch.wait_time = 0.4
	_watch.timeout.connect(_look_around)
	add_child(_watch)
	set_process(false)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(refresh)
	refresh()


## Lays another book here, or none for "". With a place it shows those pages and not the ribbon's.
## With `ahead` it lies open that many pages further on, and `place` says where once `is_drawn`.
func show_book(id: String, new_place: Dictionary = {}, ahead := 0) -> void:
	book = id
	place = new_place
	_ahead = ahead
	refresh()


## Draws the pages again, once somebody is near enough to see them.
func refresh() -> void:
	if _station == null:
		return
	visible = not book.is_empty()
	_station.enabled = visible
	_station.collision_layer = Interactable.LAYER if visible else 0
	if not visible:
		return
	_station.prompt = "Read %s" % LibBooks.entry(book, self).get("title", "the book")
	_waiting = true
	if _shape.is_empty():
		_shape_leaves(0.5, LibBooks.entry(book, self), null)
	_look_around()
	if _waiting and _watch.is_inside_tree():
		_watch.start()


func _look_around() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null and camera.global_position.distance_to(global_position) < SEEN_FROM:
		_begin_setting()


## Has the pages set on another thread, which takes some 30 ms. `_process` waits for them.
func _begin_setting() -> void:
	_watch.stop()
	if _setting != null: # `_process` starts again once that one is done.
		return
	_waiting = false
	_setting = Setting.new()
	var ribbon := LibReader.ribbon(book, self)
	_setting.id = book
	_setting.here = place if not place.is_empty() else ribbon
	_setting.size = int(_setting.here.get("size", ribbon.get("size", 1)))
	_setting.ahead = _ahead
	_setting.chapter = chapter if place.is_empty() else -1
	if book.begins_with(LibBooks.OWN): # Its words are in the scene tree, which other threads can't read.
		_setting.pages = LibPages.new(book, _setting.size, self)
	_task = WorkerThreadPool.add_task(_setting.run, true, "Setting an open book")
	set_process(true)


func _process(_delta: float) -> void:
	if _setting == null:
		set_process(false)
		return
	if not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	var done := _setting
	_setting = null
	set_process(false)
	if _waiting: # Another book or place was asked for meanwhile.
		refresh()
		return
	if _ahead > 0:
		place = done.here
		_ahead = 0
	_show_pages(done)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _setting != null:
		WorkerThreadPool.wait_for_task_completion(_task)
		_setting = null


func _show_pages(done: Setting) -> void:
	var pages := done.pages
	if _sheet == null:
		_sheet = SubViewport.new()
		_sheet.size = PIXELS
		_sheet.disable_3d = true
		_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
		SecondView.start_dark(_sheet)
		add_child(_sheet)
		for i: int in 2:
			var leaf := LibLeaf.new(pages)
			leaf.page = -1
			leaf.position.x = PIXELS.x / 2.0 * i
			leaf.size = Vector2(PIXELS.x / 2.0, PIXELS.y)
			leaf.drawn.connect(func() -> void: _sheet.render_target_update_mode = SubViewport.UPDATE_ONCE)
			_sheet.add_child(leaf)
			_leaves.append(leaf)
	for i: int in 2:
		_leaves[i].book = pages
		_leaves[i].show_page(done.spread + i)
		_leaves[i].queue_redraw()
	_shape_leaves(clampf(float(done.spread) / pages.page_count(), 0.03, 0.97), pages.entry, pages)


## True once its pages can be seen.
func is_drawn() -> bool:
	return not _waiting and _setting == null and _sheet != null


func _begin() -> void:
	await get_tree().create_timer(SETTLE).timeout
	if not is_inside_tree() or not _station.in_use() or reader != null:
		return
	reader = LibReader.open(_station.player, book, {"chapter": chapter, "block": 0, "at": 0} if chapter > 0 else {})
	reader.closed.connect(_end)


func _end() -> void:
	reader = null
	if is_inside_tree():
		_station.leave()


## The boards, the two heaps of leaves with their bend, and the ribbon.
func _shape_leaves(read: float, entry: Dictionary, pages: LibPages) -> void:
	var step := roundi(read * 12.0)
	var name_of_shape := "%s %d %s" % [book, step, pages != null]
	if _shape == name_of_shape:
		return
	_shape = name_of_shape
	for old: Node in _body.get_children():
		old.queue_free()
	var tall := page * PIXELS.y * 2.0 / PIXELS.x
	var measure := LibBooks.size(entry)
	var deep := clampf(measure.z * 0.8 * page / measure.x, 0.008, 0.05)
	var cloth := "#%s r0.65" % LibBooks.cloth(entry).to_html(false)
	var boards: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		boards.append([Ironwork.box(Vector3(page + 0.008, 0.005, tall + 0.014), 0.002, cloth), Vector3(side * (page / 2.0 + 0.008), 0.0025, 0)])
	boards.append([Ironwork.box(Vector3(0.03, 0.004, tall + 0.014), 0.0, cloth), Vector3(0, 0.002, 0)])
	var foot := tall / 2.0
	boards.append([Ironwork.box(Vector3(0.006, 0.0012, 0.05), 0.0, "#2b4a8c r0.7"), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.004, 0.004, foot + 0.022))])
	part(Ironwork.join(boards), Vector3.ZERO, _body)
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.9
	if pages != null:
		paint.albedo_texture = _sheet.get_texture()
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paint.emission_enabled = true
		paint.emission_texture = _sheet.get_texture()
		paint.emission_energy_multiplier = 0.1
	else:
		paint.albedo_color = Color("e4d9bd")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var edges := SurfaceTool.new()
	edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	edges.set_material(Blocks.material("#cbb98f r0.95"))
	for side: int in 2:
		var heap := deep * (0.2 + 0.8 * (read if side == 0 else 1.0 - read))
		var way := -1.0 if side == 0 else 1.0
		for i: int in BENDS:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for k: int in 2:
				var t := float(i + k) / BENDS
				points.append(Vector3(t * page * way, 0.005 + _bend(t, heap), 0))
				var slope := (_bend(t + 0.01, heap) - _bend(t - 0.01, heap)) / (0.02 * page) * way
				normals.append(Vector3(-slope, 1, 0).normalized())
			var order := PackedInt32Array([1 - side, side]) # From left to right.
			var a := points[order[0]]
			var b := points[order[1]]
			var near := Vector3(0, 0, foot)
			for corner: Array in [[a - near, order[0]], [b - near, order[1]], [b + near, order[1]], [a - near, order[0]], [b + near, order[1]], [a + near, order[0]]]:
				var at: Vector3 = corner[0]
				tool.set_normal(normals[corner[1]])
				tool.set_uv(Vector2(0.5 + at.x / page / 2.0, 0.5 + at.z / tall))
				tool.add_vertex(at)
			for end: float in [1.0, -1.0]: # The head and the foot.
				var p := a + near * end
				var q := b + near * end
				var r := Vector3(q.x, 0.005, q.z)
				var s := Vector3(p.x, 0.005, p.z)
				edges.set_normal(Vector3(0, 0, end))
				for at: Vector3 in ([p, q, r, p, r, s] if end > 0.0 else [q, p, s, q, s, r]):
					edges.add_vertex(at)
		var far := Vector3(page * way, 0.005, 0)
		var top := far + Vector3.UP * _bend(1.0, heap)
		var to := Vector3(0, 0, foot) * -way
		edges.set_normal(Vector3(way, 0, 0))
		for at: Vector3 in [top - to, top + to, far + to, top - to, far + to, far - to]:
			edges.add_vertex(at)
	part(edges.commit(tool.commit()), Vector3.ZERO, _body)
	Blocks.light_from_probes(self)


## How high the top leaf is, from the spine at 0 to the edge at 1.
static func _bend(t: float, heap: float) -> float:
	return heap * (1.0 - exp(-maxf(t, 0.0) * 9.0)) + 0.006 * sin(clampf(t, 0.0, 1.0) * PI)
