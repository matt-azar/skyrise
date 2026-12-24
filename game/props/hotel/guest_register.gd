class_name HotelGuestRegister
extends Prop
## The guest register on the front desk. Every arrival since 1931 and no
## departures. The player can sign for room 2401. Later there is another line.

const PATH := "res://data/hotel_register.json"
const PAGE := Vector2(0.25, 0.33)
const PIXELS := Vector2i(900, 1188)
const TILT := deg_to_rad(18)
const LONGEST := 22
const ROOM := "2401"
const TURN_SECONDS := 0.4

## The two open pages, counting pairs from 0.
var spread := 0
var signed_name := ""
var echoed := false

var _pages: Array = []
var _book: Node3D
var _sheets: Array[SubViewport] = []
var _turner: Node3D
var _station: PropStation
var _typing := false
var _typed := ""
var _busy := false
var _key: Node3D


func _ready() -> void:
	remember()
	_pages = Building.read_json(PATH).pages
	spread = spreads() - 1
	_book = pivot(Vector3(0, 0.09, 0))
	_book.rotation.x = TILT
	rounded(Vector3(PAGE.x * 2 + 0.03, 0.012, PAGE.y + 0.025), 0.004, Vector3(0, -0.022, 0), "#3c1016 r0.5", _book)
	for side: float in [-1.0, 1.0]:
		box(Vector3(PAGE.x, 0.016, PAGE.y), Vector3(side * PAGE.x / 2.0, -0.0085, 0), "#e6dcc2 r0.9", _book)
		var sheet := SubViewport.new()
		sheet.size = PIXELS
		sheet.disable_3d = true
		add_child(sheet)
		_sheets.append(sheet)
		var plane := PlaneMesh.new()
		plane.size = PAGE
		var paper := StandardMaterial3D.new()
		paper.roughness = 0.8
		paper.albedo_texture = sheet.get_texture()
		paper.emission_enabled = true
		paper.emission_texture = sheet.get_texture()
		paper.emission_energy_multiplier = 0.15
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		plane.material = paper
		part(plane, Vector3(side * PAGE.x / 2.0, 0.0006, 0), _book)
	_turner = pivot(Vector3(0, 0.002, 0), _book)
	box(Vector3(PAGE.x, 0.0008, PAGE.y), Vector3(PAGE.x / 2.0, 0, 0), "#e9dfc6 r0.9", _turner)
	_turner.hide()
	var ribbon := box(Vector3(0.008, 0.001, 0.09), Vector3(0.01, -0.012, PAGE.y / 2.0 + 0.04), "hotel_velvet_red", _book)
	ribbon.rotation.x = 0.3
	_make_pen()
	var normal := Vector3.UP.rotated(Vector3.RIGHT, TILT)
	_station = station("Open the guest register", "", Vector3(PAGE.x * 2, 0.08, PAGE.y), Vector3(0, 0.09, 0), Vector3(0, 0.09, 0) + normal * 0.31, Vector3(0, 0.09, 0))
	_station.event_name = &"item_read"
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_say_keys)
	_station.finished.connect(func() -> void:
		_typing = false
		_typed = ""
		_draw())
	_draw()
	HotelPaper.every(self, 4.0, _maybe_echo)


func spreads() -> int:
	return ceili(_pages.size() / 2.0)


func reader() -> PropStation:
	return _station


func capture() -> Variant:
	return {"name": signed_name, "echo": echoed}


func restore(state: Variant) -> void:
	signed_name = state.name
	echoed = state.echo
	_draw()


func _on_pressed(event: InputEvent) -> void:
	if _typing:
		_type(event)
	elif event.is_action_pressed(&"right"):
		_turn(1)
	elif event.is_action_pressed(&"left"):
		_turn(-1)
	elif event.is_action_pressed(&"interact"):
		if spread < spreads() - 1:
			_turn(1)
		elif signed_name.is_empty():
			_typing = true
			_draw()
			_say_keys()
		else:
			_station.leave()


func _type(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.is_action_pressed(&"interact"):
		_sign()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_sign()
		return
	if key.keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
	elif key.unicode >= 32 and key.unicode != 127 and _typed.length() < LONGEST:
		_typed += char(key.unicode)
	else:
		return
	_draw()


func _sign() -> void:
	_typing = false
	signed_name = _typed.strip_edges()
	if signed_name.is_empty():
		signed_name = "A guest"
	_typed = ""
	_draw()
	_say_keys()
	sound("hotel_pen", Vector3(0, 0.1, 0), -6.0)
	Captions.say(self, "Room %s. Your key is beside the book." % ROOM)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.memory["checked_in"] = {"name": signed_name, "room": ROOM}
		hotel.tell(&"checked_in", {"room": ROOM, "name": signed_name})
	_lay_out_key()


## The key comes off its hook while the player is looking at the book.
func _lay_out_key() -> void:
	var rack := get_tree().get_first_node_in_group(HotelKeyRack.GROUP) as HotelKeyRack
	var key := rack.release(ROOM) if rack != null else HotelKeyRack.make(ROOM)
	if key == null: # The player has it already.
		return
	_key = pivot(Vector3(0.45, 0.002, 0.08))
	_key.rotation.y = -0.4
	_key.add_child(key)
	Blocks.light_from_probes(key)
	handle("Take the key to " + ROOM, Vector3(0.16, 0.08, 0.2), Vector3(0, 0.04, 0), func(player: Player) -> void:
		_key.remove_child(key)
		sound("hotel_key", _key.position, -8.0)
		Hands.of(player).take(key)
		_key.queue_free(), _key)


## Once the player has gone, somebody else signs in under their name.
func _maybe_echo() -> void:
	if signed_name.is_empty() or echoed or _station.in_use() or HotelPaper.is_near(self, 7.0):
		return
	var hotel := Hotel.of(self)
	if hotel != null and hotel.is_watched(_book.global_position):
		return
	echoed = true
	_draw()


func _turn(step: int) -> void:
	if _busy or spread + step < 0 or spread + step >= spreads():
		return
	_busy = true
	sound("page", Vector3(0, 0.1, 0), -8.0, randf_range(0.92, 1.02))
	_turner.show()
	_turner.rotation.z = 0.01 if step > 0 else PI - 0.01
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_turner, "rotation:z", PI / 2.0, TURN_SECONDS / 2.0)
	tween.tween_callback(func() -> void:
		spread += step
		_draw())
	tween.tween_property(_turner, "rotation:z", PI - 0.01 if step > 0 else 0.01, TURN_SECONDS / 2.0)
	tween.tween_callback(func() -> void:
		_turner.hide()
		_busy = false
		_say_keys())


func _say_keys() -> void:
	if _typing:
		_station.say_hint("Type your name      [Enter]  Sign")
	elif spread == spreads() - 1 and signed_name.is_empty():
		_station.say_hint("[E]  Sign your name      [A]  Turn back")
	else:
		_station.say_hint("[A] [D]  Turn pages")


func _draw() -> void:
	for side: int in 2:
		var number := spread * 2 + side
		var rows: Array = []
		var year := ""
		if number < _pages.size():
			rows = (_pages[number].rows as Array).duplicate()
			year = _pages[number].year
		if number == _pages.size() - 1:
			if not signed_name.is_empty() or _typing:
				rows.append({"day": "Today", "name": signed_name if not _typing else _typed + "_", "from": "Upstairs", "room": ROOM if not _typing else "", "pen": 0})
			else:
				rows.append({"day": "Today", "name": "x", "from": "", "room": "", "pen": 0})
			if echoed:
				rows.append({"day": "Today", "name": signed_name, "from": "The same", "room": "2508", "pen": 0})
		for old: Node in _sheets[side].get_children():
			old.queue_free()
		_sheets[side].add_child(_make_page(year, rows))
		_sheets[side].render_target_update_mode = SubViewport.UPDATE_ONCE


## Columns: left edge in dots, width, heading.
const COLUMNS := {"day": [44, 120, "Day"], "name": [168, 322, "Name"], "from": [494, 174, "From"], "room": [672, 96, "Room"], "out": [772, 112, "Left"]}
const TOP := 190
const LINE := 108
## Font, size and ink of each guest's hand. Ivy's is the last.
const PENS: Array[Array] = [["hand", 54, "25356b"], ["script", 38, "2a2622"], ["script", 42, "4a2030"], ["hand", 52, "1f3a30"], ["hand", 58, "1f6a3a"]]


func _make_page(year: String, rows: Array) -> Control:
	var page := ColorRect.new()
	page.color = Color("e9dfc6")
	page.size = PIXELS
	_write(page, year if not year.is_empty() else "The Evenholm", "deco", 52, Color("7a2a22"), Rect2(44, 30, 812, 80), HORIZONTAL_ALIGNMENT_CENTER)
	for id: String in COLUMNS:
		var column: Array = COLUMNS[id]
		_write(page, column[2], "serif", 26, Color("7a2a22"), Rect2(column[0], 128, column[1], 40))
		_rule(page, Rect2(int(column[0]) - 10, 124, 2, TOP + 8 * LINE - 60), Color("c08a78"))
	for i: int in 9:
		_rule(page, Rect2(34, TOP - 10 + i * LINE, 832, 2), Color("9fb0b8"))
	for i: int in rows.size():
		var row: Dictionary = rows[i]
		var pen: Array = PENS[int(row.get("pen", 0))]
		for id: String in ["day", "name", "from", "room"]:
			var column: Array = COLUMNS[id]
			var big: float = 1.0 if id == "name" else 0.78
			_write(page, row[id], pen[0], roundi(float(pen[1]) * big), Color(String(pen[2])), Rect2(column[0], TOP + i * LINE - 8, column[1], LINE))
	return page


func _write(page: Control, text: String, font: String, points: int, ink: Color, at: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face := Lettering.font(font)
	while points > 16 and face.get_multiline_string_size(text, align, at.size.x, points).y > at.size.y: # Long names are squeezed in.
		points -= 2
	while points > 16 and _widest_word(face, text, points) > at.size.x:
		points -= 2
	var label := Label.new()
	label.text = text
	label.position = at.position
	label.custom_minimum_size = at.size
	label.size = at.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("line_spacing", -8)
	Lettering.apply(label, font, points, ink)
	page.add_child(label)


func _widest_word(face: Font, text: String, points: int) -> float:
	var widest := 0.0
	for word: String in text.split(" "):
		widest = maxf(widest, face.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
	return widest


func _rule(page: Control, at: Rect2, ink: Color) -> void:
	var line := ColorRect.new()
	line.color = ink
	line.position = at.position
	line.size = at.size
	page.add_child(line)


func _make_pen() -> void:
	var stand := Vector3(-0.38, 0, -0.06)
	rounded(Vector3(0.13, 0.022, 0.085), 0.006, stand + Vector3(0, 0.011, 0), "marble_black")
	lathe([Vector2(0.0, 0), Vector2(0.022, 0), Vector2(0.026, 0.02), Vector2(0.016, 0.032), Vector2(0.018, 0.036), Vector2(0, 0.036)], stand + Vector3(-0.035, 0.022, 0), "hotel_gold")
	var pen := pivot(stand + Vector3(0.03, 0.024, 0))
	pen.rotation = Vector3(-0.5, 0, -0.35)
	lathe([Vector2(0.0, 0), Vector2(0.004, 0.02), Vector2(0.0055, 0.09), Vector2(0.004, 0.15), Vector2(0, 0.155)], Vector3.ZERO, "#101012 r0.2", pen)
	cylinder(0.0062, 0.006, Vector3(0, 0.085, 0), "hotel_gold", pen)
