extends SkyProgram
## A small painting program. The picture stays on the computer.

const SHEET := Vector2i(720, 440)
const COLORS: Array[String] = [
	"#1b2030", "#5b6478", "#a9b1c0", "#ffffff", "#8c2f2a", "#e0634f", "#f3ac3f", "#f8dd8a",
	"#2f6b4a", "#7fb77e", "#1f4e79", "#5fa3d1", "#4c3a78", "#b48ac9", "#6a4528", "#d9b48f",
]
const TOOLS: Array[String] = ["Brush", "Line", "Box", "Fill", "Eraser"]
const SIZES: Array[int] = [2, 6, 14, 30]
const UNDOS := 12

var sheet: Image

var _tool := "Brush"
var _color := Color(COLORS[0])
var _size := 6
var _texture: ImageTexture
var _face := Control.new()
var _undo: Array[Image] = []
var _from := Vector2.INF # Where the stroke began, or its last point.
var _choices: Dictionary[String, Button] = {}
var _swatches := GridContainer.new()


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	_load_sheet()
	_texture = ImageTexture.create_from_image(sheet)
	var parts := HBoxContainer.new()
	parts.add_theme_constant_override("separation", 12)
	fill(parts, 12)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 136
	side.add_theme_constant_override("separation", 6)
	parts.add_child(side)
	for id: String in TOOLS:
		side.add_child(_choice(id, func() -> void:
			_tool = id
			_show_choices()))
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 4)
	side.add_child(sizes)
	for points: int in SIZES:
		var pick := _choice(str(points), func() -> void:
			_size = points
			_show_choices())
		pick.text = ""
		pick.custom_minimum_size = Vector2(31, 34)
		pick.draw.connect(func() -> void:
			pick.draw_circle(pick.size / 2.0, clampf(points * 0.42, 1.5, 11.0), SkyLook.INK, true, -1.0, true))
		sizes.add_child(pick)
	_swatches.columns = 4
	_swatches.add_theme_constant_override("h_separation", 4)
	_swatches.add_theme_constant_override("v_separation", 4)
	side.add_child(_swatches)
	for code: String in COLORS:
		var swatch := Button.new()
		swatch.focus_mode = Control.FOCUS_NONE
		swatch.custom_minimum_size = Vector2(31, 31)
		swatch.pressed.connect(func() -> void:
			_color = Color(code)
			_show_choices())
		swatch.draw.connect(func() -> void:
			var chosen := _color == Color(code)
			swatch.draw_style_box(SkyLook.box(Color(code), 5, 0, 0, SkyLook.AMBER if chosen else SkyLook.LINE),
					Rect2(Vector2.ZERO, swatch.size))
			if chosen:
				swatch.draw_rect(Rect2(Vector2.ONE, swatch.size - Vector2.ONE * 2), SkyLook.AMBER, false, 3.0))
		_swatches.add_child(swatch)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(gap)
	side.add_child(SkyLook.button("Undo", undo))
	side.add_child(SkyLook.button("Clear", func() -> void:
		_remember()
		sheet.fill(Color.WHITE)
		_done()))
	_face.name = "Sheet"
	_face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_face.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_face.draw.connect(func() -> void: _face.draw_texture_rect(_texture, _paper(), false))
	_face.gui_input.connect(_on_paper)
	parts.add_child(_face)
	_show_choices()


func _take_keys() -> void:
	grab_focus()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.ctrl_pressed and event.keycode == KEY_Z:
		undo()
		accept_event()


func undo() -> void:
	if not _undo.is_empty():
		sheet = _undo.pop_back()
		_done()


func _load_sheet() -> void:
	var kept := Image.new()
	var bytes := Marshalls.base64_to_raw(memory().get("picture", ""))
	if not bytes.is_empty() and kept.load_png_from_buffer(bytes) == OK and kept.get_size() == SHEET:
		kept.convert(Image.FORMAT_RGB8)
		sheet = kept
		return
	sheet = Image.create_empty(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)


## Where the sheet is drawn, as large as fits.
func _paper() -> Rect2:
	var zoom := minf(_face.size.x / SHEET.x, _face.size.y / SHEET.y)
	return Rect2((_face.size - Vector2(SHEET) * zoom) / 2.0, Vector2(SHEET) * zoom)


func _on_paper(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var paper := _paper()
	var at := ((event as InputEventMouse).position - paper.position) / paper.size * Vector2(SHEET)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			grab_focus()
			_remember()
			if _tool == "Fill":
				_pour(Vector2i(at))
				_done()
				return
			_from = at
			_draw_to(at)
		elif _from.is_finite():
			_draw_to(at)
			_from = Vector2.INF
			_done()
	elif event is InputEventMouseMotion and _from.is_finite():
		_draw_to(at)


func _draw_to(at: Vector2) -> void:
	match _tool:
		"Brush", "Eraser":
			_line(_from, at)
			_from = at
		"Line":
			sheet.copy_from(_undo.back())
			_line(_from, at)
		"Box":
			sheet.copy_from(_undo.back())
			_line(_from, Vector2(at.x, _from.y))
			_line(Vector2(at.x, _from.y), at)
			_line(at, Vector2(_from.x, at.y))
			_line(Vector2(_from.x, at.y), _from)
	_texture.update(sheet)
	_face.queue_redraw()


func _line(from: Vector2, to: Vector2) -> void:
	var color := Color.WHITE if _tool == "Eraser" else _color
	var reach := _size / 2.0
	var steps := maxi(1, ceili(from.distance_to(to) / maxf(1.0, reach * 0.5)))
	for i: int in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		for y: int in range(floori(-reach), ceili(reach) + 1):
			var half := sqrt(maxf(0.0, reach * reach - y * y))
			sheet.fill_rect(Rect2i(roundi(at.x - half), roundi(at.y) + y, maxi(1, roundi(half * 2.0)) if absf(y) <= reach else 0, 1), color)


## Fills the patch of one color around a point.
func _pour(at: Vector2i) -> void:
	if not Rect2i(Vector2i.ZERO, SHEET).has_point(at):
		return
	var old := sheet.get_pixelv(at).to_rgba32()
	if old == _color.to_rgba32():
		return
	var edge: Array[Vector2i] = [at]
	while not edge.is_empty():
		var spot: Vector2i = edge.pop_back()
		if sheet.get_pixelv(spot).to_rgba32() != old:
			continue
		var left := spot.x
		while left > 0 and sheet.get_pixel(left - 1, spot.y).to_rgba32() == old:
			left -= 1
		var right := spot.x
		while right < SHEET.x - 1 and sheet.get_pixel(right + 1, spot.y).to_rgba32() == old:
			right += 1
		sheet.fill_rect(Rect2i(left, spot.y, right - left + 1, 1), _color)
		for y: int in [spot.y - 1, spot.y + 1]:
			if y < 0 or y >= SHEET.y:
				continue
			var was_old := false
			for x: int in range(left, right + 1):
				var is_old := sheet.get_pixel(x, y).to_rgba32() == old
				if is_old and not was_old:
					edge.append(Vector2i(x, y))
				was_old = is_old


func _remember() -> void:
	_undo.append(sheet.duplicate() as Image)
	if _undo.size() > UNDOS:
		_undo.pop_front()


func _done() -> void:
	_texture.update(sheet)
	_face.queue_redraw()
	memory()["picture"] = Marshalls.raw_to_base64(sheet.save_png_to_buffer())


func _choice(id: String, action: Callable) -> Button:
	var made := SkyLook.button(id, action)
	made.toggle_mode = true
	_choices[id] = made
	return made


func _show_choices() -> void:
	for id: String in _choices:
		_choices[id].set_pressed_no_signal(id == _tool or id == str(_size))
	for swatch: Node in _swatches.get_children():
		(swatch as Control).queue_redraw()
