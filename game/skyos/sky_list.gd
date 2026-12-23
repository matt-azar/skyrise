class_name SkyList
extends ScrollContainer
## A list of rows to pick from, by mouse or arrow keys. A row is a dictionary
## with `title`, and if wanted `detail`, `side` (small text at the right), `new`
## (a dot) and `icon` (shapes for SkyLook.draw_icon).

signal chosen(index: int)
## Double-clicked, or Enter.
signal opened(index: int)

const TALL := 68.0
const SHORT := 42.0

var rows: Array[Dictionary] = []
var selected := -1

var _face := Control.new()


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_face.focus_mode = Control.FOCUS_ALL
	_face.draw.connect(_paint)
	_face.gui_input.connect(_on_input)
	_face.focus_entered.connect(_face.queue_redraw)
	_face.focus_exited.connect(_face.queue_redraw)
	add_child(_face)


func set_rows(new_rows: Array[Dictionary], select := -1) -> void:
	rows = new_rows
	selected = select if select < rows.size() else -1
	_face.custom_minimum_size.y = rows.size() * _height()
	_face.queue_redraw()


func choose(index: int) -> void:
	if index < 0 or index >= rows.size():
		return
	selected = index
	var top := index * _height()
	if top < scroll_vertical:
		scroll_vertical = int(top)
	elif top + _height() > scroll_vertical + size.y:
		scroll_vertical = int(top + _height() - size.y)
	_face.queue_redraw()
	chosen.emit(index)


func take_keys() -> void:
	_face.grab_focus()


func redraw() -> void:
	_face.queue_redraw()


func _height() -> float:
	return TALL if rows.any(func(row: Dictionary) -> bool: return row.has("detail")) else SHORT


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var index := int((event as InputEventMouseButton).position.y / _height())
		choose(index)
		if event.double_click and index < rows.size():
			opened.emit(index)
		_face.accept_event()
	elif event.is_action_pressed(&"ui_down", true):
		choose(mini(selected + 1, rows.size() - 1))
		_face.accept_event()
	elif event.is_action_pressed(&"ui_up", true):
		choose(maxi(selected - 1, 0))
		_face.accept_event()
	elif event.is_action_pressed(&"ui_accept") and selected >= 0:
		opened.emit(selected)
		_face.accept_event()


func _paint() -> void:
	var height := _height()
	var wide := _face.size.x
	for i: int in rows.size():
		var row := rows[i]
		var top := i * height
		if i == selected:
			_face.draw_rect(Rect2(0, top, wide, height), SkyLook.HOVER if _face.has_focus() else SkyLook.RAISED)
			_face.draw_rect(Rect2(0, top, 4, height), SkyLook.AMBER)
		_face.draw_line(Vector2(0, top + height), Vector2(wide, top + height), Color(SkyLook.LINE, 0.5))
		var left := 16.0
		if row.has("icon"):
			SkyLook.draw_icon(_face, row.icon, Vector2(12, top + height / 2.0 - 12), 24)
			left = 46.0
		if row.get("new", false):
			_face.draw_circle(Vector2(left + 4, top + 21), 5, SkyLook.AMBER, true, -1.0, true)
			left += 18.0
		var side := String(row.get("side", ""))
		var room := wide - left - 14.0
		if not side.is_empty():
			var side_wide := SkyLook.text_width(side, 18, SkyLook.PLAIN)
			SkyLook.write(_face, side, Vector2(wide - side_wide - 12, top + 11), side_wide + 4, 18, SkyLook.DIM, SkyLook.PLAIN)
			room -= side_wide + 10
		SkyLook.write(_face, row.title, Vector2(left, top + 7), room, 23, SkyLook.INK)
		if row.has("detail"):
			SkyLook.write(_face, row.detail, Vector2(16, top + 36), wide - 30, 20, SkyLook.DIM, SkyLook.PLAIN)
