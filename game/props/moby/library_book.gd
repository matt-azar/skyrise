class_name MobyLibraryBook
extends Prop
## Moby-Dick, lying open at the ribbon. Reading it opens the whole novel before
## the eyes. Every copy on the ship shares the one ribbon, which is kept.

const RIBBON := "library_ribbon"
const COPIES := &"moby_library_copies"
const PIXELS := Vector2i(1400, 1000)
const THICK := 0.028 ## Of the leaves on both sides together, for a page 0.24 wide.
const SETTLE := 0.42

## Degrees that the book leans back, and where it lies.
@export var lean := 0.0
@export var high := 0.0
@export var out := 0.0
## The width of a page, in meters.
@export var page := 0.24

var reader: MobyLibraryReader

var _station: PropStation
var _sheet: SubViewport
var _leaves: Array[MobyLibraryLeaf] = []
var _body: Node3D
var _shape := Vector2i(-1, -1)

static var _alone: Dictionary = {} # The ribbon, away from the ship, such as in a test of one prop.


func _ready() -> void:
	add_to_group(COPIES)
	_body = pivot(Vector3(0, high, out))
	_body.rotation.x = deg_to_rad(lean)
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_sheet)
	add_child(_sheet)
	for i: int in 2:
		var leaf := MobyLibraryLeaf.new(MobyLibraryPages.new(1))
		leaf.position.x = PIXELS.x / 2.0 * i
		leaf.size = Vector2(PIXELS.x / 2.0, PIXELS.y)
		leaf.drawn.connect(func() -> void: _sheet.render_target_update_mode = SubViewport.UPDATE_ONCE)
		_sheet.add_child(leaf)
		_leaves.append(leaf)
	var tall := page * PIXELS.y * 2.0 / PIXELS.x
	var away := 0.62
	var normal := _body.basis * Vector3.UP
	var middle := _body.position + normal * 0.02
	_station = station("Read Moby-Dick", "", Vector3(page * 2.1, 0.12, tall * 1.05), middle, middle + normal * away, middle)
	_station.basis = _body.basis
	_station.view.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, away, 0))
	_station.field_of_view = 40.0
	_station.wants_mouse = true
	_station.event_name = &"item_read"
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if reader != null:
			reader.handle(event))
	show_ribbon()
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(show_ribbon)


## The place the ribbon keeps: chapter, block, at and size.
func ribbon() -> Dictionary:
	var ship := Pequod.of(self)
	return (ship.memory if ship != null else _alone).get(RIBBON, {"chapter": -1, "block": 0, "at": 0, "size": 1})


func _keep() -> void:
	var place := reader.place().duplicate()
	place["size"] = reader.book.size
	var ship := Pequod.of(self)
	(ship.memory if ship != null else _alone)[RIBBON] = place


## Shows the ribbon's pages, and the leaves read lying on the left.
func show_ribbon() -> void:
	var place := ribbon()
	var book := MobyLibraryPages.new(int(place.get("size", 1)))
	var spread := book.page_of(place) / 2 * 2
	if int(place.get("chapter", -1)) < 0:
		spread = 0
	for i: int in 2:
		_leaves[i].book = book
		_leaves[i].show_page(spread + i)
		_leaves[i].queue_redraw()
	_shape_leaves(clampf(float(spread) / book.page_count(), 0.03, 0.97))


func _begin() -> void:
	Hands.of(_station.player) # So that F has a meaning before anything was carried.
	await get_tree().create_timer(SETTLE).timeout
	if not is_inside_tree() or not _station.in_use() or reader != null:
		return
	var place := ribbon()
	reader = MobyLibraryReader.new(MobyLibraryPages.new(int(place.get("size", 1))))
	add_child(reader)
	reader.open_at(place)
	reader.turned.connect(_keep)


func _end() -> void:
	if reader == null:
		return
	_keep()
	reader.close()
	reader = null
	if is_inside_tree():
		get_tree().call_group(COPIES, &"show_ribbon")


## The boards, the two heaps of leaves with their bend, and the ribbon.
func _shape_leaves(read: float) -> void:
	var step := roundi(read * 12.0)
	if _shape.x == step:
		return
	_shape.x = step
	for old: Node in _body.get_children():
		old.queue_free()
	var tall := page * PIXELS.y * 2.0 / PIXELS.x
	var deep := THICK * page / 0.24
	var leather := "#4a2a1c r0.6"
	var boards: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		boards.append([Ironwork.box(Vector3(page + 0.008, 0.005, tall + 0.014), 0.002, leather), Vector3(side * (page / 2.0 + 0.008), 0.0025, 0)])
	boards.append([Ironwork.box(Vector3(0.03, 0.004, tall + 0.014), 0.0, leather), Vector3(0, 0.002, 0)])
	var foot := tall / 2.0
	boards.append([Ironwork.box(Vector3(0.007, 0.0012, 0.05), 0.0, "#7c2f22 r0.7"), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.004, 0.004, foot + 0.022))])
	part(Ironwork.join(boards), Vector3.ZERO, _body)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _sheet.get_texture()
	paint.roughness = 0.9
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.emission_enabled = true
	paint.emission_texture = _sheet.get_texture()
	paint.emission_energy_multiplier = 0.1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var edges := SurfaceTool.new()
	edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	edges.set_material(Blocks.material("#cbb98f r0.95"))
	const BENDS := 12
	for side: int in 2:
		var heap := deep * (0.2 + 0.8 * (read if side == 0 else 1.0 - read))
		for i: int in BENDS:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for k: int in 2:
				var t := float(i + k) / BENDS
				var x := t * page * (-1.0 if side == 0 else 1.0)
				points.append(Vector3(x, 0.005 + _bend(t, heap), 0))
				var slope := (_bend(t + 0.01, heap) - _bend(t - 0.01, heap)) / (0.02 * page) * (-1.0 if side == 0 else 1.0)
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
			var low := Vector3(0, 0.005, 0)
			for way: float in [1.0, -1.0]: # The head and the foot.
				var p := a + near * way
				var q := b + near * way
				var r := Vector3(q.x, 0, q.z) + low
				var s := Vector3(p.x, 0, p.z) + low
				edges.set_normal(Vector3(0, 0, way))
				var wall := PackedVector3Array([p, q, r, p, r, s])
				if way < 0.0:
					wall = PackedVector3Array([q, p, s, q, s, r])
				for at: Vector3 in wall:
					edges.add_vertex(at)
		var far := Vector3(page * (-1.0 if side == 0 else 1.0), 0.005, 0)
		var top := far + Vector3.UP * _bend(1.0, heap)
		var to := Vector3(0, 0, foot)
		edges.set_normal(Vector3(signf(far.x), 0, 0))
		var edge := PackedVector3Array([top - to, top + to, far + to, top - to, far + to, far - to])
		if side == 1:
			edge = PackedVector3Array([top + to, top - to, far - to, top + to, far - to, far + to])
		for at: Vector3 in edge:
			edges.add_vertex(at)
	var leaves := edges.commit(tool.commit())
	part(leaves, Vector3.ZERO, _body)


## How high the top leaf is, from the spine at 0 to the edge at 1.
static func _bend(t: float, heap: float) -> float:
	return heap * (1.0 - exp(-maxf(t, 0.0) * 9.0)) + 0.006 * sin(clampf(t, 0.0, 1.0) * PI)
