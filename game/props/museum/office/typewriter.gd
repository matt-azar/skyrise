class_name MuseumTypewriter
extends Prop
## A typewriter that types. The page stays in it between visits, and a full or
## finished page goes on the pile.

const WIDE := 34 # Characters on a line.
const LINES := 16
const STEP := 0.0052
const LINE_STEP := 0.0085
const HINT := "Type     [Enter]  New line     [Tab]  Take out the page"
const ROLLER := Vector3(0, 0.172, -0.075)

var lines: PackedStringArray = [""]
var pages: Array = []

var _station: PropStation
var _carriage: Node3D
var _paper: Node3D
var _sheet: MeshInstance3D
var _text: Label3D
var _bars: Node3D
var _pile: Node3D
var _keys: Dictionary[int, MeshInstance3D] = {}
var _read: Interactable


func _ready() -> void:
	remember()
	var body := MuseumStores.Batch.new()
	var black := "#1b1d1c r0.28 m0.3"
	body.add(Blocks.rounded_mesh(Vector3(0.34, 0.05, 0.36), 0.02, black), Transform3D(Basis.IDENTITY, Vector3(0, 0.035, 0.0)), black)
	body.add(Blocks.rounded_mesh(Vector3(0.32, 0.1, 0.17), 0.025, black), Transform3D(Basis.IDENTITY, Vector3(0, 0.09, -0.075)), black)
	body.box(Vector3(0.13, 0.016, 0.002), Vector3(0, 0.108, 0.0108), "museum_brass")
	for side: float in [-1.0, 1.0]:
		body.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.006), Vector2(0.008, 0.012), Vector2(0.008, 0.02), Vector2(0, 0.02)]), null, 16),
				Transform3D(Basis.IDENTITY, Vector3(side * 0.095, 0.14, -0.03)), "#2c2a27 r0.4 m0.5")
	body.done(self)
	words("CORVID", 0.013, Vector3(0, 0.108, 0.0125), Color("1b1d1c"), "deco")
	_make_keys()
	_carriage = pivot(Vector3.ZERO)
	var rail := MuseumStores.Batch.new()
	var across := Basis(Vector3.BACK, PI / 2.0)
	rail.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.017, 0.31), Vector2(0, 0.31)]), null, 18), Transform3D(across, ROLLER + Vector3(0.155, 0, 0)), "#232120 r0.7")
	for side: float in [-1.0, 1.0]:
		rail.add(Shapes.sphere(Vector3(0.02, 0.036, 0.036), null, 12), Transform3D(Basis.IDENTITY, ROLLER + Vector3(side * 0.168, 0, 0)), "#1b1d1c r0.3")
	rail.box(Vector3(0.32, 0.008, 0.02), ROLLER + Vector3(0, -0.02, -0.012), "chrome")
	rail.box(Vector3(0.008, 0.008, 0.07), ROLLER + Vector3(-0.166, 0.018, 0.03), "chrome")
	rail.done(_carriage)
	_paper = pivot(ROLLER + Vector3(0, 0.012, 0.0165), _carriage)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.205, 1.0)
	sheet.material = _white()
	_sheet = part(sheet, Vector3.ZERO, _paper)
	_text = words("", 0.0082, Vector3(-WIDE * STEP / 2.0, 0, 0.0008), Color("26241f"), "typed", _paper)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_fit_type()
	_bars = pivot(Vector3(0, 0.13, -0.02))
	box(Vector3(0.004, 0.055, 0.003), Vector3(0, 0.0275, 0), "chrome", _bars)
	_pile = pivot(Vector3(0.34, 0.0, 0.0))
	_read = handle("Read the typed page", Vector3(0.21, 0.03, 0.28), Vector3(0, 0.012, 0), _read_page, _pile)
	_station = station("Use the typewriter", HINT, Vector3(0.38, 0.26, 0.4), Vector3(0, 0.13, 0),
			Vector3(0, 0.4, 0.2), Vector3(0, 0.165, -0.05))
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Dictionary:
	return {"lines": Array(lines), "pages": pages}


func restore(state: Dictionary) -> void:
	lines = PackedStringArray(state.get("lines", [""]))
	if lines.is_empty():
		lines = [""]
	pages = (state.get("pages", []) as Array).duplicate()
	_show()


func type(letter: String) -> void:
	var line := lines[-1]
	if line.length() >= WIDE:
		sound("museum_off_type_stop", ROLLER, -10.0)
		return
	lines[-1] = line + letter
	sound("museum_off_type_%d" % (randi() % 3), ROLLER, -6.0, randf_range(0.95, 1.06))
	_bars.rotation.x = -0.9
	create_tween().tween_property(_bars, "rotation:x", 0.0, 0.08)
	if line.length() + 1 == WIDE - 5:
		sound("museum_off_type_bell", ROLLER, -8.0)
	_show()


func new_line() -> void:
	sound("museum_off_type_return", ROLLER, -7.0)
	if lines.size() >= LINES:
		take_out()
		return
	lines.append("")
	_show(0.3)


func take_out() -> void:
	if "".join(lines).strip_edges().is_empty():
		return
	pages.append("\n".join(lines))
	if pages.size() > 20:
		pages.pop_front()
	lines = [""]
	sound("page", ROLLER, -8.0)
	_show(0.3)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			new_line()
		KEY_TAB:
			take_out()
		KEY_BACKSPACE:
			if not lines[-1].is_empty():
				lines[-1] = lines[-1].left(-1)
				sound("museum_off_type_stop", ROLLER, -14.0, 1.4)
				_show()
		_:
			if not _station._armed and key.physical_keycode == KEY_E:
				return # Still the press that sat the player down.
			if key.unicode >= 32 and key.unicode < 0x250:
				_push(key.physical_keycode)
				type(char(key.unicode))


func _push(code: int) -> void:
	if _keys.has(code):
		var cap := _keys[code]
		var home: float = cap.get_meta(&"home")
		cap.position.y = home - 0.012
		create_tween().tween_property(cap, "position:y", home, 0.09)


func _show(seconds := 0.05) -> void:
	_text.text = "\n".join(lines)
	var row := lines.size() - 1
	# The roller lifts the page, and the carriage carries it left letter by letter.
	# Only the part of the page that is above the roller shows.
	var out := 0.055 + row * LINE_STEP
	_sheet.scale.y = out
	_sheet.position.y = out / 2.0 - 0.018
	_text.position.y = row * LINE_STEP + LINE_STEP * 0.5
	var to := (WIDE / 2.0 - lines[-1].length()) * STEP
	create_tween().tween_property(_carriage, "position:x", to, seconds)
	for old: Node in _pile.get_children():
		if old is MeshInstance3D:
			old.queue_free()
	_read.enabled = not pages.is_empty()
	if not pages.is_empty():
		var stack := box(Vector3(0.21, 0.002 * pages.size(), 0.28), Vector3(0, 0.001 * pages.size(), 0), "#f1ecdd r0.9", _pile)
		stack.rotation.y = 0.06


## Matches the lettering's width to the machine's step.
func _fit_type() -> void:
	var font := Lettering.font("typed")
	var wide := font.get_string_size("n".repeat(20), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 20.0
	_text.font_size = 64
	_text.pixel_size = STEP / wide
	_text.line_spacing = LINE_STEP / _text.pixel_size - font.get_height(64)


func _read_page(player: Player) -> void:
	var page := Document.new()
	page.text = "museum_office/typed_page"
	Document.find("museum_office/typed_page")["pages"] = pages.map(func(text: String) -> Array:
		return [{"text": text, "points": 30}])
	page.position = _pile.position + Vector3(0, 0.03, 0)
	add_child(page)
	page.page = pages.size() - 1
	page._draw_page()
	page.finished.connect(func() -> void: get_tree().create_timer(0.5).timeout.connect(page.queue_free))
	page.use(player)


func _white() -> StandardMaterial3D:
	var material := Blocks.paint("#f1ecdd r0.9").duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = Color("f1ecdd")
	material.emission_energy_multiplier = 0.3
	return material


func _make_keys() -> void:
	var rows: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL;", "ZXCVBNM,./"]
	var cap := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0085, 0), Vector2(0.0092, 0.003), Vector2(0.0075, 0.0045), Vector2(0, 0.004)]), Blocks.material("#e8dfc6 r0.35"), 14)
	for row: int in rows.size():
		for column: int in rows[row].length():
			var at := Vector3((column - 4.5) * 0.026 + (row - 1.5) * 0.007, 0.096 - row * 0.012, 0.045 + row * 0.029)
			var key := part(cap, at)
			key.set_meta(&"home", at.y)
			_keys[rows[row].unicode_at(column)] = key
			var letter := words(rows[row][column], 0.0088, Vector3(0, 0.0046, 0), Color("1b1d1c"), "typed", key)
			letter.rotation.x = -PI / 2.0
	var bar := rounded(Vector3(0.14, 0.008, 0.014), 0.004, Vector3(0, 0.053, 0.163), "#1f1c1a r0.4")
	bar.set_meta(&"home", 0.053)
	_keys[KEY_SPACE] = bar
