class_name CathedralOrganTip
extends CanvasLayer
## One line at the bottom of the screen that says what the mouse is over at the organ's console.

var _line: Label


func _init() -> void:
	_line = Label.new()
	_line.anchor_left = 0.2
	_line.anchor_right = 0.8
	_line.anchor_top = 0.83
	_line.anchor_bottom = 0.83
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override("font_size", 24)
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_line.add_theme_constant_override("outline_size", 7)
	add_child(_line)


func say(text: String) -> void:
	if _line.text != text:
		_line.text = text
