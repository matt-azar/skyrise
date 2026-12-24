class_name RestPrintsPortfolio
extends Prop
## A folder of posters and menus on a sloping stand, for leafing through: the sheets that found no
## place on a wall. The right side shows a print, and the left tells about it.
##
## Left alone, it is later found open at a menu that nobody has filled in.

const PAGE := Vector2(0.5, 0.66)
const PRINT := Vector2(0.44, 0.6)
const SLOPE := 32.0 # Degrees.
const TOP := Vector3(0, 0.955, 0)
const THICK := 0.02
const CARD := "#cbbfa2 r0.9"
const TURN_SECONDS := 0.6
const AWAY_SECONDS := 40.0
const NOBODY := "menu_haarzuylens"

var page := 0

var _prints: Array[String] = []
var _station: PropStation
var _folder: Node3D
var _stacks: Array[MeshInstance3D] = []
var _shown: MeshInstance3D
var _note: Node3D
var _leaf: MeshInstance3D
var _turning: Tween


func _ready() -> void:
	var all := RestPrintsKit.all()
	for id: String in all:
		if String(all[id].sheet).begins_with("folder"):
			_prints.append(id)
	_folder = pivot(TOP)
	_folder.rotation.x = deg_to_rad(SLOPE)
	for side: float in [-1.0, 1.0]:
		var stack := part(Blocks.box_mesh(Vector3(PAGE.x - 0.004, 1.0, PAGE.y), CARD), Vector3(side * PAGE.x / 2.0, 0, 0), _folder)
		_stacks.append(stack)
	_shown = part(null, Vector3.ZERO, _folder)
	_leaf = part(null, Vector3.ZERO, _folder)
	_leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_note = pivot(Vector3(-PAGE.x / 2.0, 0, 0), _folder)
	_note.rotation.x = -PI / 2.0
	var over := _folder.transform.basis.y
	_station = station("Leaf through the folder", "A and D  Turn the sheets", Vector3(PAGE.x * 2.0, 0.42, 0.56), TOP + Vector3(0, 0.05, 0), TOP + over * 0.74, TOP)
	_station.field_of_view = 58.0
	_station.wants_mouse = true
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_left_alone)
	remember()
	_draw()


func capture() -> Dictionary:
	return {"page": page}


func restore(state: Dictionary) -> void:
	page = clampi(int(state.get("page", page)), 0, _prints.size() - 1)
	_draw()


func count() -> int:
	return _prints.size()


func showing() -> String:
	return _prints[page]


func _on_pressed(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var clicked := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	var on_right := clicked and click.position.x > get_viewport().get_visible_rect().size.x / 2.0
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire") and not clicked or on_right:
		turn(1)
	elif event.is_action_pressed(&"left") or clicked:
		turn(-1)


func turn(by: int) -> void:
	var to := clampi(page + by, 0, _prints.size() - 1)
	if to == page or _turning != null and _turning.is_running():
		return
	var moving := _prints[mini(page, to)] # Going back brings the last one back.
	page = to
	sound("page", TOP, -5.0, randf_range(0.7, 0.8))
	if by > 0:
		_draw() # What lies under it is there at once.
	_note.hide()
	_turning = create_tween()
	_turning.tween_method(func(way: float) -> void: _leaf.mesh = _sheet(moving, way), 0.0 if by > 0 else 1.0, 1.0 if by > 0 else 0.0, TURN_SECONDS).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(func() -> void:
		_leaf.mesh = null
		_draw())


## Shows the open sheet at once, and how many lie on each side.
func _draw() -> void:
	for side: int in 2:
		var share := float(page if side == 0 else _prints.size() - page) / _prints.size()
		var high := 0.003 + THICK * share
		_stacks[side].scale.y = high
		_stacks[side].position.y = high / 2.0
	_shown.mesh = _sheet(showing(), 0.0)
	_note.position.y = 0.0045 + THICK * page / _prints.size()
	_note.show()
	for old: Node in _note.get_children():
		old.free()
	var known := RestPrintsKit.about(showing())
	var ink := Color("2c211a")
	var room := PAGE.x - 0.1
	var title := _lines(String(known.title), 0.036, 0.13, Color("14565c"), "deco", room)
	title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	RestPrintsKit.fitted(self, "%s, %s" % [known.artist, known.year], 0.021, Vector3(0, 0.045, 0), ink, "serif", room, _note)
	_lines(String(known.line), 0.0235, 0.0, ink, "serif_italic", room).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	words("%d of %d" % [page + 1, _prints.size()], 0.015, Vector3(0, -PAGE.y / 2.0 + 0.04, 0), Color("6a5a48"), "serif", _note)


func _lines(text: String, height: float, y: float, color: Color, font: String, room: float) -> Label3D:
	var label := words(text, height, Vector3(0, y - (0.03 if y > 0.0 else 0.0), 0), color, font, _note)
	label.width = room / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.line_spacing = -6.0
	return label


## A sheet with its print, turned by `way`, from 0 on the right to 1 on the left. Halfway its edge lags behind.
func _sheet(id: String, way: float) -> ArrayMesh:
	var strips := 1 if way <= 0.0 else 14
	var size := RestPrintsKit.size_of(id)
	size *= minf(PRINT.x / size.x, PRINT.y / size.y)
	var card := SurfaceTool.new()
	card.begin(Mesh.PRIMITIVE_TRIANGLES)
	card.set_material(Blocks.material(CARD))
	var ink := SurfaceTool.new()
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	ink.set_material(RestPrintsKit.paint(id, false))
	var from := RestPrintsKit.place_of(id)
	var low := 0.0042 + THICK * lerpf(float(_prints.size() - page) / _prints.size(), float(page) / _prints.size(), way)
	_ribbon(card, strips, way, 0.0, PAGE.x, PAGE.y, low, 1.0, Rect2())
	if way > 0.0:
		_ribbon(card, strips, way, 0.0, PAGE.x, PAGE.y, low, -1.0, Rect2())
	_ribbon(ink, strips, way, (PAGE.x - size.x) / 2.0, (PAGE.x + size.x) / 2.0, size.y, low + 0.0006, 1.0, from)
	var made := ArrayMesh.new()
	card.commit(made)
	ink.commit(made)
	return made


## The part of a turning sheet between two distances from the fold.
func _ribbon(tool: SurfaceTool, strips: int, way: float, near: float, far: float, deep: float, lift: float, up: float, from: Rect2) -> void:
	for i: int in strips:
		var a := lerpf(near, far, float(i) / strips)
		var b := lerpf(near, far, float(i + 1) / strips)
		var p := _along(way, a, lift)
		var q := _along(way, b, lift)
		var normal := Vector3(-(q.y - p.y), q.x - p.x, 0).normalized() * up
		var left := from.position.x + from.size.x * i / strips
		var right := from.position.x + from.size.x * (i + 1) / strips
		var corners: Array[Vector3] = [Vector3(p.x, p.y, -deep / 2.0), Vector3(q.x, q.y, -deep / 2.0), Vector3(q.x, q.y, deep / 2.0), Vector3(p.x, p.y, deep / 2.0)]
		var places: Array[Vector2] = [Vector2(left, from.position.y), Vector2(right, from.position.y), Vector2(right, from.end.y), Vector2(left, from.end.y)]
		for at: int in ([0, 1, 2, 0, 2, 3] if up > 0.0 else [0, 2, 1, 0, 3, 2]):
			tool.set_normal(normal)
			tool.set_uv(places[at])
			tool.add_vertex(corners[at])


## Where a point of the sheet is, `out` meters from the fold.
func _along(way: float, out: float, lift: float) -> Vector2:
	var angle := way * PI
	var lag := 1.1 * sin(angle)
	var at := Vector2(0, lift)
	for i: int in 8:
		var here := angle - lag * (i + 0.5) / 8.0 * out / PAGE.x
		at += Vector2(cos(here), sin(here)) * out / 8.0
	return at


func _left_alone() -> void:
	await get_tree().create_timer(AWAY_SECONDS, false).timeout
	var here := Personne.of(self) if is_inside_tree() else null
	if here == null or _station.in_use():
		return
	here.when_unseen(self, TOP, func() -> void:
		if not _station.in_use():
			page = _prints.find(NOBODY)
			_draw())
