extends Prop
## An oak card catalog. Every drawer opens on its cards: A and D or the wheel
## flip through them, typing jumps to a name, E follows a reference, and Q writes
## a call slip to carry to the shelves. The cards come from Office80Records.

const COLUMNS := 8
const ROWS := 6
const FACE := 0.231 # The front of the drawers.
const CELL := Vector2(0.156, 0.118)
const FIRST := Vector2(-0.546, 1.222) # The middle of the top left drawer.
const FRONT := Vector3(0.142, 0.104, 0.018)
const OUT := 0.34
const CARD := Vector2(0.127, 0.0762)
const SEARCH_SECONDS := 2.2
const LETTER_LIMIT := 14

var drawer := -1
var card := 0

var _station: PropStation
var _drawers: MultiMesh
var _labels: Array[Label3D] = []
var _handles: Array[Interactable] = []
var _tray: Node3D # The cards of the open drawer.
var _shown: Node3D
var _leaving: Node3D
var _cards: Array[Dictionary] = []
var _search := ""
var _searching := false
var _search_until := 0
var _slide: Tween


func _ready() -> void:
	_drawers = MultiMesh.new()
	_drawers.transform_format = MultiMesh.TRANSFORM_3D
	_drawers.use_colors = true
	_drawers.mesh = _drawer_mesh()
	_drawers.instance_count = COLUMNS * ROWS
	var fronts := MultiMeshInstance3D.new()
	fronts.multimesh = _drawers
	fronts.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	fronts.custom_aabb = AABB(Vector3(-0.7, 0.4, -0.3), Vector3(1.4, 1.0, 1.0))
	add_child(fronts)
	await FloorManager.breathe(self)
	for i: int in COLUMNS * ROWS:
		var at := place_of(i)
		_drawers.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		var shade := 0.86 + 0.14 * (absi(hash(i * 77)) % 100) / 100.0
		_drawers.set_instance_color(i, Color(shade, shade * 0.98, shade * 0.95))
		var label := words(Office80Records.drawer_label(i), 0.0135, at + Vector3(0, 0.022, 0.0215), Color("2a2622"), "typed")
		label.shaded = true
		label.visibility_range_end = 3.5
		_labels.append(label)
		_handles.append(handle("Open drawer" + ("  " + label.text if not label.text.is_empty() else ""), Vector3(FRONT.x, FRONT.y, 0.05), at + Vector3(0, 0, 0.01),
				func(player: Player) -> void: _open_at(player, i)))
		await FloorManager.breathe(self)
	_station = station("Card catalog", "", Vector3.ONE * 0.01, Vector3.ZERO, Vector3(0, 1.4, 0.8), Vector3(0, 1.2, 0.3))
	_station.collision_layer = 0
	_station.field_of_view = 36.0
	_station.pressed.connect(_key)
	_station.finished.connect(_shut, CONNECT_DEFERRED) # Not while the floor is unloading.
	set_process(false)


static func place_of(number: int) -> Vector3:
	return Vector3(FIRST.x + number % COLUMNS * CELL.x, FIRST.y - number / COLUMNS * CELL.y, FACE)


func card_now() -> Dictionary:
	return _cards[card] if card < _cards.size() else {}


## Shows a card somewhere in the cabinet, changing drawers if needed.
func jump(to: Vector2i) -> void:
	if to.x != drawer:
		_show_drawer(to.x, to.y)
	elif to.y != card:
		_flip_to(to.y)


func _open_at(player: Player, number: int) -> void:
	if _station.player != null:
		return
	_station.view.transform = _eye(number)
	_station.use(player)
	if _station.player == null:
		return
	set_process(true)
	_show_drawer(number, 0)
	_say_keys()


func _eye(number: int) -> Transform3D:
	var at := place_of(number)
	var eye := at + Vector3(0, 0.235, OUT + 0.035)
	var focus := at + Vector3(0, 0.055, OUT - 0.135)
	return Transform3D(Basis.looking_at(focus - eye), eye)


func _shut() -> void:
	set_process(false)
	_searching = false
	if is_inside_tree():
		_slide_drawer(drawer, 0.0)
	drawer = -1
	if _tray != null:
		_tray.queue_free()
		_tray = null


func _show_drawer(number: int, at_card: int) -> void:
	if drawer >= 0:
		_slide_drawer(drawer, 0.0)
	if _tray != null:
		_tray.queue_free()
	drawer = number
	card = at_card
	_cards = Office80Records.drawer(number)
	_shown = null
	_leaving = null
	_tray = pivot(place_of(number))
	_tray.name = "Tray"
	_slide_drawer(number, OUT)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	var from := _station.view.transform
	var to := _eye(number)
	move.tween_method(func(part_way: float) -> void: _station.view.transform = from.interpolate_with(to, part_way), 0.0, 1.0, 0.35)
	_fill_tray()
	_shown = _card_node(card)
	_shown.transform = _pose(0)
	fact("office80.card_drawer:%d" % number)


func _slide_drawer(number: int, to: float) -> void:
	var from := _drawers.get_instance_transform(number).origin.z - FACE
	sound("office80_drawer_open" if to > 0.0 else "office80_drawer_close", place_of(number), -8.0, randf_range(0.95, 1.05))
	var at := place_of(number)
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_method(func(out: float) -> void:
		_drawers.set_instance_transform(number, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, out)))
		_labels[number].position.z = FACE + 0.0215 + out
		if number == drawer and is_instance_valid(_tray):
			_tray.position.z = FACE + out, from, to, 0.35)


## The cards that aren't being read: solid piles in front and behind, with a few
## guide tabs standing up. The tray's origin is the middle of the drawer's front.
func _fill_tray() -> void:
	var cards_now := Office80Goods.new()
	var share := float(card) / maxf(_cards.size(), 1.0)
	var middle := lerpf(-0.09, -0.16, share)
	for pile: Array in [[-0.03, middle + 0.03, 0.3], [middle - 0.028, -0.31, -0.14]]:
		var z: float = pile[0]
		var i := 0
		while z > pile[1]:
			i += 1
			var tilt := Basis(Vector3.RIGHT, pile[2])
			var tint := Color("e6dcc0") if i % 5 else Color("a9b8b0")
			cards_now.block(Transform3D(tilt, Vector3(randf_range(-0.001, 0.001), -0.038, z)), Vector3(CARD.x, 0.066 if i % 5 else 0.0705, 0.0065), Office80Goods.CARD, Office80Goods.PAGES, tint)
			z -= 0.0072
	part(cards_now.commit(), Vector3.ZERO, _tray)


## Where a card stands: 0 being read, 1 behind it, -1 tipped forward past it.
func _pose(where: int) -> Transform3D:
	match where:
		0:
			return Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.052, -0.135))
		1:
			return Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, -0.006, -0.18))
	return Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, -0.004, -0.085))


func _card_node(number: int) -> Node3D:
	var node := pivot(Vector3.ZERO, _tray)
	var drawing := SubViewport.new()
	drawing.size = Office80Card.SIZE
	drawing.disable_3d = true
	drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	drawing.add_child(Office80Card.new(_cards[number]))
	node.add_child(drawing)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = drawing.get_texture()
	paint.roughness = 0.8
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.emission_enabled = true # Enough to read by in the dim.
	paint.emission_texture = drawing.get_texture()
	paint.emission_energy_multiplier = 0.35
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = CARD
	quad.material = paint
	part(quad, Vector3.ZERO, node)
	return node


func _flip_to(number: int) -> void:
	if number < 0 or number >= _cards.size() or number == card:
		return
	var forward := number > card
	card = number
	if is_instance_valid(_leaving):
		_leaving.queue_free()
	_leaving = _shown
	_shown = _card_node(card)
	_shown.transform = _pose(1 if forward else -1)
	sound("office80_card_flip", place_of(drawer), -8.0, randf_range(0.92, 1.1))
	_move(_shown, _pose(0))
	_move(_leaving, _pose(-1 if forward else 1)).tween_callback(_leaving.queue_free)
	_say_keys()


func _move(node: Node3D, to: Transform3D) -> Tween:
	var move := node.create_tween().set_trans(Tween.TRANS_SINE)
	var from := node.transform
	move.tween_method(func(part_way: float) -> void: node.transform = from.interpolate_with(to, part_way), 0.0, 1.0, 0.16)
	return move


func _key(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_DOWN:
			_flip_to(card + 1)
		elif button == MOUSE_BUTTON_WHEEL_UP:
			_flip_to(card - 1)
		if button in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			return
	var typed := event as InputEventKey
	if typed != null and typed.pressed and _type(typed):
		return
	if event.is_action_pressed(&"right", true):
		_flip_to(card + 1)
	elif event.is_action_pressed(&"left", true):
		_flip_to(card - 1)
	elif event.is_action_pressed(&"interact"):
		_follow()
	elif event.is_action_pressed(&"extra"):
		_write_slip()


## A and D flip, E follows and Q writes, so a search starts with Tab or with any
## other letter. After that every letter counts.
func _type(event: InputEventKey) -> bool:
	if event.keycode == KEY_TAB:
		_searching = true
		_search = ""
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _searching:
		_search_until = 0
		return true
	elif event.keycode == KEY_BACKSPACE and _searching:
		_search = _search.left(-1)
	else:
		var letter := char(event.unicode).to_upper() if event.unicode > 0 else ""
		var fits := letter.length() == 1 and (letter >= "A" and letter <= "Z" or _searching and letter in " -0123456789")
		if not fits or (not _searching and letter in "ADEQ"):
			return false
		if not _searching:
			_searching = true
			_search = ""
		if _search.length() < LETTER_LIMIT:
			_search += letter
		jump(Office80Records.find(_search))
	_search_until = Time.get_ticks_msec() + int((SEARCH_SECONDS if not _search.is_empty() else 6.0) * 1000)
	_station.say_hint("Find:  " + _search + "_")
	return true


func _process(_delta: float) -> void:
	if _searching and Time.get_ticks_msec() > _search_until:
		_searching = false
		_say_keys()


func _follow() -> void:
	var see: String = card_now().get("see", "")
	if see.is_empty():
		_write_slip()
		return
	var to := Office80Records.find_exactly(see)
	if to.x >= 0:
		jump(to)
		_say_keys()


func _write_slip() -> void:
	var now := card_now()
	if now.is_empty():
		return
	var player := _station.player
	_station.leave()
	Hands.of(player).take(Office80Sheets.hold(Office80Records.call_slip(now)))
	sound("page", place_of(0), -8.0, 1.2)


func _say_keys() -> void:
	if _searching:
		return
	var more := "      [E]  Look it up" if card_now().has("see") else ""
	_station.say_hint("[A] [D]  Flip      [Tab]  Find a name" + more + "      [Q]  Write a call slip")


func _drawer_mesh() -> ArrayMesh:
	var root := Node3D.new()
	const OAK := "office80_oak"
	const BRASS := "#c49c54 r0.35 m0.55"
	rounded(FRONT, 0.005, Vector3(0, 0, FRONT.z / 2.0 - 0.004), OAK, root)
	rounded(Vector3(FRONT.x - 0.02, FRONT.y - 0.02, 0.008), 0.0035, Vector3(0, 0, 0.0145), OAK, root)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.007, 0.07, 0.36), Vector3(side * 0.0675, -0.012, -0.186), "#a87f4e r0.7", root)
	box(Vector3(0.13, 0.005, 0.36), Vector3(0, -0.045, -0.186), "#a87f4e r0.7", root)
	box(Vector3(0.13, 0.07, 0.007), Vector3(0, -0.012, -0.363), "#a87f4e r0.7", root)
	box(Vector3(0.13, 0.085, 0.002), Vector3(0, -0.004, -0.006), "#a87f4e r0.7", root)
	# The label's brass frame, with a card in it.
	box(Vector3(0.088, 0.026, 0.001), Vector3(0, 0.022, 0.0195), "#e6dcc0 r0.9", root)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.098, 0.005, 0.004), 0.0015, Vector3(0, 0.022 + side * 0.0145, 0.0205), BRASS, root)
		rounded(Vector3(0.006, 0.034, 0.004), 0.0015, Vector3(side * 0.046, 0.022, 0.0205), BRASS, root)
		part(Shapes.sphere(Vector3(0.004, 0.004, 0.003), Blocks.material(BRASS), 8), Vector3(side * 0.053, 0.022, 0.019), root)
	# A cup pull.
	var cup := part(Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0.02), Vector2(0.012, 0.0185), Vector2(0.02, 0.012), Vector2(0.024, 0.0), Vector2(0.0225, 0.0),
			Vector2(0.0185, 0.0105), Vector2(0.011, 0.0165), Vector2(0.0001, 0.018)]), Blocks.material(BRASS), 16, Vector2(1.0, 0.8)), Vector3(0, -0.032, 0.0185), root)
	cup.name = "Cup"
	rounded(Vector3(0.056, 0.03, 0.002), 0.0009, Vector3(0, -0.024, 0.0192), BRASS, root)
	var joined := Office80Goods.join(root).mesh as ArrayMesh
	root.free()
	return joined
