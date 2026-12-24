class_name LibDeskCatalog
extends LibDeskProp
## A bank of the card catalog, two cabinets wide. Any of its 72 drawers opens on its cards.
## A and D flip them, W and S change drawers, and typing jumps to a name. The sizes are
## the same as in tools/floors/lib_desk.py.

const COLUMNS := 12
const ROWS := 6
const CELL := Vector2(0.206, 0.163)
const LOWEST := 0.2
const FACE := 0.212
const FRONT := Vector3(0.186, 0.146, 0.02)
const OUT := 0.33
const CARD := Vector2(0.158, 0.0948)
const LABEL := Vector2(0.092, 0.03)
const LABEL_DOTS := Vector2i(184, 60)
const SEARCH_SECONDS := 2.4
const LETTERS := 16
const SHOWN := 0.8 ## Seconds a card must be before the eyes to count as looked at.

@export_enum("author", "title", "subject") var by := "author"

static var _drawer_mesh: ArrayMesh

var drawer := -1
var card := 0
var cards: LibDeskCards

var _station: PropStation
var _drawers: MultiMesh
var _labels: MultiMesh
var _label_sheet: SubViewport
var _label_face: Control
var _handles: Array[Interactable] = []
var _tray: Node3D
var _shown: Node3D
var _leaving: Node3D
var _held: Array[Dictionary] = [] # The open drawer's cards. An empty one stands for a blank.
var _search := ""
var _searching := false
var _left := 0.0
var _looked := 0.0
var _point_at := ""
var _first := 0


func _ready() -> void:
	_drawers = MultiMesh.new()
	_drawers.transform_format = MultiMesh.TRANSFORM_3D
	_drawers.use_colors = true
	_drawers.mesh = _make_drawer()
	_drawers.instance_count = COLUMNS * ROWS
	_drawn(_drawers)
	await FloorManager.breathe(self)
	_make_labels()
	for i: int in COLUMNS * ROWS:
		_place(i, 0.0)
		var shade := 0.86 + 0.14 * (absi(hash(i * 77 + by.length())) % 100) / 100.0
		_drawers.set_instance_color(i, Color(shade, shade * 0.98, shade * 0.95))
		_handles.append(handle("", Vector3(FRONT.x, FRONT.y, 0.05), home(i) + Vector3(0, 0, 0.012), func(player: Player) -> void: open(player, i)))
		if i % 12 == 11:
			await FloorManager.breathe(self)
	var plate := words(by.to_upper(), 0.082, Vector3(0, 1.512, -0.1315), Color("e0bd70"), "serif_bold")
	plate.shaded = true
	_station = station("Card catalog", "", Vector3.ONE * 0.01, Vector3.ZERO, Vector3(0, 1.4, 0.8), Vector3(0, 1.2, 0.3))
	_station.collision_layer = 0
	_station.field_of_view = 40.0
	_station.began.connect(_begin)
	_station.pressed.connect(_key)
	_station.finished.connect(_shut, CONNECT_DEFERRED)
	set_process(false)
	FloorManager.when_complete(_start)


func _drawn(many: MultiMesh) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-1.3, 0, -0.3), Vector3(2.6, 1.5, 1.0))
	add_child(node)
	return node


func _start() -> void:
	file()
	var library := Lanthorn.of(self)
	if library != null:
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bound" and drawer < 0:
				file())


## Puts all the cards in order again, such as after the player has bound a book.
func file() -> void:
	cards = LibDeskCards.new(by, self)
	cards.deal(COLUMNS * ROWS)
	for i: int in COLUMNS * ROWS:
		var label := cards.label(i)
		_handles[i].prompt = "Open %s" % label if not label.is_empty() else "Open an empty drawer"
	_label_face.queue_redraw()
	_label_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## The middle of a drawer's front. They run along the top row first.
func home(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * CELL.x, LOWEST + (ROWS - 1 - i / COLUMNS) * CELL.y, FACE)


func _place(i: int, out: float) -> void:
	var at := home(i) + Vector3(0, 0, out)
	_drawers.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	_labels.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.032, 0.0128)))


func _make_labels() -> void:
	_label_face = Control.new()
	_label_face.draw.connect(_draw_labels)
	_label_sheet = drawing(_label_face, Vector2i(COLUMNS * LABEL_DOTS.x, ROWS * LABEL_DOTS.y))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/lib/desk_labels.gdshader") as Shader
	paint.set_shader_parameter(&"sheet", _label_sheet.get_texture())
	paint.set_shader_parameter(&"cells", Vector2(COLUMNS, ROWS))
	var quad := QuadMesh.new()
	quad.size = LABEL
	quad.material = paint
	_labels = MultiMesh.new()
	_labels.transform_format = MultiMesh.TRANSFORM_3D
	_labels.use_custom_data = true
	_labels.mesh = quad
	_labels.instance_count = COLUMNS * ROWS
	for i: int in COLUMNS * ROWS:
		_labels.set_instance_custom_data(i, Color(i % COLUMNS, i / COLUMNS, 0, 0))
	_drawn(_labels).visibility_range_end = 16.0


func _draw_labels() -> void:
	_label_face.draw_rect(Rect2(Vector2.ZERO, _label_face.size), Color("e2d6b4"))
	if cards == null:
		return
	var font := Lettering.font("typed")
	for i: int in COLUMNS * ROWS:
		var text := cards.label(i)
		var points := 34
		while points > 16 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > LABEL_DOTS.x - 14:
			points -= 1
		_label_face.draw_string(font, Vector2(i % COLUMNS * LABEL_DOTS.x, i / COLUMNS * LABEL_DOTS.y + 42), text, HORIZONTAL_ALIGNMENT_CENTER, LABEL_DOTS.x, points, LibDeskPaper.TYPE)


# Using it

func open(player: Player, number: int) -> void:
	if _station.player != null:
		return
	drawer = -1
	card = 0
	_station.view.transform = _eye(number)
	_first = number
	_station.use(player)


func _begin() -> void:
	_point_at = ""
	set_process(true)
	show_drawer(_first, 0)
	_say_keys()


func _eye(number: int) -> Transform3D:
	var at := home(number)
	var eye := at + Vector3(0, 0.275, OUT + 0.1)
	return Transform3D(Basis.looking_at(at + Vector3(0, 0.075, OUT - 0.15) - eye), eye)


func _shut() -> void:
	set_process(false)
	_searching = false
	if not is_inside_tree():
		return
	if drawer >= 0:
		_slide(drawer, 0.0)
	drawer = -1
	if _tray != null:
		_tray.queue_free()
		_tray = null
	if not _point_at.is_empty():
		get_tree().call_group(LibDeskGuide.GROUP, &"point", _point_at)


## The card being read, or an empty one.
func card_now() -> Dictionary:
	return _held[card] if card < _held.size() else {}


func book_now() -> Dictionary:
	return card_now().get("entry", {})


func show_drawer(number: int, at_card: int) -> void:
	if drawer >= 0:
		_slide(drawer, 0.0)
	if _tray != null:
		_tray.queue_free()
	drawer = number
	_held = cards.in_drawer(number)
	if _held.is_empty():
		_held = [{"note": LibDeskWords.next_of("blank_cards", number)}]
	card = clampi(at_card, 0, _held.size() - 1)
	_leaving = null
	_tray = pivot(home(number))
	_slide(number, OUT)
	var from := _station.view.transform
	var to := _eye(number)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(way: float) -> void: _station.view.transform = from.interpolate_with(to, way), 0.0, 1.0, 0.3)
	_fill_tray()
	_shown = _card_node(card)
	_shown.transform = _pose(0)
	_looked = 0.0


func _slide(number: int, to: float) -> void:
	var from := _drawers.get_instance_transform(number).origin.z - FACE
	sound("lib_desk_drawer_open" if to > 0.0 else "lib_desk_drawer_shut", home(number), -9.0, randf_range(0.95, 1.06))
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_method(func(out: float) -> void:
		_place(number, out)
		if number == drawer and is_instance_valid(_tray):
			_tray.position.z = FACE + out, from, to, 0.32)


## The other cards: piles before and behind the one being read, with a few guide tabs.
func _fill_tray() -> void:
	var pieces: Array[Array] = []
	var is_empty := book_now().is_empty() and not card_now().has("see")
	for pile: Array in [[-0.035, -0.075, 0.34], [-0.135, -0.24 if is_empty else -0.29, -0.16]]:
		var z: float = pile[0]
		var i := 0
		while z > pile[1]:
			i += 1
			var is_tab := i % 6 == 0
			pieces.append([Ironwork.box(Vector3(CARD.x, 0.086 if is_tab else 0.079, 0.006), 0.0, "#b7a884 r0.95" if is_tab else ["#e2d6b6 r0.95", "#d8caa4 r0.95"][i % 2]), Transform3D(Basis(Vector3.RIGHT, pile[2]), Vector3(sin(i * 5.0) * 0.001, -0.02 + (0.0035 if is_tab else 0.0), z))])
			z -= 0.0075
	if not pieces.is_empty():
		part(Ironwork.join(pieces), Vector3.ZERO, _tray)
		Blocks.light_from_probes(_tray)


## Where a card stands: 0 being read, 1 behind it, -1 tipped forward past it.
func _pose(where: int) -> Transform3D:
	match where:
		0:
			return Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.075, -0.125))
		1:
			return Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.0, -0.17))
	return Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.0, -0.06))


func _card_node(number: int) -> Node3D:
	var node := pivot(Vector3.ZERO, _tray)
	var face := LibDeskCardFace.new()
	face.by = by
	face.card = _held[number]
	var sheet := drawing(face, LibDeskCardFace.DOTS, node)
	sheet_of(sheet, CARD, Vector3.ZERO, node, 0.35)
	return node


## Goes a card on or back, into the next drawer if need be.
func flip(by_cards: int) -> void:
	var to := card + by_cards
	if to >= 0 and to < _held.size():
		_flip_to(to)
	elif drawer < cards.starts.size() and drawer + by_cards >= 0 and drawer + by_cards < cards.starts.size():
		show_drawer(drawer + by_cards, 0 if by_cards > 0 else 999)
	_say_keys()


func _flip_to(number: int) -> void:
	var is_on := number > card
	card = number
	if is_instance_valid(_leaving):
		_leaving.queue_free()
	_leaving = _shown
	_shown = _card_node(card)
	_shown.transform = _pose(1 if is_on else -1)
	_looked = 0.0
	sound("lib_desk_card", home(drawer), -9.0, randf_range(0.92, 1.1))
	_move(_shown, _pose(0))
	_move(_leaving, _pose(-1 if is_on else 1)).tween_callback(_leaving.queue_free)


func _move(node: Node3D, to: Transform3D) -> Tween:
	var move := node.create_tween().set_trans(Tween.TRANS_SINE)
	var from := node.transform
	move.tween_method(func(way: float) -> void: node.transform = from.interpolate_with(to, way), 0.0, 1.0, 0.16)
	return move


func jump(to: Vector2i) -> void:
	if to.x != drawer:
		show_drawer(to.x, to.y)
	elif to.y != card:
		_flip_to(to.y)


func _key(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			flip(1 if button == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
	var typed := event as InputEventKey
	if typed != null and typed.pressed and _type(typed):
		return
	if event.is_action_pressed(&"right", true):
		flip(1)
	elif event.is_action_pressed(&"left", true):
		flip(-1)
	elif event.is_action_pressed(&"back"):
		show_drawer(wrapi(drawer + 1, 0, COLUMNS * ROWS), 0)
		_say_keys()
	elif event.is_action_pressed(&"forward"):
		show_drawer(wrapi(drawer - 1, 0, COLUMNS * ROWS), 0)
		_say_keys()
	elif event.is_action_pressed(&"interact"):
		ask_where()
	elif event.is_action_pressed(&"extra"):
		write_slip()


## A, D, W, S, E and Q have work of their own, so a name starts with Tab or with any other
## letter. After that every letter counts.
func _type(event: InputEventKey) -> bool:
	if event.keycode == KEY_TAB:
		_searching = true
		_search = ""
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _searching:
		_left = 0.0
		return true
	elif event.keycode == KEY_BACKSPACE and _searching:
		_search = _search.left(-1)
	else:
		var letter := char(event.unicode).to_upper() if event.unicode > 32 or (event.unicode == 32 and _searching) else ""
		var fits := letter.length() == 1 and (letter >= "A" and letter <= "Z" or _searching and letter in " -,0123456789")
		if not fits or (not _searching and letter in "ADEQSW"):
			return false
		if not _searching:
			_searching = true
			_search = ""
		if _search.length() < LETTERS:
			_search += letter
		jump(cards.find(_search))
	_left = SEARCH_SECONDS if not _search.is_empty() else 6.0
	_station.say_hint("Look for:  " + _search + "_")
	return true


func _process(delta: float) -> void:
	_looked += delta
	if _looked > SHOWN and not book_now().is_empty():
		_note_looked()
	if _searching:
		_left -= delta
		if _left <= 0.0:
			_searching = false
			_say_keys()


func _note_looked() -> void:
	_looked = -1000.0 # Once for each time it comes up.
	var library := Lanthorn.of(self)
	if library != null:
		var seen: Array = library.memory.get_or_add("cards", [])
		if not String(book_now().id) in seen:
			seen.append(String(book_now().id))


## Says where the card's book is, or follows a reference to another heading.
func ask_where() -> void:
	var now := card_now()
	if now.has("see"):
		jump(cards.find(String(now.see)))
		_say_keys()
		return
	var book := book_now()
	if book.is_empty():
		Captions.say(self, "This drawer has no book cards.", 2.0)
		return
	_note_looked()
	_point_at = String(book.id)
	var out := LibVolume.is_out(_point_at, self)
	Captions.say(self, "%s. %s%s" % [book.mark, LibDeskWords.place_of(book), ". It is out." if out else ". A blue flag marks its place."], 5.0)


## Writes a call slip for the card's book and puts it in the player's hand.
func write_slip() -> void:
	var book := book_now()
	if book.is_empty():
		return
	_note_looked()
	var player := _station.player
	_station.leave()
	Hands.of(player).take(LibDeskSlip.make(book))
	sound("lib_desk_pen", home(0), -7.0)
	Captions.say(self, "You fill in a call slip for %s. The book lift is inside the desk." % book.title, 5.0)


func _say_keys() -> void:
	if _searching or _station.player == null:
		return
	var more := "      [E]  Go to that card" if card_now().has("see") else "      [E]  Where is it      [Q]  Call slip" if not book_now().is_empty() else ""
	_station.say_hint("[A] [D]  Cards      [W] [S]  Drawers      [Tab]  Look for a name" + more)


static func _make_drawer() -> ArrayMesh:
	if _drawer_mesh != null:
		return _drawer_mesh
	const WOOD := "#7d5630 r0.5"
	const INSIDE := "#9a7448 r0.75"
	const GOLD := "#b8924a r0.32 m0.55"
	var pieces: Array[Array] = [
		[Ironwork.box(FRONT, 0.004, WOOD), Vector3(0, 0, 0)],
		[Ironwork.box(Vector3(FRONT.x - 0.024, FRONT.y - 0.024, 0.006), 0.0, "#8a6238 r0.5"), Vector3(0, 0, 0.0085)],
		[Ironwork.box(Vector3(0.172, 0.006, 0.35), 0.0, INSIDE), Vector3(0, -0.062, -0.18)],
		[Ironwork.box(Vector3(0.006, 0.08, 0.35), 0.0, INSIDE), Vector3(-0.084, -0.03, -0.18)],
		[Ironwork.box(Vector3(0.006, 0.08, 0.35), 0.0, INSIDE), Vector3(0.084, -0.03, -0.18)],
		[Ironwork.box(Vector3(0.172, 0.08, 0.006), 0.0, INSIDE), Vector3(0, -0.03, -0.352)],
		[Ironwork.rod(Vector3(0, -0.05, -0.35), Vector3(0, -0.05, 0), 0.0025, GOLD, 6), Vector3.ZERO],
	]
	for side: float in [-1.0, 1.0]: # The label's frame
		pieces.append([Ironwork.box(Vector3(LABEL.x + 0.012, 0.005, 0.005), 0.0, GOLD), Vector3(0, 0.032 + side * 0.0165, 0.0135)])
		pieces.append([Ironwork.box(Vector3(0.006, 0.038, 0.005), 0.0, GOLD), Vector3(side * 0.048, 0.032, 0.0135)])
	pieces.append([Shapes.lathe(PackedVector2Array([Vector2(0.025, 0.0), Vector2(0.021, 0.012), Vector2(0.012, 0.0185), Vector2(0.0, 0.02)]), Blocks.material(GOLD), 12, Vector2(1.0, 0.8)), Vector3(0, -0.04, 0.0115)])
	pieces.append([Ironwork.box(Vector3(0.06, 0.03, 0.002), 0.0, GOLD), Vector3(0, -0.032, 0.012)])
	_drawer_mesh = Ironwork.join(pieces)
	return _drawer_mesh
