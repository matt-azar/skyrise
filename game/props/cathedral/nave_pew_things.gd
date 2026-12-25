class_name CathedralNavePewThings
extends Prop
## What can be used in the pews: the hymnals on the ledges, and hassocks to take down and
## kneel on. The pews themselves are props of their own. They face +X, and one prop does for all.

const HYMNS := "res://data/cathedral/nave_hymns.json"
const LEDGE := Vector3(-0.36, 0.80, 0) # From the middle of a pew.
const HUNG := Vector3(-0.33, 0.30, 0.6)
const HELD := Transform3D(Basis(Vector3.RIGHT, 0.98), Vector3(0, -0.13, -0.46))

@export var north: Array = []
@export var south: Array = []
@export var north_z := 6.48
@export var south_z := 9.82
@export var pitch := 0.98

var hymn := 7 ## The place in the book, counting from 0.
var down: Dictionary[int, bool] = {} ## Hassocks on the floor, by pew. The south pews come after the north.

var _hymns: Array = []
var _station: PropStation
var _book: CathedralNaveLeaves
var _home := Transform3D.IDENTITY
var _hassocks: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _knees: Array[Seat] = []
var _pews: Array[Vector3] = []


func _ready() -> void:
	remember()
	_hymns = Building.read_json(HYMNS).hymns
	for x: float in north:
		_pews.append(Vector3(x, 0, north_z))
	for x: float in south:
		_pews.append(Vector3(x, 0, south_z))
	var cushion := _hassock_mesh()
	for i: int in _pews.size():
		var ledge := _pews[i] + LEDGE + Vector3(pitch, 0, 0) # On the back of the pew in front.
		var step := 1.0 if i < north.size() else -1.0 # Toward the middle way.
		if i == north.size(): # Nothing stands in front of the first pew on the south side.
			ledge = Vector3.INF
		if ledge != Vector3.INF:
			handle("Open a hymnal", Vector3(0.24, 0.14, 0.6), ledge + Vector3(0, 0, step * 0.35), _open.bind(ledge + Vector3(0, 0.02, step * 0.35)))
			handle("Open a hymnal", Vector3(0.24, 0.14, 0.6), ledge + Vector3(0, 0, -step * 0.35), _open.bind(ledge + Vector3(0, 0.02, -step * 0.35)))
			_add_hassock(i, step, cushion)
	_station = PropStation.new()
	_station.name = "Hymnal"
	_station.hint = "[A] [D]  Turn to another hymn      [Esc]  Put it back"
	_station.collision_layer = 0
	_station.position = _pews[0] + LEDGE + Vector3(pitch, 0, 0.8) # Until a hymnal is opened somewhere else.
	add_child(_station)
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_put_back)
	_book = CathedralNaveLeaves.make(self, Vector3.ZERO, Vector2(0.30, 0.215), _paint)
	_book.hide()


# --- The hymnal -------------------------------------------------------------------------

## Opens at the number on the board, if somebody has put up another.
func _open(player: Player, from: Vector3) -> void:
	var here := Cathedral.of(self)
	if here != null and here.memory.has("hymn"):
		var posted := int(here.memory["hymn"])
		for i: int in _hymns.size():
			if int(_hymns[i].number) == posted:
				hymn = i
		here.memory.erase("hymn")
	_home = Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3.ONE * 0.5), from)
	_station.global_position = to_global(from)
	_station.use(player)
	_book.redraw()
	_book.show()
	_book.transform = _home
	_move(global_transform.affine_inverse() * player.camera.global_transform * HELD)
	sound("page", from, -10.0, 0.9)


func _put_back() -> void:
	sound("cathedral_nave_book", _home.origin, -12.0)
	_move(_home).finished.connect(func() -> void:
		if not _station.in_use():
			_book.hide())


func _move(to: Transform3D) -> Tween:
	var from := _book.transform
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part: float) -> void: _book.transform = from.interpolate_with(to, part), 0.0, 1.0, 0.35)
	return tween


func turn(step: int) -> void:
	hymn = posmod(hymn + step, _hymns.size())
	_book.redraw()
	sound("page", _station.position, -10.0, randf_range(0.95, 1.05))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)


func _paint(on: Control) -> void:
	CathedralNaveLeaves.fill(on)
	var page: Dictionary = _hymns[hymn]
	var verses: Array = page.verses
	var half := on.size.x / 2.0
	var count := mini(verses.size(), 6)
	var left := 2 if (verses[0] as Array).size() > 4 or count < 5 else 3
	CathedralNaveLeaves.write(on, str(int(page.number)), Vector2(70, 46), 200, "serif_bold", 74, Color("7a2a22"))
	CathedralNaveLeaves.write(on, page.title, Vector2(210, 62), half - 270, "serif_bold", 38, Color("2a2420"), HORIZONTAL_ALIGNMENT_RIGHT)
	on.draw_line(Vector2(70, 146), Vector2(half - 60, 146), Color("7a2a22"), 2.0)
	var points := 31 if (verses[0] as Array).size() == 4 else 29
	var y := 172.0
	for i: int in count:
		if i == left:
			y = 172.0
		var x := 70.0 if i < left else half + 62.0
		CathedralNaveLeaves.write(on, str(i + 1), Vector2(x, y), 40, "serif_bold", points, Color("7a2a22"))
		y += CathedralNaveLeaves.write(on, "\n".join(PackedStringArray(verses[i])), Vector2(x + 38, y), half - 150, "serif", points) + 24.0
	CathedralNaveLeaves.write(on, page.by, Vector2(half + 62, on.size.y - 74), half - 130, "serif_italic", 27, Color("5a4c3c"), HORIZONTAL_ALIGNMENT_RIGHT)


# --- Hassocks ----------------------------------------------------------------------------

func _hassock_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.30, 0.10, 0.22), 0.03, Vector3(0, 0.05, 0), "#1b3272 r0.95")
	made.box(Vector3(0.303, 0.012, 0.223), Vector3(0, 0.03, 0), "#c9b27a r0.9")
	for i: int in 9: # A boat, in stitches
		var at := Vector2(-0.08 + 0.02 * i, 0.02 + 0.03 * absf(i - 4) / 4.0)
		made.box(Vector3(0.016, 0.002, 0.012), Vector3(at.x, 0.1005, 0.05 - at.y), "#e0cf9c r0.9")
	for i: int in 4:
		made.box(Vector3(0.012, 0.002, 0.016), Vector3(0, 0.1005, 0.01 - 0.018 * i), "#e0cf9c r0.9")
	return made.build()


func _add_hassock(i: int, step: float, mesh: Mesh) -> void:
	var node := pivot(Vector3.ZERO)
	var shown := part(mesh, Vector3.ZERO, node)
	shown.rotation.y = PI / 2.0
	shown.visibility_range_end = 9.0
	_hassocks.append(node)
	node.set_meta(&"up", _pews[i] + Vector3(pitch - 0.29, 0.42, 0))
	node.set_meta(&"down", _pews[i] + Vector3(0.40, 0.0, step * 0.42))
	node.hide()
	var n := _hassocks.size() - 1
	_handles.append(handle("Take down a hassock", Vector3(0.12, 0.3, 1.5), _pews[i] + Vector3(pitch - 0.31, 0.42, 0), func(_player: Player) -> void: lay(n, not down.has(n))))
	var knee := Seat.new()
	knee.name = "Kneel%d" % (n + 1)
	knee.size = Vector3(0.45, 0.3, 0.45)
	knee.position = node.get_meta(&"down") + Vector3(0, 0.35, 0)
	knee.rotation.y = PI / 2.0
	add_child(knee)
	knee.prompt = "Kneel"
	_knees.append(knee)
	lay(n, false, true)


func lay(n: int, now: bool, instant := false) -> void:
	if now:
		down[n] = true
	else:
		down.erase(n)
	_handles[n].prompt = "Hang the hassock up" if now else "Take down a hassock"
	_knees[n].enabled = now
	_knees[n].collision_layer = Seat.SEAT_LAYER if now else 0
	var node := _hassocks[n]
	var to: Vector3 = node.get_meta(&"down" if now else &"up")
	if instant:
		node.position = to
		node.visible = now
		return
	node.show()
	node.position = node.get_meta(&"up" if now else &"down")
	sound("cathedral_nave_hassock", to, -8.0, randf_range(0.92, 1.08))
	var tween := create_tween()
	tween.tween_property(node, ^"position", to, 0.35).set_trans(Tween.TRANS_SINE)
	if not now:
		tween.tween_callback(node.hide)


func capture() -> Variant:
	return {"hymn": hymn, "down": down.keys()}


func restore(state: Variant) -> void:
	hymn = clampi(int((state as Dictionary).get("hymn", hymn)), 0, _hymns.size() - 1)
	for n: Variant in (state as Dictionary).get("down", []):
		if int(n) < _hassocks.size():
			lay(int(n), true, true)
