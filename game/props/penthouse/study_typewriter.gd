extends Prop
## A typewriter that types. Letters strike the page, the bell rings near the
## margin and Enter sends the carriage back. Step back and type again to strike
## something out. The page can be pulled out, carried and pinned up.

const Page := preload("res://game/props/penthouse/study_page.gd")
const BELL := 37
const LETTER := 0.21 / 800.0 * 15.27
const FIRST: Array[String] = ["Dear Mrs. Harlow,", "", "Dinner is on Thursday at 9:40.", "", "The elevator comes straight up. There will"]
## The rows of keys, from the back.
const KEYS: Array[String] = ["1234567890-", "QWERTYUIOP", "ASDFGHJKL;", "ZXCVBNM,.?"]

var _station: PropStation
var _carriage: Node3D
var _page: Page
var _row := 0
var _column := 0
var _keys: Dictionary[String, MeshInstance3D] = {}
var _bar: Node3D
var _pull: Interactable


func _ready() -> void:
	remember()
	_build_keys()
	_carriage = pivot(Vector3(0, 0.168, -0.062))
	var roller := cylinder(0.019, 0.27, Vector3.ZERO, "#0f0f10 r0.7", _carriage)
	roller.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var knob := cylinder(0.022, 0.022, Vector3(side * 0.152, 0, 0), "#0f0f10 r0.4", _carriage)
		knob.rotation.z = PI / 2.0
		rounded(Vector3(0.008, 0.03, 0.05), 0.003, Vector3(side * 0.134, 0.0, 0.0), "pent_brass", _carriage)
	tube([Vector3(-0.135, 0.01, 0.02), Vector3(-0.17, 0.03, 0.05), Vector3(-0.178, 0.032, 0.09)], 0.004, "pent_brass", _carriage)
	var bail := cylinder(0.003, 0.25, Vector3(0, 0.032, 0.014), "pent_brass", _carriage)
	bail.rotation.z = PI / 2.0
	_bar = pivot(Vector3(0, 0.115, 0.03))
	box(Vector3(0.004, 0.07, 0.003), Vector3(0, 0.035, 0), "#8a8c8e r0.3 m0.9", _bar)
	_bar.rotation.x = 1.3
	_bar.hide()
	_station = station("Type", "Type      [Enter]  New line      [Backspace]  Step back      [Tab]  Pull out the page      [Esc]  Stop",
			Vector3(0.36, 0.13, 0.36), Vector3(0, 0.07, 0.02), Vector3(0, 0.46, 0.25), Vector3(0, 0.125, 0.015))
	_station.field_of_view = 54.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if _page == null:
			_feed())
	_pull = handle("", Vector3(0.24, 0.13, 0.05), Vector3(0, 0.245, -0.075), _on_pull)
	_feed(false)
	_page.write(FIRST)
	_row = 4
	_column = FIRST[4].length()
	_place()


func capture() -> Variant:
	return {"page": _page.strikes if _page != null else null, "row": _row, "column": _column}


func restore(state: Variant) -> void:
	_remove_page()
	if state.page != null:
		_feed(false)
		_page.strikes = (state.page as Array).duplicate(true)
		_page.redraw()
	_row = int(state.row)
	_column = int(state.column)
	_place()


func _build_keys() -> void:
	var cap := Shapes.lathe(PackedVector2Array([Vector2(0.0088, 0), Vector2(0.0092, 0.004), Vector2(0.0078, 0.005), Vector2(0, 0.0045)]), Blocks.material("#141414 r0.35"), 12)
	var ring := Shapes.lathe(PackedVector2Array([Vector2(0.0096, 0), Vector2(0.0099, 0.0035), Vector2(0.0088, 0.0046)]), Blocks.material("pent_brass"), 12)
	for row: int in KEYS.size():
		for i: int in KEYS[row].length():
			var at := Vector3((i - (KEYS[row].length() - 1) / 2.0) * 0.0245 + (row % 2) * 0.004, 0.098 - row * 0.014, 0.075 + row * 0.027)
			var key := part(cap, at)
			key.visibility_range_end = 9.0
			part(ring, Vector3.ZERO, key).visibility_range_end = 9.0
			var letter := words(KEYS[row][i], 0.0085, Vector3(0, 0.0056, 0), Color("e8dcb8"), "sign", key)
			letter.rotation.x = -PI / 2.0
			letter.visibility_range_end = 1.8 # Forty words are too many from across the room.
			_keys[KEYS[row][i]] = key
	var space := part(Blocks.rounded_mesh(Vector3(0.15, 0.006, 0.013), 0.003, "#141414 r0.35"), Vector3(0, 0.04, 0.186))
	_keys[" "] = space


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or _page == null:
		return
	match key.keycode if key.keycode != 0 else key.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if not key.echo:
				new_line()
		KEY_BACKSPACE:
			_column = maxi(_column - 1, 0)
			sound("penthouse_study_dial", Vector3(0, 0.15, 0), -14.0, 0.8)
			_place()
		KEY_TAB:
			var by := _station.player
			_station.leave()
			_on_pull(by)
		_:
			if key.unicode >= 32 and key.unicode < 0x250 and not key.echo:
				type(char(key.unicode))


func type(letter: String) -> void:
	if _page == null:
		return
	if _row >= Page.ROWS: # The bottom of the sheet has gone past the letters.
		sound("click", Vector3(0, 0.15, 0), -10.0, 0.6)
		return
	if letter != " ":
		_page.strike(_row, _column, letter)
	sound("penthouse_study_key", Vector3(0, 0.12, 0), -7.0, randf_range(0.93, 1.07) * (0.85 if letter == " " else 1.0))
	_dip(letter.to_upper())
	_column += 1
	if _column == BELL:
		sound("penthouse_study_bell", Vector3(0, 0.15, 0), -12.0)
	if _column >= Page.COLUMNS:
		new_line()
	else:
		_place()


func new_line() -> void:
	_row = mini(_row + 1, Page.ROWS)
	_column = 0
	sound("penthouse_study_return", Vector3(0, 0.15, 0), -9.0)
	_place(0.3)


func _dip(letter: String) -> void:
	var key: MeshInstance3D = _keys.get(letter)
	if key != null:
		var rest: float = key.get_meta(&"rest", key.position.y)
		key.set_meta(&"rest", rest)
		var tween := create_tween()
		tween.tween_property(key, "position:y", rest - 0.007, 0.03)
		tween.tween_property(key, "position:y", rest, 0.07)
	if letter != " ":
		var swing := create_tween()
		_bar.show()
		swing.tween_property(_bar, "rotation:x", -0.5, 0.03)
		swing.tween_property(_bar, "rotation:x", 1.3, 0.06)
		swing.tween_callback(_bar.hide)


## Puts the carriage and the paper where the next letter goes.
func _place(seconds := 0.04) -> void:
	var x := 0.105 - (Page.MARGIN.x + (_column + 0.5) * Page.STEP.x) / Page.PIXELS.x * Page.SIZE.x
	if is_inside_tree():
		create_tween().tween_property(_carriage, "position:x", x, seconds)
	else:
		_carriage.position.x = x
	if _page != null:
		_page.show_rows(_row)
	_pull.prompt = "Pull out the page" if _page != null else "Feed in a new page"


func _feed(aloud := true) -> void:
	_page = Page.new()
	_page.position = Vector3(0, 0.0, 0.02)
	_page.rotation.x = -0.2
	_carriage.add_child(_page)
	_row = 0
	_column = 0
	if aloud:
		sound("penthouse_study_paper", Vector3(0, 0.15, 0), -9.0)
	_place()


func _remove_page() -> void:
	if _page != null:
		_carriage.remove_child(_page)
		_page.queue_free()
		_page = null


func _on_pull(player: Player) -> void:
	if _page == null:
		_feed()
		return
	var strikes := _page.strikes
	_remove_page()
	sound("penthouse_study_paper", Vector3(0, 0.15, 0), -8.0, 1.25)
	_place()
	Hands.of(player).take(held_page(strikes))


## A page to carry. F brings it up to read.
static func held_page(strikes: Array) -> Held:
	var held := Held.new(&"typed_page", "Typed page", Vector3(0.21, 0.004, 0.28))
	var page := Page.new()
	page.strikes = strikes
	page.redraw()
	page.rotation.x = -PI / 2.0
	page.position = Vector3(0, 0.002, 0.14)
	held.add_child(page)
	held.data["strikes"] = strikes
	var low := Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.17, -0.2, -0.42))
	var near := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -0.24))
	held.pose = low
	held.verb = "Read"
	held.on_use = func(player: Player) -> void:
		held.pose = near if held.pose == low else low
		held.verb = "Read" if held.pose == low else "Lower"
		held.basis = held.pose.basis
		Sounds.play(held, "page", Vector3.ZERO, -14.0)
		Hands.of(player).describe()
	return held
