extends SkyProgram
## A page to type on. The computer remembers it.

var _page := TextEdit.new()
var _count: Label


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	fill(column)
	_page.name = "Page"
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.placeholder_text = "Type a note."
	_page.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_page.context_menu_enabled = false
	_page.caret_blink = true
	_page.add_theme_font_size_override("font_size", 27)
	_page.add_theme_constant_override("line_spacing", 5)
	for state: String in ["normal", "focus"]:
		_page.add_theme_stylebox_override(state, SkyLook.box(SkyLook.PAPER if state == "normal" else Color(0, 0, 0, 0), 0, 30, 20))
	_page.add_theme_color_override("font_color", SkyLook.PAPER_INK)
	_page.add_theme_color_override("font_placeholder_color", Color(SkyLook.PAPER_INK, 0.45))
	_page.add_theme_color_override("caret_color", SkyLook.DEEP_AMBER)
	_page.add_theme_color_override("selection_color", Color(SkyLook.AMBER, 0.4))
	column.add_child(_page)
	var foot := SkyLook.panel(SkyLook.PANEL, 0, 16, 5)
	_count = SkyLook.label("", 19, SkyLook.DIM, SkyLook.PLAIN)
	foot.add_child(_count)
	column.add_child(foot)
	_page.text = os.note()
	_page.text_changed.connect(_on_changed)
	_page.set_caret_line(_page.get_line_count() - 1)
	_page.set_caret_column(_page.get_line(_page.get_line_count() - 1).length())
	_show_count()


func _take_keys() -> void:
	_page.grab_focus()


func _on_changed() -> void:
	os.keep_note(_page.text)
	_show_count()


func _show_count() -> void:
	var words := _page.text.replace("\n", " ").split(" ", false).size()
	_count.text = "Saved on this computer.   %d %s" % [words, "word" if words == 1 else "words"]
