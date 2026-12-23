extends ScreenStation
## A desk computer. M0 stand-in for SkyOS: one notepad that remembers its text.

var _notes: TextEdit


func _init() -> void:
	super()
	prompt = "Use computer"


func _make_interface() -> Control:
	var desktop := ColorRect.new()
	desktop.color = Color(0.09, 0.16, 0.22)
	desktop.size = pixels
	var title := Label.new()
	title.text = "SkyOS   Notes"
	title.position = Vector2(32, 18)
	title.add_theme_font_size_override("font_size", 34)
	desktop.add_child(title)
	_notes = TextEdit.new()
	_notes.position = Vector2(32, 80)
	_notes.size = Vector2(pixels) - Vector2(64, 150)
	_notes.placeholder_text = "Type a note."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.add_theme_font_size_override("font_size", 28)
	desktop.add_child(_notes)
	var hint := Label.new()
	hint.text = "Esc to step away"
	hint.position = Vector2(32, pixels.y - 54)
	hint.add_theme_font_size_override("font_size", 24)
	desktop.add_child(hint)
	return desktop


func _ready() -> void:
	super()
	_notes.text = Save.section("stations").get(station_key(), "")


func _begin() -> void:
	super()
	_notes.grab_focus()


func _finish() -> void:
	Save.section("stations")[station_key()] = _notes.text
	super()
