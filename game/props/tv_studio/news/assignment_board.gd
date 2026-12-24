extends Prop
## The assignment board. Cards hang in four columns and can be moved about, by
## mouse or by keys. Wire copy can be pinned up as a card of its own.

const FIRST := Vector2(-1.11, 1.93) # Middle of the top card in the first column.
const STEP := Vector2(0.74, 0.215)
const CARD := Vector3(0.62, 0.185, 0.006)
const ROOM := 6
const COLUMNS := 4
const TINTS: Dictionary[String, String] = {"orange": "#c9652a r0.6", "teal": "#2f6f73 r0.6", "mustard": "#c79a3a r0.6", "cream": "#a79f8d r0.55"}
const HINT := "[W A S D]  Choose      [Space]  Pick up or hang      [Click]  Works too      [Esc]  Step away"

## Each is {"id", "title", "note", "tint", "column"}, in the order they hang.
var cards: Array[Dictionary] = []
var column := 0
var row := 0

var _carried := "" # The id of the card in hand.
var _station: PropStation
var _pin: Interactable
var _nodes: Dictionary[String, Node3D] = {}
var _frame: MeshInstance3D


func _ready() -> void:
	remember()
	add_to_group(NewsDesk.LISTENERS)
	var names: Array = NewsDesk.data().columns
	for i: int in names.size():
		words(names[i], 0.1, Vector3(FIRST.x + i * STEP.x, 2.13, 0.045), Color("f3ead3"), "round")
	_frame = box(Vector3(CARD.x + 0.03, CARD.y + 0.03, 0.004), Vector3.ZERO, "#e9b48a g1.2")
	_frame.hide()
	_station = station("Move the cards", HINT, Vector3(3.0, 1.5, 0.1), Vector3(0, 1.5, 0.03), Vector3(0, 1.5, 1.72), Vector3(0, 1.5, 0))
	_station.wants_mouse = true
	_station.pressed.connect(_on_input)
	_station.began.connect(_show_cursor)
	_station.finished.connect(_step_back)
	_pin = handle("Pin up the copy", Vector3(3.0, 1.5, 0.14), Vector3(0, 1.5, 0.05), _pin_copy)
	_add_new_cards()
	_arrange(true)


func story_moved() -> void:
	_add_new_cards()
	_arrange(false)


func column_of(id: String) -> int:
	for card: Dictionary in cards:
		if card.id == id:
			return int(card.column)
	return -1


## Cards in a column, from the top.
func hanging(where: int) -> Array[Dictionary]:
	return cards.filter(func(card: Dictionary) -> bool: return int(card.column) == where)


## Hangs a card at the foot of a column. Returns false if the column is full.
func move_card(id: String, to: int) -> bool:
	if hanging(to).size() >= ROOM:
		return false
	for card: Dictionary in cards:
		if card.id == id:
			cards.erase(card)
			card.column = to
			cards.append(card)
			sound("tv_flick", Vector3(FIRST.x + to * STEP.x, 1.6, 0), -4.0)
			fact("tv_assignment_board")
			return true
	return false


func capture() -> Variant:
	return cards


func restore(state: Variant) -> void:
	cards.clear()
	for card: Dictionary in state:
		card = card.duplicate()
		card.column = int(card.column)
		cards.append(card)
	_add_new_cards()
	_arrange(true)


func _add_new_cards() -> void:
	for card: Dictionary in NewsDesk.data().cards:
		if column_of(card.id) < 0 and int(card.get("stage", 0)) <= NewsDesk.stage():
			var new_card := card.duplicate()
			for i: int in COLUMNS:
				new_card.column = (int(card.column) + i) % COLUMNS
				if hanging(new_card.column).size() < ROOM:
					break
			cards.append(new_card)


func _pin_copy(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item == null or not hands.item.data.has("page"):
		return
	var page: Dictionary = hands.item.data.page
	var headline := String(page.get("headline", "")).to_upper()
	for i: int in COLUMNS:
		if hanging(i).size() < ROOM:
			hands.discard()
			var id := "copy_%d" % Time.get_ticks_usec()
			cards.append({"id": id, "title": headline if not headline.is_empty() else "UNTITLED", "note": "Just in", "tint": "cream", "column": i})
			sound("tv_flick", Vector3(0, 1.6, 0), -2.0, 0.8)
			_arrange(false)
			return
	Captions.say(self, "The board is full.")


func _process(_delta: float) -> void:
	# Copy in hand turns the whole board into somewhere to pin it.
	var held := Hands.carried(self)
	var has_copy := held != null and held.data.has("page")
	_pin.enabled = has_copy
	_pin.collision_layer = Interactable.LAYER if has_copy else 0


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((event as InputEventMouseButton).position)
	elif event.is_action_pressed(&"left"):
		_go(column - 1, row)
	elif event.is_action_pressed(&"right"):
		_go(column + 1, row)
	elif event.is_action_pressed(&"forward"):
		_go(column, row - 1)
	elif event.is_action_pressed(&"back"):
		_go(column, row + 1)
	elif event is InputEventKey and event.is_action_pressed(&"fire"):
		_press()


func _click(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(global_basis.z, global_transform * Vector3(0, 0, 0.05)).intersects_ray(
			camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return
	var spot := to_local(hit)
	_go(roundi((spot.x - FIRST.x) / STEP.x), roundi((FIRST.y - spot.y) / STEP.y))
	_press()


func _go(new_column: int, new_row: int) -> void:
	column = clampi(new_column, 0, COLUMNS - 1)
	row = clampi(new_row, 0, maxi(hanging(column).size() - 1, 0))
	if not _carried.is_empty():
		row = mini(hanging(column).size(), ROOM - 1)
	sound("tv_flick", Vector3(0, 1.6, 0), -20.0, 1.4)
	_show_cursor()


func _press() -> void:
	if _carried.is_empty():
		var here := hanging(column)
		if row < here.size():
			_carried = here[row].id
			sound("tv_flick", Vector3(0, 1.6, 0), -8.0, 1.2)
	else:
		if column == column_of(_carried) or move_card(_carried, column):
			_carried = ""
		row = clampi(row, 0, maxi(hanging(column).size() - 1, 0))
	_show_cursor()


func _show_cursor() -> void:
	_frame.visible = true
	_frame.position = _place(column, row) + Vector3(0, 0, -0.001)
	_arrange(false)


func _step_back() -> void:
	_carried = ""
	_frame.hide()
	if is_inside_tree():
		_arrange(false)


func _place(in_column: int, in_row: int) -> Vector3:
	return Vector3(FIRST.x + in_column * STEP.x, FIRST.y - in_row * STEP.y, 0.046)


func _arrange(instant: bool) -> void:
	var filled := [0, 0, 0, 0]
	for card: Dictionary in cards:
		var id := String(card.id)
		if not _nodes.has(id):
			_nodes[id] = _make_card(card)
			_nodes[id].position = _place(int(card.column), filled[int(card.column)]) + Vector3(0, 0, 0.3)
		var to := _place(int(card.column), filled[int(card.column)])
		var tilt := (float(hash(id) % 100) / 100.0 - 0.5) * 0.05
		filled[int(card.column)] += 1
		if id == _carried:
			to = _place(column, row) + Vector3(0.02, 0.03, 0.09)
			tilt = -0.06
		if instant:
			_nodes[id].position = to
			_nodes[id].rotation.z = tilt
		else:
			var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_nodes[id], "position", to, 0.18)
			tween.tween_property(_nodes[id], "rotation:z", tilt, 0.18)


func _make_card(card: Dictionary) -> Node3D:
	var root := pivot(Vector3.ZERO)
	box(CARD, Vector3.ZERO, "#efe8d6 r0.8", root)
	box(Vector3(0.022, CARD.y, 0.002), Vector3(-CARD.x / 2.0 + 0.02, 0, 0.004), TINTS[card.get("tint", "cream")], root)
	ball(0.013, Vector3(CARD.x / 2.0 - 0.03, 0.065, 0.006), TINTS[card.get("tint", "cream")], root)
	for part: Array in [[card.title, 0.085, 0.03, "bold", "26241f"], [card.note, 0.056, -0.046, "hand", "25356b"]]:
		var label := words(part[0], part[1], Vector3(-CARD.x / 2.0 + 0.05, part[2], 0.0045), Color(String(part[4])), part[3], root)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.visibility_range_end = 9.0
	return root
