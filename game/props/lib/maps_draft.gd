class_name LibMapsDraft
extends Prop
## The drafting table, where the player draws maps of their own: coasts and rivers
## with a pen, six rubber stamps, and names in a map hand. It keeps six sheets, and
## one of them can hang in the frame by the door (maps_own_frame.gd). The sheets
## are in `Lanthorn.memory.maps`: {"sheets", "on", "hung"}.

const MOST := 6
const LONGEST := 600 ## Numbers in one stroke.
const TOOLS: Array[String] = ["coast", "river", "name", "hills", "trees", "town", "ship", "monster", "rose"]
const CALLED: Array[String] = ["Coast", "River", "Name", "Hills", "Trees", "Town", "Ship", "Monster", "Rose"]
const HINT := "[1]-[9]  Pens and stamps      [Click]  Draw      [Z]  Undo      [N]  Next sheet      [H]  Hang it on the wall      [Esc]  Leave it"
const HINT_NAME := "Type the name, then [Enter]"
const LEAN := 0.3 ## Of the board, in radians.

var tool := 0

var _own: Dictionary = {"sheets": [[]], "on": 0, "hung": -1} # Only where there is no Lanthorn.
var _station: PropStation
var _layer: CanvasLayer
var _sheet: LibMapsDrawing
var _buttons: Array[Panel] = []
var _label: Label
var _view: SubViewport
var _small: LibMapsDrawing
var _stroke: Array = []
var _naming: Array = []


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(800, 560)
	_view.disable_3d = true
	add_child(_view)
	_small = LibMapsDrawing.new()
	_small.size = Vector2(800, 560)
	_view.add_child(_small)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 0.7)
	plane.material = LibMaps.paint(_view.get_texture())
	var paper := part(plane, Vector3(0, 0.965, -0.02))
	paper.rotation.x = LEAN
	_make_screen()
	_station = station("Draw a map of your own", HINT, Vector3(1.15, 0.12, 0.8), Vector3(0, 0.99, -0.02), Vector3(0, 1.62, 0.32), Vector3(0, 0.96, -0.02))
	_station.wants_mouse = true
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(refresh)
	refresh()


func _make_screen() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.visible = false
	add_child(_layer)
	var board := ColorRect.new()
	board.color = Color("4a3422")
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(board)
	_sheet = LibMapsDrawing.new()
	_layer.add_child(_sheet)
	for i: int in TOOLS.size():
		var button := Panel.new()
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.size = Vector2(164, 92)
		_layer.add_child(button)
		var picture := LibMapsDrawing.new()
		picture.set_meta(&"bare", true)
		picture.size = Vector2(1000, 700)
		button.add_child(picture)
		picture.show_only({"coast": ["coast", [30, 48, 44, 34, 58, 44, 74, 28, 92, 40, 110, 30, 132, 46]], "river": ["river", [40, 24, 58, 34, 66, 48, 88, 46, 100, 58, 124, 56]],
			"name": ["name", 82, 38, "Avalon"], "town": ["town", 82, 62], "rose": ["rose", 40, 48], "ship": ["ship", 82, 50], "monster": ["monster", 80, 52]}.get(TOOLS[i], [TOOLS[i], 82, 48]))
		if TOOLS[i] == "rose":
			picture.scale = Vector2.ONE * 0.75
			picture.position = Vector2(50, 16)
		var name_under := Label.new()
		Lettering.apply(name_under, "serif", 15, LibMaps.INK)
		name_under.text = "%d  %s" % [i + 1, CALLED[i]]
		name_under.position = Vector2(8, 68)
		button.add_child(name_under)
		_buttons.append(button)
	_label = Label.new()
	Lettering.apply(_label, "serif_italic", 22, Color("e9dfc6"))
	_layer.add_child(_label)


func _lay_out() -> void:
	var room := get_viewport().get_visible_rect().size
	var tall := minf(room.y - 150.0, (room.x - 320.0) * 0.7)
	_sheet.size = Vector2(tall / 0.7, tall)
	_sheet.position = Vector2((room.x + 180.0 - _sheet.size.x) / 2.0, 40.0)
	for i: int in _buttons.size():
		_buttons[i].position = Vector2(28, 40 + i * 98.0)
		var paint := StyleBoxFlat.new()
		paint.bg_color = Color("efe4c6") if i == tool else Color("c9b890")
		paint.border_color = Color("22355c") if i == tool else Color("7a623f")
		paint.set_border_width_all(4 if i == tool else 1)
		_buttons[i].add_theme_stylebox_override("panel", paint)
	var book := _book()
	_label.text = "Sheet %d of %d%s" % [int(book.on) + 1, MOST, "   On the wall" if int(book.hung) == int(book.on) else ""]
	_label.position = Vector2(_sheet.position.x, _sheet.position.y + _sheet.size.y + 6)


## The sheets, which one is on the board and which on the wall.
func _book() -> Dictionary:
	var library := Lanthorn.of(self)
	if library == null:
		return _own
	return library.memory.get_or_add("maps", {"sheets": [[]], "on": 0, "hung": -1})


func marks() -> Array:
	var book := _book()
	return (book.sheets as Array)[int(book.on)]


func refresh() -> void:
	_small.marks = marks()
	_sheet.marks = marks()
	_small.queue_redraw()
	_sheet.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _begin() -> void:
	_layer.visible = true
	_lay_out()
	refresh()


func _finish() -> void:
	_end_stroke()
	_end_name()
	_layer.visible = false
	refresh()
	_tell()


func _tell() -> void:
	var library := Lanthorn.of(self)
	if library != null:
		library.tell(&"maps_drawn")


func add_mark(mark: Array) -> void:
	marks().append(mark)
	refresh()


func undo() -> void:
	if not marks().is_empty():
		marks().pop_back()
		sound("lib_maps_paper", Vector3(0, 1, 0), -16.0, 1.2)
		refresh()


## Goes to the next sheet. An empty one comes after the last.
func next_sheet() -> void:
	var book := _book()
	var sheets: Array = book.sheets
	if int(book.on) == sheets.size() - 1 and sheets.size() < MOST and not marks().is_empty():
		sheets.append([])
	book.on = (int(book.on) + 1) % sheets.size()
	sound("lib_maps_paper", Vector3(0, 1, 0), -8.0)
	refresh()
	_lay_out()


## Hangs this sheet on the wall, or takes it down.
func hang() -> void:
	var book := _book()
	if marks().is_empty():
		_label.text = "There is nothing on it yet. Halloran would hang it anyway."
		return
	book.hung = -1 if int(book.hung) == int(book.on) else int(book.on)
	sound("lib_maps_card", Vector3(0, 1, 0), -8.0)
	_lay_out()
	_tell()


func choose(which: int) -> void:
	tool = which
	sound("lib_maps_tool", Vector3(0, 1, 0), -18.0, 1.2)
	_lay_out()


func _on_sheet(at: Vector2) -> Vector2:
	return (at - _sheet.position) / _sheet.size * LibMapsDrawing.SHEET


func _press(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			_touch((event as InputEventMouseButton).position)
		else:
			_end_stroke()
	elif event is InputEventMouseMotion and not _stroke.is_empty():
		_draw_to(_on_sheet((event as InputEventMouseMotion).position))
	elif event is InputEventKey and event.is_pressed():
		var key := event as InputEventKey
		if not _naming.is_empty():
			_type(key)
			return
		var pick := Captions.picked(event)
		if pick >= 0 and pick < TOOLS.size():
			choose(pick)
		elif not key.echo:
			match key.physical_keycode:
				KEY_Z: undo()
				KEY_N: next_sheet()
				KEY_H: hang()


func _touch(at: Vector2) -> void:
	for i: int in _buttons.size():
		if Rect2(_buttons[i].position, _buttons[i].size).has_point(at):
			_end_name()
			choose(i)
			return
	var place := _on_sheet(at)
	if not Rect2(Vector2(24, 24), LibMapsDrawing.SHEET - Vector2(48, 48)).has_point(place):
		return
	_end_name()
	match TOOLS[tool]:
		"coast", "river":
			_stroke = [TOOLS[tool], [int(place.x), int(place.y)]]
			add_mark(_stroke)
		"name":
			_naming = ["name", int(place.x), int(place.y), "_"]
			add_mark(_naming)
			_station.say_hint(HINT_NAME)
		_:
			add_mark([TOOLS[tool], int(place.x), int(place.y)])
			sound("lib_maps_stamp", Vector3(0, 1, 0), -8.0, randf_range(0.94, 1.06))


func _draw_to(place: Vector2) -> void:
	var flat: Array = _stroke[1]
	place = place.clamp(Vector2(24, 24), LibMapsDrawing.SHEET - Vector2(24, 24))
	if place.distance_to(Vector2(flat[-2], flat[-1])) < 4.0 or flat.size() >= LONGEST:
		return
	flat.append_array([int(place.x), int(place.y)])
	if flat.size() % 24 == 0:
		sound("lib_maps_pen", Vector3(0, 1, 0), -20.0, randf_range(0.9, 1.1))
	_sheet.queue_redraw()


func _end_stroke() -> void:
	_stroke = []


func _type(key: InputEventKey) -> void:
	var so_far: String = String(_naming[3]).trim_suffix("_")
	if key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER:
		_end_name()
		return
	if key.physical_keycode == KEY_BACKSPACE:
		so_far = so_far.left(-1)
	elif key.unicode >= 32 and so_far.length() < 28:
		so_far += char(key.unicode)
	_naming[3] = so_far + "_"
	_sheet.queue_redraw()


func _end_name() -> void:
	if _naming.is_empty():
		return
	_naming[3] = String(_naming[3]).trim_suffix("_").strip_edges()
	if String(_naming[3]).is_empty():
		marks().erase(_naming)
	_naming = []
	_station.say_hint(HINT)
	refresh()
