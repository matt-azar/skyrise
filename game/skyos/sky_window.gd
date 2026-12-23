class_name SkyWindow
extends Control
## One window on the SkyOS desktop: a title bar to drag, a corner to stretch,
## and a program inside.

signal close_wanted
signal hide_wanted

const BAR := 40.0
const LEAST := Vector2(360, 260)

var program: SkyProgram
var title := ""
var icon: Array = []
var active := false:
	set(value):
		active = value
		queue_redraw()
		if _bar != null:
			_bar.queue_redraw()
var is_full := false

var _bar := Control.new()
var _body := Control.new()
var _grip := Control.new()
var _small := Rect2()
var _held := Vector2.INF # Where the pointer took hold.


func _init(new_program: SkyProgram, about: Dictionary) -> void:
	program = new_program
	title = about.title
	icon = about.icon
	size = Vector2(about.size[0], about.size[1])
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bar)
	_bar.draw.connect(_paint_bar)
	_bar.gui_input.connect(_on_bar)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	_bar.add_child(buttons)
	for kind: String in ["hide", "grow", "close"]:
		buttons.add_child(_corner_button(kind))
	buttons.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	add_child(_body)
	_body.clip_contents = true
	_body.add_child(program)
	program.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_grip)
	_grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	_grip.gui_input.connect(_on_grip)
	_grip.draw.connect(func() -> void:
		for i: int in 3:
			_grip.draw_line(Vector2(16, 5 + i * 4), Vector2(5 + i * 4, 16), SkyLook.LINE, 1.0, true))
	resized.connect(_lay_out)
	_lay_out()


func toggle_full() -> void:
	is_full = not is_full
	if is_full:
		_small = Rect2(position, size)
		position = Vector2.ZERO
		size = (get_parent() as Control).size
	else:
		position = _small.position
		size = _small.size
	_grip.visible = not is_full
	queue_redraw()


func _lay_out() -> void:
	_bar.size = Vector2(size.x, BAR)
	_body.position = Vector2(1, BAR)
	_body.size = size - Vector2(2, BAR + 1)
	_grip.size = Vector2(18, 18)
	_grip.position = size - _grip.size
	queue_redraw()


func _draw() -> void:
	if not is_full:
		var shade := SkyLook.box(Color(0, 0, 0, 0))
		shade.draw_center = false
		shade.shadow_color = Color(0, 0, 0, 0.45 if active else 0.25)
		shade.shadow_size = 18 if active else 10
		shade.shadow_offset = Vector2(0, 5)
		draw_style_box(shade, Rect2(Vector2.ZERO, size))
	var edge := SkyLook.LINE.lerp(SkyLook.AMBER, 0.35) if active else SkyLook.LINE
	var frame := SkyLook.box(SkyLook.PANEL, 0 if is_full else 7, 0, 0, edge)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))


func _paint_bar() -> void:
	var back := SkyLook.box(SkyLook.RAISED if active else SkyLook.PANEL)
	back.corner_radius_top_left = 0 if is_full else 6
	back.corner_radius_top_right = back.corner_radius_top_left
	_bar.draw_style_box(back, Rect2(1, 1, size.x - 2, BAR - 1))
	_bar.draw_rect(Rect2(1, BAR - 2, size.x - 2, 2), SkyLook.AMBER if active else SkyLook.LINE)
	SkyLook.draw_icon(_bar, icon, Vector2(11, 8), 23)
	SkyLook.write(_bar, title, Vector2(43, 6), size.x - 170, 23, SkyLook.INK if active else SkyLook.DIM)


func _corner_button(kind: String) -> Button:
	var made := Button.new()
	made.name = kind.capitalize()
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(34, 28)
	made.add_theme_stylebox_override("normal", SkyLook.box(Color(0, 0, 0, 0), 5))
	made.add_theme_stylebox_override("hover", SkyLook.box(SkyLook.RED if kind == "close" else SkyLook.HOVER, 5))
	made.draw.connect(_paint_corner_button.bind(made, kind))
	made.pressed.connect(_on_corner_button.bind(kind))
	return made


func _paint_corner_button(on: Button, kind: String) -> void:
	var middle := on.size / 2.0
	match kind:
		"hide":
			on.draw_line(middle + Vector2(-6, 4), middle + Vector2(6, 4), SkyLook.INK, 2.0)
		"grow":
			on.draw_rect(Rect2(middle - Vector2(6, 5), Vector2(12, 10)), SkyLook.INK, false, 2.0)
		"close":
			on.draw_line(middle - Vector2(5, 5), middle + Vector2(5, 5), SkyLook.INK, 2.0, true)
			on.draw_line(middle + Vector2(-5, 5), middle + Vector2(5, -5), SkyLook.INK, 2.0, true)


func _on_corner_button(kind: String) -> void:
	match kind:
		"hide":
			hide_wanted.emit()
		"grow":
			toggle_full()
		"close":
			close_wanted.emit()


func _on_bar(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.global_position - position if event.pressed else Vector2.INF
		if event.pressed and event.double_click:
			_held = Vector2.INF
			toggle_full()
	elif event is InputEventMouseMotion and _held.is_finite() and not is_full:
		var room := (get_parent() as Control).size
		position = (event.global_position - _held).clamp(
				Vector2(120 - size.x, 0), Vector2(room.x - 120, room.y - BAR))


func _on_grip(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = size - event.global_position if event.pressed else Vector2.INF
	elif event is InputEventMouseMotion and _held.is_finite():
		size = (event.global_position + _held).clamp(LEAST, (get_parent() as Control).size - position)
