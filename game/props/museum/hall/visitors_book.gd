extends Prop
## The visitors' book. Earlier years can be paged through, and the last page is
## open for the player's name. Names stay in the save.

const PATH := "res://data/museum/visitors.json"
const PAGE := Vector2(0.23, 0.31)
const PIXELS := Vector2i(1200, 809)
const LONGEST := 26
const ROOM := 9 # Names that fit on the open page.
const INKS: Array[String] = ["1f2a55", "2a2622", "274034", "4a2030"]

var signed: Array = []
var spread := 0
var typing := ""

var _years: Array = []
var _sheet: SubViewport
var _station: PropStation


func _ready() -> void:
	remember()
	_years = Building.read_json(PATH).years
	spread = spreads() - 1
	var board := pivot(Vector3(0, 1.075, 0.02))
	board.rotation_degrees.x = 24.0
	rounded(Vector3(PAGE.x * 2 + 0.03, 0.022, PAGE.y + 0.025), 0.006, Vector3(0, 0.011, 0), "#4a1c1a r0.6", board)
	for side: float in [-1.0, 1.0]:
		box(Vector3(PAGE.x, 0.018, PAGE.y), Vector3(side * PAGE.x / 2.0, 0.028, 0), "#d8cba8 r0.9", board)
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	add_child(_sheet)
	var paper := PlaneMesh.new()
	paper.size = Vector2(PAGE.x * 2, PAGE.y)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = _sheet.get_texture()
	ink.emission_enabled = true
	ink.emission_texture = _sheet.get_texture()
	ink.emission_energy_multiplier = 0.12
	ink.roughness = 0.8
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.material = ink
	part(paper, Vector3(0, 0.0375, 0), board)
	var pen := pivot(Vector3(0.27, 0.035, -0.02), board)
	tube([Vector3(0, 0.005, 0.07), Vector3(0, 0.007, -0.07)], 0.0045, "#15130f r0.25", pen)
	tube([Vector3(0, 0.005, 0.07), Vector3(0, 0.004, 0.085)], 0.002, "museum_brass", pen)
	var middle := board.transform * Vector3(0, 0.04, 0)
	var out := board.transform.basis.y.normalized()
	_station = station("Open visitors' book", "[←] [→]  Turn pages      [Enter]  Sign", Vector3(0.56, 0.22, 0.38),
			middle, middle + out * 0.36 + Vector3(0, 0, 0.012), middle)
	_station.pressed.connect(_on_pressed)
	_station.event_name = &"item_read"
	_station.finished.connect(func() -> void:
		typing = ""
		_draw_pages())
	_draw_pages()


func capture() -> Dictionary:
	return {"signed": signed}


func restore(state: Dictionary) -> void:
	signed = state.get("signed", [])
	_draw_pages()


## Two years to a spread. The last page is the player's.
func spreads() -> int:
	return ceili((_years.size() + 1) / 2.0)


func turn(step: int) -> void:
	var next := clampi(spread + step, 0, spreads() - 1)
	if next == spread:
		return
	spread = next
	sound("page", Vector3(0, 1.1, 0), -8.0, randf_range(0.8, 0.9))
	_draw_pages()


func sign_name(written: String) -> void:
	written = written.strip_edges().left(LONGEST)
	if written.is_empty():
		return
	signed.append(written)
	typing = ""
	sound("museum_pen", Vector3(0, 1.1, 0), -8.0)
	fact("museum/signed")
	_draw_pages()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1)
		return
	var open_page := spread == spreads() - 1
	match key.keycode:
		KEY_RIGHT:
			turn(1)
		KEY_LEFT:
			turn(-1)
		KEY_ENTER, KEY_KP_ENTER:
			if open_page and not key.echo:
				sign_name(typing)
		KEY_BACKSPACE:
			typing = typing.left(-1)
			_draw_pages()
		_:
			if not open_page:
				turn(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")))
			elif key.unicode >= 32 and typing.length() < LONGEST and not key.echo:
				typing += char(key.unicode)
				if typing.length() % 2 == 1:
					sound("museum_pen_tick", Vector3(0, 1.1, 0), -14.0, randf_range(0.9, 1.1))
				_draw_pages()


func _draw_pages() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	var back := ColorRect.new()
	back.color = Color("e9dfc3")
	back.size = Vector2(PIXELS)
	_sheet.add_child(back)
	for i: int in 14:
		var gutter := ColorRect.new()
		gutter.color = Color(0.3, 0.22, 0.12, 0.045)
		gutter.size = Vector2(4 + i * 5, PIXELS.y)
		gutter.position.x = PIXELS.x / 2.0 - gutter.size.x / 2.0
		back.add_child(gutter)
	for side: int in 2:
		var number := spread * 2 + side
		var left := side * PIXELS.x / 2.0 + 48.0
		if number < _years.size():
			_draw_year(back, _years[number], left)
		elif number == spreads() * 2 - 1:
			_draw_open(back, left)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_year(back: Control, year: Dictionary, left: float) -> void:
	_line(back, str(int(year.year)), "serif_bold", 40, Color("7a2a22"), Vector2(left, 34))
	var top := 104.0
	for i: int in (year.names as Array).size():
		_rule(back, left, top + 58)
		_line(back, year.names[i], "hand", 44, Color("16161c") if i == 0 else Color(INKS[(i * 5 + int(year.year)) % INKS.size()]), Vector2(left + 6, top))
		top += 66


func _draw_open(back: Control, left: float) -> void:
	_line(back, "This year", "serif_bold", 40, Color("7a2a22"), Vector2(left, 34))
	var names: Array = ["Ivy"]
	names.append_array(signed.slice(-(ROOM - 2)))
	for i: int in ROOM:
		var top := 104.0 + i * 66.0
		_rule(back, left, top + 58)
		if i < names.size():
			_line(back, names[i], "hand", 44, Color("16161c") if i == 0 else Color("1f2a55"), Vector2(left + 6, top))
		elif i == names.size():
			if typing.is_empty():
				_line(back, "Please sign", "serif", 26, Color(0.25, 0.2, 0.15, 0.4), Vector2(left + 6, top + 18))
			else:
				_line(back, typing + "|", "hand", 44, Color("1f2a55"), Vector2(left + 6, top))


func _rule(back: Control, left: float, top: float) -> void:
	var rule := ColorRect.new()
	rule.color = Color(0.25, 0.35, 0.5, 0.3)
	rule.position = Vector2(left, top)
	rule.size = Vector2(PIXELS.x / 2.0 - 96, 2)
	back.add_child(rule)


func _line(back: Control, text: String, font: String, size: int, color: Color, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	Lettering.apply(label, font, size, color)
	label.position = at
	back.add_child(label)
