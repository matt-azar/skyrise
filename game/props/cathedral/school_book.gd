class_name CathedralSchoolBook
extends Prop
## A chained book of real old leaves: a Bible, a book of hours, a psalter or a book of
## chant. It opens on its desk and its leaves turn.
##
## The origin is where the book's back lies on a desk that slopes down toward +Z.

const FOLDER := "res://art/pictures/cathedral_school_leaves/"
const FACTS := "res://data/cathedral/school_leaves.json"
const LEAN := 24.0
const TURN := 0.75
const BENDS := 10
## [a page's height, its width for that, leather, spreads]
const BOOKS: Dictionary[String, Array] = {
	"bible": [0.37, 0.70, "#6b2a24 r0.6", 2],
	"hours": [0.37, 0.68, "#24458c r0.65", 3],
	"chant": [0.40, 0.68, "#6b4a2c r0.7", 3],
	"psalter": [0.37, 0.70, "#3a2a20 r0.7", 2],
}

static var _facts: Dictionary = {}

@export var book := "bible"

var is_open := false
var spread := 0

var _station: PropStation
var _body: Node3D
var _cover: Node3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: Node3D
var _busy := false
var _page := Vector2.ZERO
var _thick := 0.05


func _ready() -> void:
	remember()
	var plan := BOOKS[book]
	_page = Vector2(float(plan[0]) * float(plan[1]), plan[0])
	var leather := String(plan[2])
	var desk := pivot(Vector3.ZERO)
	desk.rotation.x = deg_to_rad(LEAN)
	_body = pivot(Vector3(-_page.x / 2.0, 0.004, 0), desk)
	var tall := _page.y + 0.016
	var brass := "#a8843f r0.32 m0.9"
	var bands: Array[Array] = []
	for k: int in 4:
		var z := tall * (-0.33 + k * 0.22)
		bands.append([Shapes.tube(PackedVector3Array([Vector3(-0.004, 0.03, z - 0.006), Vector3(-0.004, 0.03, z + 0.006)]), 0.031, Blocks.material(leather), 12), Vector3.ZERO])
	part(Ironwork.join(bands + _board(1.0, leather, brass, 0.0) + ([
		[Ironwork.box(Vector3(_page.x - 0.004, _thick, _page.y - 0.004), 0.003, "#cbb98f r0.95"), Vector3(_page.x / 2.0, 0.006 + _thick / 2.0, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.004, 0.03, -tall / 2.0), Vector3(-0.004, 0.03, tall / 2.0)]), 0.027, Blocks.material(leather), 12), Vector3.ZERO],
	] as Array[Array])), Vector3.ZERO, _body)
	_cover = pivot(Vector3(0, 0.006 + _thick, 0), _body)
	var dressed: Array[Array] = []
	var gold := Blocks.material("#c39a4a r0.35 m0.7")
	for inset: float in [0.034, 0.05]: # Two gilt lines round the board
		var x0 := inset
		var x1 := _page.x + 0.01 - inset
		var z := tall / 2.0 - inset
		dressed.append([Shapes.tube(PackedVector3Array([Vector3(x0, 0.0067, -z), Vector3(x1, 0.0067, -z), Vector3(x1, 0.0067, z), Vector3(x0, 0.0067, z), Vector3(x0, 0.0067, -z)]), 0.0012, gold, 4), Vector3.ZERO])
	for x: float in [0.016, _page.x - 0.006]: # A boss on each corner plate, and two on the clasps
		for z: float in [-tall / 2.0 + 0.016, tall / 2.0 - 0.016]:
			dressed.append([Shapes.sphere(Vector3(0.018, 0.012, 0.018), Blocks.material(brass), 8), Vector3(x, 0.0085, z)])
	for z: float in [-tall * 0.22, tall * 0.22]:
		dressed.append([Ironwork.box(Vector3(0.055, 0.006, 0.024), 0.002, "#3a2418 r0.7"), Vector3(_page.x - 0.014, 0.0085, z)])
		dressed.append([Ironwork.box(Vector3(0.012, 0.01, 0.028), 0.002, brass), Vector3(_page.x + 0.01, 0.0075, z)])
	part(Ironwork.join(dressed + _board(1.0, leather, brass, 0.001) + ([
		[Blocks.box_mesh(Vector3(0.05, 0.007, 0.05), brass), Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(_page.x / 2.0, 0.006, 0))],
	] as Array[Array])), Vector3.ZERO, _cover)
	_left = part(_sheet(-1.0), Vector3(0, 0.0, 0), _body)
	_right = part(_sheet(1.0), Vector3(0, 0.0175 + _thick, 0), _body) # Its edge at the spine dips by 0.011.
	_leaf = pivot(Vector3(0, 0.0195 + _thick, 0), _body)
	_leaf.visible = false
	var normal := desk.basis * Vector3.UP
	var down := desk.basis * Vector3.BACK
	_station = station("", "", Vector3(_page.x * 1.6, 0.12, _page.y), normal * 0.04, normal * 0.66 + down * 0.05, normal * 0.03)
	_station.basis = desk.basis
	_station.view.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, 0.66, 0.012))
	_station.field_of_view = 43.0
	_station.event_name = &"item_read"
	_station.began.connect(_begin)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))
	# The chain, from the board's top corner up to the press's rod
	var links := PackedVector3Array()
	for i: int in 9:
		var t := i / 8.0
		links.append(Vector3(_page.x * 0.42, 0.02 - 0.05 * sin(t * PI) + t * 0.29, -_page.y / 2.0 + 0.03 - t * 0.03))
	part(CathedralSchoolKit.chain(links), Vector3.ZERO)
	_pose()


## One board of the binding, with brass corners, reaching +X from the spine.
func _board(way: float, leather: String, brass: String, high: float) -> Array[Array]:
	var wide := _page.x + 0.01
	var tall := _page.y + 0.016
	var made: Array[Array] = [[Ironwork.box(Vector3(wide, 0.006, tall), 0.002, leather), Vector3(way * wide / 2.0, 0.003 + high, 0)]]
	for z: float in [-1.0, 1.0]:
		made.append([Blocks.box_mesh(Vector3(0.034, 0.0085, 0.034), brass), Vector3(way * (wide - 0.016), 0.003 + high, z * (tall / 2.0 - 0.016))])
	return made


## The top page of a heap, bending into the spine. `way` is the side it lies on.
func _sheet(way: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in BENDS:
		var a := float(i) / BENDS
		var b := float(i + 1) / BENDS
		var corners: Array[Vector2] = [Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 0), Vector2(b, 1), Vector2(a, 1)]
		if way < 0.0:
			corners = [Vector2(b, 0), Vector2(a, 0), Vector2(a, 1), Vector2(b, 0), Vector2(a, 1), Vector2(b, 1)]
		for corner: Vector2 in corners:
			var slope := (_bend(corner.x + 0.01) - _bend(corner.x - 0.01)) / (0.02 * _page.x)
			tool.set_normal(Vector3(-slope * way, 1, 0).normalized())
			tool.set_uv(Vector2(corner.x if way > 0.0 else 1.0 - corner.x, corner.y))
			tool.add_vertex(Vector3(way * corner.x * _page.x, _bend(corner.x), (corner.y - 0.5) * _page.y))
	return tool.commit()


static func _bend(t: float) -> float:
	return 0.012 * (1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)) - 0.011 + 0.004 * sin(clampf(t, 0.0, 1.0) * PI)


func _paint(number: int) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("%s%s_%d.jpg" % [FOLDER, book, number]) as Texture2D
	paint.roughness = 0.75
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.emission_enabled = true # Enough to read by in the dusk.
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.16
	return paint


func spreads() -> int:
	return BOOKS[book][3]


## Puts everything where it belongs for `is_open` and `spread`, at once.
func _pose() -> void:
	_station.prompt = "Read the open book" if is_open else "Open the book"
	_cover.rotation.z = PI if is_open else 0.0
	_cover.position.y = 0.012 if is_open else 0.006 + _thick
	_body.position.x = 0.0 if is_open else -_page.x / 2.0
	_left.visible = is_open
	_right.visible = is_open
	_left.position.y = 0.022
	if is_open:
		_left.material_override = _paint(spread * 2)
		_right.material_override = _paint(spread * 2 + 1)


func _begin() -> void:
	_station.say_hint(_hint())
	if is_open:
		_remark()
		return
	is_open = true
	_busy = true
	_left.material_override = _paint(spread * 2)
	_right.material_override = _paint(spread * 2 + 1)
	_right.visible = true
	sound("cathedral_school_cover", Vector3.ZERO, -4.0)
	sound("cathedral_school_chain", Vector3.ZERO, -11.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_cover, "rotation:z", PI, 0.8)
	tween.parallel().tween_property(_cover, "position:y", 0.012, 0.8)
	tween.parallel().tween_property(_body, "position:x", 0.0, 0.8)
	await tween.finished
	_busy = false
	_pose()
	if _station.in_use():
		_remark()


func turn(by: int) -> void:
	var to := spread + by
	if _busy or not is_open:
		return
	if to < 0:
		_shut()
		return
	if to >= spreads():
		Captions.say(self, "That is the last leaf.", 3.0)
		return
	_busy = true
	spread = to
	sound("page", Vector3.ZERO, -6.0, randf_range(0.8, 0.9))
	# The leaf in the air has the old page on one side and the new one on the other.
	for old: Node in _leaf.get_children():
		old.queue_free()
	var front := part(_sheet(1.0), Vector3.ZERO, _leaf)
	var back := part(_sheet(-1.0), Vector3.ZERO, _leaf)
	back.rotation.z = PI
	front.material_override = _paint(spread * 2 - 1 if by > 0 else spread * 2 + 1)
	back.material_override = _paint(spread * 2 if by > 0 else spread * 2 + 2)
	_leaf.visible = true
	_leaf.rotation.z = 0.0 if by > 0 else PI
	if by > 0:
		_right.material_override = _paint(spread * 2 + 1)
	else:
		_left.material_override = _paint(spread * 2)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_leaf, "rotation:z", PI if by > 0 else 0.0, TURN)
	await tween.finished
	_leaf.visible = false
	_busy = false
	_pose()
	_station.say_hint(_hint())
	_remark()


func _shut() -> void:
	_busy = true
	is_open = false
	_left.visible = false
	sound("cathedral_school_cover", Vector3.ZERO, -4.0, 0.9)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_cover, "rotation:z", 0.0, 0.7)
	tween.parallel().tween_property(_cover, "position:y", 0.006 + _thick, 0.7)
	tween.parallel().tween_property(_body, "position:x", -_page.x / 2.0, 0.7)
	await tween.finished
	_busy = false
	_pose()
	_station.leave()


func _hint() -> String:
	if _facts.is_empty():
		_facts = Building.read_json(FACTS)
	return "Left: %s.   Right: %s.      [A] [D]  Turn" % [_facts["%s_%d" % [book, spread * 2]].from, _facts["%s_%d" % [book, spread * 2 + 1]].from]


func _remark() -> void:
	Captions.say(self, (CathedralSchoolKit.words().books[book] as Array)[spread], 6.0)


func capture() -> Dictionary:
	return {"open": is_open, "spread": spread}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	spread = clampi(int(state.get("spread", 0)), 0, spreads() - 1)
	_pose()
