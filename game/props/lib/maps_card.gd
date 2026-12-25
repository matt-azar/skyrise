class_name LibMapsCard
extends CanvasLayer
## A catalog card in the corner of the screen: what is being looked at, who
## made it, and a line about it.

var title: Label
var about: Label
var note: Label
var more: Label

var _panel: PanelContainer


func _init(width := 440.0) -> void:
	layer = 0
	visible = false
	_panel = PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = LibMaps.PAPER
	paper.border_color = Color("b9a67c")
	paper.set_border_width_all(1)
	paper.set_content_margin_all(18)
	paper.shadow_color = Color(0, 0, 0, 0.4)
	paper.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", paper)
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_panel.custom_minimum_size.x = width
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edges := MarginContainer.new() # Keeps the card's foot above the hint, however tall it is.
	edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edges.add_theme_constant_override("margin_left", 36)
	edges.add_theme_constant_override("margin_bottom", 90)
	add_child(edges)
	edges.add_child(_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(rows)
	title = _line(rows, "serif_bold", 25, LibMaps.INK)
	about = _line(rows, "serif_italic", 18, LibMaps.FADED)
	note = _line(rows, "hand", 23, Color("2c3d63"))
	more = _line(rows, "serif", 18, LibMaps.INK)


func write(new_title: String, new_about := "", new_note := "", new_more := "") -> void:
	for pair: Array in [[title, new_title], [about, new_about], [note, new_note], [more, new_more]]:
		(pair[0] as Label).text = pair[1]
		(pair[0] as Label).visible = not (pair[1] as String).is_empty()


func fade_to(amount: float) -> void:
	_panel.modulate.a = amount


func _line(rows: Control, font: String, size: int, color: Color) -> Label:
	var label := Label.new()
	Lettering.apply(label, font, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(label)
	return label
