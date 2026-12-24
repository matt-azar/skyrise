class_name CathedralTranseptBook
extends Prop
## The book of remembrance. The player types a name and it stays there. Later, when nobody is
## looking, somebody lays a sprig of heather on the page.

const SPREAD := Vector2(0.56, 0.38)
const PIXELS := Vector2i(1320, 896)
const ROWS := 7
const LONGEST := 44

## The player's own lines: [date, name].
var written: Array = []
var typing := ""
var heather := false

var _station: PropStation
var _sheet: SubViewport
var _paper: Page
var _sprig: Node3D
var _at := 0


## Both pages, drawn when something changes.
class Page extends Control:
	var lines: Array = []
	var first := 0
	var typing := ""
	var writing := false

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("e6dcc2"))
		var half := size.x / 2.0
		for shade: int in 14: # The fold
			draw_rect(Rect2(half - 28 + shade * 4, 0, 4, size.y), Color(0.2, 0.14, 0.08, 0.17 - absf(shade - 6.5) * 0.024))
		for page: int in 2:
			var left := page * half + 56.0
			var wide := half - 112.0
			draw_string(Lettering.font("serif_bold"), Vector2(left, 88), "Remember" if page == 0 else "these", HORIZONTAL_ALIGNMENT_CENTER, wide, 46, Color("22438f") if page == 0 else Color("8a2430"))
			draw_line(Vector2(left + wide * 0.3, 112), Vector2(left + wide * 0.7, 112), Color("a8843f"), 2.5)
			for row: int in ROWS:
				var y := 200.0 + row * 92.0
				draw_line(Vector2(left, y + 14), Vector2(left + wide, y + 14), Color(0.35, 0.3, 0.2, 0.28), 1.5)
				var index := first + page * ROWS + row
				if index < lines.size():
					_write(String(lines[index][1]), Vector2(left, y), wide, Color("2a2622") if index % 3 else Color("33406e"))
				elif index == lines.size() and writing:
					_write(typing + "_", Vector2(left, y), wide, Color("25356b"))

	func _write(text: String, at: Vector2, room: float, ink: Color) -> void:
		var hand := Lettering.font("hand")
		var points := 48
		var wide := hand.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		if wide > room:
			points = int(points * room / wide)
		draw_string(hand, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


func _ready() -> void:
	remember()
	rounded(Vector3(SPREAD.x + 0.03, 0.01, SPREAD.y + 0.02), 0.003, Vector3(0, 0.005, 0), "cathedral_transept_blue")
	rounded(Vector3(SPREAD.x + 0.004, 0.02, SPREAD.y), 0.004, Vector3(0, 0.02, 0), "#d9cda8 r0.95")
	box(Vector3(0.012, 0.002, 0.12), Vector3(0.02, 0.031, SPREAD.y / 2.0 + 0.03), "#7d1d2a r0.7")
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	_paper = Page.new()
	_paper.size = Vector2(PIXELS)
	_sheet.add_child(_paper)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _sheet.get_texture()
	material.emission_enabled = true
	material.emission_texture = _sheet.get_texture()
	material.emission_energy_multiplier = 0.1
	material.roughness = 0.85
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	part(CathedralTransept.sheet(SPREAD, material), Vector3(0, 0.0308, 0)).rotation.x = -PI / 2.0
	var pen := pivot(Vector3(0.34, 0.012, 0.02))
	pen.rotation.y = 0.25
	tube([Vector3(0, 0, 0.09), Vector3(0, 0.004, 0), Vector3(0.012, 0.02, -0.11)], 0.0025, "#d8d2c2 r0.8", pen)
	part(Shapes.prism(PackedVector2Array([Vector2(0, -0.02), Vector2(0.014, 0.03), Vector2(0.008, 0.11), Vector2(-0.01, 0.12), Vector2(-0.014, 0.04)]), 0.0015, Blocks.material("#cfc8b6 r0.9")), Vector3(0.006, 0.012, -0.03), pen).rotation = Vector3(-PI / 2.0 + 0.12, 0, 0)
	_sprig = pivot(Vector3(0.05, 0.036, 0.13))
	_sprig.rotation.y = 0.7
	tube([Vector3(-0.09, 0, 0), Vector3(0, 0.003, 0.008), Vector3(0.09, 0.004, -0.006)], 0.0016, "#4a4630 r0.9", _sprig)
	for i: int in 16:
		ball(0.0048, Vector3(-0.02 + 0.0072 * i, 0.004, 0.007 * (1 if i % 2 else -1)), "#8a5f92 r0.9" if i % 4 else "#6f7a4a r0.9", _sprig)
	_station = station("Write a name in the book", "Type a name      [Enter]  Write it      [←] [→]  Pages      [Esc]  Step away",
			Vector3(SPREAD.x + 0.02, 0.07, SPREAD.y + 0.02), Vector3(0, 0.035, 0), Vector3(0, 0.48, 0.2), Vector3(0, 0.02, 0.0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_at = _last()
		_show())
	_station.finished.connect(func() -> void:
		typing = ""
		if is_inside_tree():
			_show())
	_at = _last()
	_show()


func lines() -> Array:
	return (CathedralTransept.data().remembered as Array) + written


func write(name_written: String) -> void:
	var clean := name_written.strip_edges()
	if clean.is_empty():
		return
	written.append([Time.get_date_string_from_system(), clean])
	sound("cathedral_transept_quill", Vector3(0, 0.05, 0), -8.0, randf_range(0.95, 1.05))
	typing = ""
	_at = _last()
	_show()
	fact("cathedral_remembered")
	if not heather:
		_lay_heather()


func _lay_heather() -> void:
	await get_tree().create_timer(20.0, false).timeout
	var here := Cathedral.of(self) if is_inside_tree() else null
	if here != null:
		here.when_unseen(self, Vector3(0, 0.05, 0), func() -> void:
			if not _station.in_use():
				heather = true
				_show())


func _last() -> int:
	return lines().size() / (ROWS * 2)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT:
		var next := clampi(_at + (1 if key.keycode == KEY_RIGHT else -1), 0, _last())
		if next != _at:
			_at = next
			sound("page", Vector3.ZERO, -8.0)
			_show()
	elif key.keycode == KEY_BACKSPACE:
		typing = typing.left(-1)
		_show()
	elif key.echo:
		return
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		write(typing)
	elif key.unicode >= 32 and key.unicode != 127 and typing.length() < LONGEST:
		typing += String.chr(key.unicode)
		_at = _last()
		_show()


func _show() -> void:
	_sprig.visible = heather
	_paper.lines = lines()
	_paper.first = _at * ROWS * 2
	_paper.typing = typing
	_paper.writing = _station.in_use()
	_paper.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func capture() -> Dictionary:
	return {"written": written, "heather": heather}


func restore(state: Dictionary) -> void:
	written = state.get("written", [])
	heather = bool(state.get("heather", false)) or not written.is_empty() # Somebody has been by since.
	_at = _last()
	_show()
