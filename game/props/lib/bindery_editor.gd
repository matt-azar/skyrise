class_name LibBinderyEditor
extends CanvasLayer
## A sheet of paper to write a book on: a title, a name and as many pages as the player
## likes. On the left are ways to start, drafts put aside and the books already bound.
## Every change goes straight into the draft in Lanthorn.memory.

signal typed
signal closed

const INK := Color("2a2620")
const FAINT := Color("8a7d64")
const LAPIS := Color("22355c")
const PAPER := Color("e8dfc8")
const WIDE := 860.0
const PAGE := 1500.0 ## Letters to a printed page, roughly.

var title := LineEdit.new()
var author := LineEdit.new()
var text := TextEdit.new()

var _desk: Node
var _count := Label.new()
var _side := VBoxContainer.new()
var _asked := "" # The book the player was asked about taking apart.
var _filling := false


func _init(desk: Node) -> void:
	_desk = desk
	layer = 3


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.03, 0.03, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 36)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 400
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	scroll.add_child(_side)
	row.add_child(_sheet())
	_fill()
	text.grab_focus()
	if not title.text.is_empty() or not text.text.is_empty():
		text.set_caret_line(text.get_line_count() - 1)
		text.set_caret_column(text.get_line(text.get_line_count() - 1).length())
	else:
		title.grab_focus()


func _sheet() -> Control:
	var paper := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = PAPER
	look.set_content_margin_all(44)
	look.shadow_color = Color(0, 0, 0, 0.5)
	look.shadow_size = 14
	paper.add_theme_stylebox_override("panel", look)
	paper.custom_minimum_size.x = WIDE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	paper.add_child(column)
	_field(title, "Title", "serif_bold", 46)
	title.max_length = 80
	_field(author, "Your name", "serif_italic", 28)
	author.max_length = 60
	column.add_child(title)
	column.add_child(author)
	var rule := ColorRect.new()
	rule.color = Color(FAINT, 0.6)
	rule.custom_minimum_size.y = 2
	column.add_child(rule)
	text.placeholder_text = "Type or paste your text here."
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.scroll_smooth = true
	text.caret_blink = true
	text.context_menu_enabled = false
	for style: String in ["normal", "focus", "read_only"]:
		text.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	text.add_theme_font_override("font", Lettering.font("typed"))
	text.add_theme_font_size_override("font_size", 25)
	text.add_theme_constant_override("line_spacing", 9)
	_ink(text)
	text.text_changed.connect(_on_text)
	column.add_child(text)
	var feet := HBoxContainer.new()
	feet.add_theme_constant_override("separation", 14)
	column.add_child(feet)
	Lettering.apply(_count, "serif", 20, FAINT)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feet.add_child(_count)
	feet.add_child(_button("New chapter", _new_chapter, true))
	feet.add_child(_button("Save and close", func() -> void: closed.emit(), true))
	feet.add_child(_button("Finish writing", _send, true))
	title.text_submitted.connect(func(_words: String) -> void: author.grab_focus())
	author.text_submitted.connect(func(_words: String) -> void: text.grab_focus())
	title.text_changed.connect(func(_words: String) -> void: _keep())
	author.text_changed.connect(func(_words: String) -> void: _keep())
	return paper


func _field(line: LineEdit, hint: String, font: String, points: int) -> void:
	line.placeholder_text = hint
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.context_menu_enabled = false
	for style: String in ["normal", "focus", "read_only"]:
		line.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	line.add_theme_font_override("font", Lettering.font(font))
	line.add_theme_font_size_override("font_size", points)
	_ink(line)


func _ink(control: Control) -> void:
	control.add_theme_color_override("font_color", INK)
	control.add_theme_color_override("font_placeholder_color", Color(FAINT, 0.7))
	control.add_theme_color_override("caret_color", LAPIS)
	control.add_theme_color_override("selection_color", Color(LAPIS, 0.25))
	control.add_theme_color_override("font_selected_color", INK)


func _button(words: String, action: Callable, dark := false) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER if dark else HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if not dark else TextServer.OVERRUN_NO_TRIMMING
	for style: Array in [["normal", 0.0], ["hover", 0.12], ["pressed", 0.2]]:
		var look := StyleBoxFlat.new()
		look.bg_color = (LAPIS if dark else Color("d9c9a0")).lightened(style[1])
		look.set_corner_radius_all(3)
		look.content_margin_left = 14
		look.content_margin_right = 14
		look.content_margin_top = 6
		look.content_margin_bottom = 6
		button.add_theme_stylebox_override(style[0], look)
	button.add_theme_font_override("font", Lettering.font("serif_bold" if dark else "serif"))
	button.add_theme_font_size_override("font_size", 21)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(color, PAPER if dark else INK)
	button.pressed.connect(action)
	return button


## Shows the book in hand.
func _fill() -> void:
	_filling = true
	var job := LibBinderyJob.book(_desk)
	title.text = job.title
	author.text = job.author if not String(job.author).is_empty() else LibBinderyJob.reader_name(_desk)
	text.text = job.text
	text.clear_undo_history()
	_filling = false
	_tally()
	_list()


func _heading(words: String) -> void:
	var label := Label.new()
	label.text = words
	Lettering.apply(label, "serif_italic", 24, Color("c9b892"))
	_side.add_child(label)


func _list() -> void:
	for child: Node in _side.get_children():
		child.queue_free()
	_heading("Start with")
	for start: Dictionary in LibBinderyJob.data().starts:
		_side.add_child(_button(start.name, _begin.bind(String(start.title), String(start.text))))
	_side.add_child(_button("A book of quotations", _commonplace))
	_side.add_child(_button("A blank book", _begin.bind("A Blank Book", "")))
	var drawer: Array = LibBinderyJob.shop(_desk).get("drawer", [])
	if not drawer.is_empty():
		_heading("Other drafts")
	for i: int in drawer.size():
		_side.add_child(_button(LibBinderyJob.title_of(drawer[i]), _swap.bind(i)))
	var mine := LibBooks.own(_desk)
	if not mine.is_empty():
		_heading("Your bound books")
	for id: String in mine:
		var asked := id == _asked
		_side.add_child(_button(("Click again to unbind “%s”?" if asked else "Unbind “%s”") % mine[id].title, _unbind.bind(id)))


## Puts the words on the sheet. What was there goes in the drawer.
func _begin(new_title: String, words: String) -> void:
	if not LibBinderyJob.set_aside(_desk):
		_say("There is no room for another draft. Finish one first.")
		return
	var job := LibBinderyJob.book(_desk)
	job.title = new_title
	job.text = words
	_fill()
	_keep()
	text.grab_focus()
	text.set_caret_line(text.get_line_count() - 1)
	text.set_caret_column(text.get_line(text.get_line_count() - 1).length())


## Twelve passages from the library's own books, each with its book's name.
func _commonplace() -> void:
	var quotes: Array = (LibBinderyJob.data().quotes as Array).filter(func(quote: Dictionary) -> bool: return LibBooks.all().has(String(quote.book)))
	quotes.shuffle()
	var pages: PackedStringArray = []
	for quote: Dictionary in quotes.slice(0, 12):
		var book := LibBooks.entry(String(quote.book))
		pages.append("%s\n\n— %s, _%s_" % [quote.words, LibBooks.author(book), book.title])
	_begin("A Book of Quotations", "\n\n".join(pages) if not pages.is_empty() else "No quotations yet.")


func _swap(i: int) -> void:
	LibBinderyJob.take_out(_desk, i)
	_fill()


func _unbind(id: String) -> void:
	if _asked != id:
		_asked = id
		_list()
		return
	_asked = ""
	if LibBinderyJob.unbind(_desk, id):
		Sounds.play(_desk as Node3D, "lib_bindery_sheet", Vector3(0, 1, 0), -6.0)
		_fill()
	else:
		_say("This book is not on its shelf. Put it back first." if LibVolume.is_out(id, _desk) else "There is no room for another draft. Finish one first.")
		_list()


func _new_chapter() -> void:
	var many := text.text.count("\n#") + (1 if text.text.begins_with("#") else 0)
	text.text = text.text.strip_edges(false, true) + ("\n\n" if not text.text.strip_edges().is_empty() else "") + "# Chapter %d\n\n" % (many + 1)
	_on_text()
	text.set_caret_line(text.get_line_count() - 1)
	text.grab_focus()


func _on_text() -> void:
	if text.text.length() > LibBinderyJob.LONGEST:
		text.text = text.text.left(LibBinderyJob.LONGEST)
		text.set_caret_line(text.get_line_count() - 1)
		text.set_caret_column(text.get_line(text.get_line_count() - 1).length())
	_keep()


## Changed words make it a draft again, whatever bench it had reached.
func _keep() -> void:
	if _filling:
		return
	var job := LibBinderyJob.book(_desk)
	job.title = title.text
	job.author = author.text
	job.text = text.text
	job.stage = "write"
	job.phase = 0
	job.along = 0.0
	_tally()
	typed.emit()


func _tally() -> void:
	var many := text.text.length()
	var full := many >= LibBinderyJob.LONGEST
	_count.text = "This is the longest a book can be." if full else "About %d pages. A line that starts with # begins a chapter, and _underscores_ make italics." % maxi(ceili(many / PAGE), 1)


func _say(words: String) -> void:
	_count.text = words


## Off to be set in type.
func _send() -> void:
	var job := LibBinderyJob.book(_desk)
	job.title = title.text
	job.author = author.text
	job.text = text.text
	if String(job.title).strip_edges().is_empty():
		_say("The book needs a title.")
		title.grab_focus()
		return
	if job.stage == "write":
		job.stage = "set"
	var from := _desk
	closed.emit()
	LibBinderyJob.tell(from)
	Captions.say(from, LibBinderyJob.NEXT[String(LibBinderyJob.book(from).stage)], 5.0)


## The player left. The draft is safe already.
func put_away() -> void:
	var job := LibBinderyJob.book(_desk)
	if String(job.author).is_empty() and LibBinderyJob.has_words(job):
		job.author = author.text
	LibBinderyJob.tell(_desk)
	hide()
	queue_free()
