class_name LibBinderyOrder
extends CanvasLayer
## The order for the little press: what to print, seen as it will come out.

signal ordered
signal typed

var about: Dictionary

var _view: SubViewport
var _names := Label.new()
var _kind: Button


func _init(card: Dictionary) -> void:
	about = card
	layer = 3


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.03, 0.03, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	_view = LibBinderyPage.picture(about)
	add_child(_view)
	var paper := ColorRect.new()
	paper.color = Color("e8dfc8")
	paper.custom_minimum_size = Vector2(864, 576)
	column.add_child(paper)
	var ink := TextureRect.new()
	ink.texture = _view.get_texture()
	ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	ink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.add_child(ink)
	for line: String in ["line_1", "line_2"]:
		var field := LineEdit.new()
		field.text = about[line]
		field.max_length = 44 if line == "line_1" else 60
		field.context_menu_enabled = false
		field.placeholder_text = "The large line" if line == "line_1" else "The small line"
		field.add_theme_font_override("font", Lettering.font("typed"))
		field.add_theme_font_size_override("font_size", 26)
		field.text_changed.connect(func(words: String) -> void:
			about[line] = words
			typed.emit()
			_draw())
		column.add_child(field)
		if line == "line_1":
			field.grab_focus()
			field.select_all()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	_kind = _button(row, "", func() -> void:
		about.plate = not bool(about.plate)
		_draw())
	_button(row, "◂ Picture", _change.bind("ornament", -1))
	_button(row, "Picture ▸", _change.bind("ornament", 1))
	_button(row, "Type ▸", _change.bind("face", 1))
	var last := _button(row, "Print it", func() -> void: ordered.emit())
	last.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	Lettering.apply(_names, "serif_italic", 22, Color("c9b892"))
	column.add_child(_names)
	_draw()


func _button(row: HBoxContainer, words: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	row.add_child(button)
	return button


func _change(what: String, by: int) -> void:
	about[what] = posmod(int(about[what]) + by, (LibBinderyJob.data()["ornaments" if what == "ornament" else "faces"] as Array).size())
	_draw()


func _draw() -> void:
	LibBinderyPage.change(_view, about)
	_kind.text = "A bookplate" if bool(about.plate) else "A card"
	_names.text = "%s.   Type: %s." % [LibBinderyJob.data().ornaments[int(about.ornament)].name, LibBinderyJob.data().faces[int(about.face)].name]
