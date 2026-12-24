extends SkyProgram
## Pictures, from data/skyos/photos.json, and whatever was painted here.

const SMALL := Vector2(132, 84)

var _photos: Array[Dictionary] = []
var _pictures: Array[Texture2D] = []
var _at := 0
var _picture := TextureRect.new()
var _caption: Label
var _date: Label
var _row := HBoxContainer.new()
var _strip := ScrollContainer.new()


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	_photos = SkyOS.shared_with("photos", os.user)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	fill(column, 14)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_picture)
	var words := strip()
	column.add_child(words)
	_caption = SkyLook.label("", 24)
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_caption)
	_date = SkyLook.label("", 20, SkyLook.DIM, SkyLook.PLAIN)
	words.add_child(_date)
	words.add_child(SkyLook.button("Use as wallpaper", _use_as_wallpaper))
	words.add_child(SkyLook.button("Plain wallpaper", func() -> void: os.set_wallpaper("")))
	_strip.custom_minimum_size.y = SMALL.y + 16
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.add_child(_row)
	_row.add_theme_constant_override("separation", 8)
	column.add_child(_strip)
	for i: int in _photos.size():
		_pictures.append(load(_path(i)) as Texture2D)
		var small := Button.new()
		small.focus_mode = Control.FOCUS_NONE
		small.custom_minimum_size = SMALL
		small.pressed.connect(_go.bind(i))
		small.draw.connect(func() -> void:
			small.draw_texture_rect(_pictures[i], Rect2(Vector2.ZERO, SMALL), false)
			small.draw_rect(Rect2(Vector2.ONE, SMALL - Vector2.ONE * 2),
					SkyLook.AMBER if i == _at else SkyLook.LINE, false, 3.0 if i == _at else 1.0))
		_row.add_child(small)
	_go(0)


func _take_keys() -> void:
	grab_focus()


func _show(what: Dictionary) -> void:
	for i: int in _photos.size():
		if _photos[i].file == what.get("photo", ""):
			_go(i)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_right", true):
		_go((_at + 1) % _photos.size())
	elif event.is_action_pressed(&"ui_left", true):
		_go(posmod(_at - 1, _photos.size()))
	else:
		return
	accept_event()


func _path(index: int) -> String:
	return "res://art/skyos/%s.jpg" % _photos[index].file


func _go(index: int) -> void:
	if _photos.is_empty():
		_caption.text = "No photos."
		return
	_at = index
	_picture.texture = _pictures[index]
	_caption.text = _photos[index].caption
	_date.text = _photos[index].get("date", "")
	for small: Node in _row.get_children():
		(small as Control).queue_redraw()
	_strip.ensure_control_visible(_row.get_child(index) as Control)


func _use_as_wallpaper() -> void:
	if not _photos.is_empty():
		os.set_wallpaper(_path(_at))
