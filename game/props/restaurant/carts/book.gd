class_name RestCartsBook
extends Prop
## The book of numbers: every duck pressed here since 1900, with its date and its guest. The
## last page follows the ones the player presses, and ends with the number of the next.

const FACTS := "res://data/restaurant/carts_ducks.json"
const ROWS := 5
const PAGE := Vector2(0.225, 0.31)

var spread := -1 # The two pages it is open at, or -1 for the last.

var _facts: Dictionary = {}
var _station: PropStation
var _sheets: Array[Node3D] = []
var _leaf: Node3D
var _drawn := Vector2i(-1, -1)


func _ready() -> void:
	_facts = Building.read_json(FACTS)
	var slope := pivot(Vector3(0, 1.012, 0.0))
	slope.rotation.x = deg_to_rad(25.0)
	part(RestCartsKit.cached("book", _book_mesh), Vector3.ZERO, slope)
	for side: float in [-1.0, 1.0]:
		var sheet := pivot(Vector3(side * PAGE.x * 0.52, 0.0405, 0), slope)
		sheet.rotation = Vector3(-PI / 2.0, 0, 0)
		_sheets.append(sheet)
	_leaf = pivot(Vector3(0, 0.036, 0), slope)
	part(Blocks.box_mesh(Vector3(PAGE.x - 0.01, 0.001, PAGE.y - 0.012), "#f1e7cd r0.85"), Vector3(PAGE.x / 2.0, 0, 0), _leaf)
	_leaf.hide()
	_station = station("Read the book of numbers", "A and D turn the pages.   [Q]  Close", Vector3(0.52, 0.3, 0.42), Vector3(0, 1.08, 0), Vector3(0, 1.5, 0.27), Vector3(0, 1.03, 0.015))
	_station.field_of_view = 48.0
	_station.wants_mouse = true
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_draw)
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_draw)


static func _book_mesh() -> Mesh:
	var parts: Array = [[Blocks.rounded_mesh(Vector3(PAGE.x * 2.0 + 0.03, 0.012, PAGE.y + 0.02), 0.004, "#14565c r0.6"), Vector3(0, 0.007, 0)]]
	for side: float in [-1.0, 1.0]: # A block of pages that swells near the spine.
		var outline := PackedVector2Array([Vector2(0, 0)])
		outline.append(Vector2(side * PAGE.x, 0))
		for i: int in 9:
			var along := 1.0 - i / 8.0
			outline.append(Vector2(side * PAGE.x * along, 0.018 + 0.010 * sin(PI * minf(along * 1.15, 1.0)) - (0.012 if i == 8 else 0.0)))
		parts.append([Shapes.prism(outline, PAGE.y, Blocks.material("#eee3c6 r0.85")), Vector3(0, 0.012, 0)])
	parts.append([Blocks.box_mesh(Vector3(0.012, 0.0008, PAGE.y + 0.1), "#4b2440 r0.6"), Vector3(0.012, 0.0405, 0.05)])
	return RestCartsKit.gather(parts)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"right") or event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).position.x > get_viewport().get_visible_rect().size.x / 2.0:
		turn_page(1)
	elif event.is_action_pressed(&"left") or event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		turn_page(-1)


## How many ducks the player has pressed.
func pressed_here() -> int:
	return RestCartsDuck.next_number(self) - int(_facts.first)


## All its pages, each a list of [number, date, guest, remark].
func pages() -> Array:
	var all: Array = (_facts.pages as Array).duplicate()
	var rows: Array = all.pop_back().duplicate() # Tonight's page, which has room left.
	var done := pressed_here()
	var remarks: Array = _facts.yours
	for i: int in done + 1:
		var number := RestCartsDishDuck.written(int(_facts.first) + i)
		rows.append([number, "Tonight", "You", remarks[i % remarks.size()]] if i < done else [number] + (_facts.next as Array))
		if rows.size() == ROWS or i == done:
			all.append(rows)
			rows = []
	return all


func turn_page(by: int) -> void:
	var last := (pages().size() - 1) / 2
	var from := last if spread < 0 else mini(spread, last)
	var to := clampi(from + by, 0, last)
	if to == from:
		return
	spread = to if to < last else -1
	sound("page", Vector3(0, 1.05, 0), -8.0, randf_range(0.92, 1.06))
	_leaf.show()
	_leaf.rotation.z = 0.05 if by > 0 else PI - 0.05
	var tween := create_tween()
	tween.tween_property(_leaf, "rotation:z", PI - 0.05 if by > 0 else 0.05, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_leaf.hide)
	_draw()


func _draw() -> void:
	var all := pages()
	var last := (all.size() - 1) / 2
	var open_at := last if spread < 0 else mini(spread, last)
	if _drawn == Vector2i(open_at, pressed_here()):
		return
	_drawn = Vector2i(open_at, pressed_here())
	for side: int in 2:
		for old: Node in _sheets[side].get_children():
			old.free()
		var which := open_at * 2 + side
		if which < all.size():
			_write(_sheets[side], all[which])


func _write(sheet: Node3D, rows: Array) -> void:
	var head := words("Ducks", 0.022, Vector3(0, PAGE.y / 2.0 - 0.026, 0), Color("14565c"), "script", sheet)
	head.outline_size = 0
	for i: int in rows.size():
		var row: Array = rows[i]
		var y := PAGE.y / 2.0 - 0.064 - i * 0.05
		for cell: Array in [[row[0], 0.0115, -0.1, 0.0, "deco", "4b2440", 0.06], [row[2], 0.0165, -0.046, 0.002, "hand", "1d2440", 0.12], [row[3], 0.0112, -0.046, -0.0155, "hand", "3a3a4c", 0.15], [row[1], 0.0068, -0.1, -0.0135, "serif_italic", "6a5a48", 0.06]]:
			var label := words(String(cell[0]), cell[1], Vector3(cell[2], y + float(cell[3]), 0), Color(String(cell[5])), cell[4], sheet)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if cell[3] < -0.015 else VERTICAL_ALIGNMENT_CENTER
			label.position.y += 0.006 if cell[3] < -0.015 else 0.0
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.line_spacing = -14.0
			label.width = float(cell[6]) / label.pixel_size
			label.visibility_range_end = 4.0
