class_name CathedralBibleIndex
extends Control
## Two pages laid over the Bible to find a passage on: the books of both Testaments, then the
## chapters of one. Click them, choose with the arrow keys, or type a reference and press Enter.

const HEAD := 210.0
const FIRST := 290.0
const ROW := 66.0
const OLD_ROWS := 20
const NEW_ROWS := 14
const ACROSS := 10 ## Chapters in a row.
const CELL := 113.0
const TALL := 84.0
const RIBBON_ROW := 72.0
const TYPED := 1800.0 ## The foot of the line where a reference is typed.
const LONGEST := 28
const POINTS := 46

var reader: CathedralBibleReader
## The book whose chapters are shown, or -1 for all the books.
var chosen_book := -1
var typed := ""

var _leaves: Array[LibLeaf] = []
var _ink: Control
var _items: Array[Item] = []
var _at := 0
var _here := -1 # The chapter that lay open.
var _tilted := false


## Something to choose, in the units of its page.
class Item extends RefCounted:
	var kind := &"book" ## Or chapter, ribbon, lay.
	var value := 0
	var right := false
	var area := Rect2()
	var says := ""


func _init(new_reader: CathedralBibleReader) -> void:
	reader = new_reader
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func _ready() -> void:
	for i: int in 2:
		var leaf := LibLeaf.new(reader.book)
		leaf.page = -1
		add_child(leaf)
		_leaves.append(leaf)
	_ink = Control.new()
	_ink.mouse_filter = MOUSE_FILTER_IGNORE
	_ink.set_anchors_preset(PRESET_FULL_RECT)
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	arrange()


func arrange() -> void:
	for i: int in _leaves.size():
		var area := reader.page_area(i == 1)
		_leaves[i].position = area.position
		_leaves[i].size = area.size
	if _ink != null:
		_ink.queue_redraw()


func hints() -> Array[String]:
	var out: Array[String] = ["[Arrows]  Choose", "[Enter]  Go there", "Type a book, chapter and verse"]
	out.append("[Esc]  Back to the books" if chosen_book >= 0 else "[Esc]  Back to your page")
	return out


## Shows all the books, with the one of this chapter lit.
func show_books(chapter: int) -> void:
	_here = chapter
	chosen_book = -1
	typed = ""
	_items.clear()
	_add_books(false)
	_add_books(true)
	for i: int in CathedralBible.RIBBONS.size():
		var id: String = CathedralBible.RIBBONS.keys()[i]
		var y := 1370.0 + RIBBON_ROW * i
		for kind: StringName in [&"ribbon", &"lay"]:
			if kind == &"ribbon" and reader.ribbon_says(id).is_empty() or kind == &"lay" and chapter < 0:
				continue
			var item := Item.new()
			item.kind = kind
			item.value = i
			item.right = true
			item.area = Rect2(_left(true) + (0.0 if kind == &"ribbon" else 760.0), y, 740.0 if kind == &"ribbon" else 370.0, RIBBON_ROW)
			item.says = reader.ribbon_says(id) if kind == &"ribbon" else "Lay it here"
			_items.append(item)
	_at = CathedralBible.book_of(maxi(chapter, 0))
	show()
	_ink.queue_redraw()


## The names of one Testament's books, in two columns on their own page.
func _add_books(new: bool) -> void:
	var rows := NEW_ROWS if new else OLD_ROWS
	var spot := 0
	for i: int in CathedralBible.books().size():
		if bool(CathedralBible.books()[i].new) != new:
			continue
		var item := Item.new()
		item.value = i
		item.says = CathedralBible.books()[i].name
		item.right = new
		item.area = Rect2(_left(new) + 575.0 * (spot / rows), FIRST + ROW * (spot % rows), 545.0, ROW)
		_items.append(item)
		spot += 1


func _show_chapters(book: int) -> void:
	var about: Dictionary = CathedralBible.books()[book]
	if (about.verses as Array).size() == 1:
		_go(int(about.first))
		return
	chosen_book = book
	typed = ""
	_items.clear()
	_at = 0
	for i: int in (about.verses as Array).size():
		var item := Item.new()
		item.kind = &"chapter"
		item.value = int(about.first) + i
		item.says = str(i + 1)
		item.right = not about.new # The page across from its own list.
		item.area = Rect2(_left(item.right) + CELL * (i % ACROSS), FIRST + 30.0 + TALL * (i / ACROSS), CELL, TALL)
		if item.value == _here:
			_at = i
		_items.append(item)
	_add_books(about.new) # Its own list stays in sight.
	reader._tell()
	_ink.queue_redraw()


## Goes back from the chapters to the books, and from there to the page.
func step_back() -> bool:
	if not visible:
		return false
	if not typed.is_empty():
		typed = ""
		_ink.queue_redraw()
	elif chosen_book >= 0:
		show_books(_here)
	else:
		hide()
	reader._tell()
	return true


func _go(chapter: int, verse := 0) -> void:
	hide()
	reader._tell()
	reader.go_to_passage(chapter, verse)


func take(item: Item) -> void:
	match item.kind:
		&"book":
			_show_chapters(item.value)
		&"chapter":
			_go(item.value)
		&"ribbon":
			hide()
			reader._tell()
			reader.use_ribbon(CathedralBible.RIBBONS.keys()[item.value])
		&"lay":
			var id: String = CathedralBible.RIBBONS.keys()[item.value]
			reader.ribbons().erase(id)
			reader.use_ribbon(id, true)
			var at := _at
			show_books(_here)
			_at = mini(at, _items.size() - 1)


func accept() -> void:
	if typed.is_empty():
		if _at < _items.size():
			take(_items[_at])
		return
	var goal := CathedralBible.parse(typed)
	if goal.has("chapter"):
		_go(goal.chapter, goal.verse)


# What the reader does.

func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over := _under((event as InputEventMouseMotion).position)
		if over >= 0 and over != _at:
			_at = over
			_ink.queue_redraw()
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var on := _under(click.position)
			if on >= 0:
				typed = ""
				_at = on
				take(_items[on])
		elif click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			step_back()
	elif event is InputEventKey:
		if event.is_pressed():
			_key(event as InputEventKey)
	elif event is InputEventJoypadMotion:
		var push := event as InputEventJoypadMotion
		if push.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			return
		if absf(push.axis_value) < 0.35:
			_tilted = false
		elif not _tilted and absf(push.axis_value) > 0.6:
			_tilted = true
			_move((Vector2.RIGHT if push.axis == JOY_AXIS_LEFT_X else Vector2.DOWN) * signf(push.axis_value))
	elif event is InputEventJoypadButton and event.is_pressed():
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT:
				_move(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT:
				_move(Vector2.RIGHT)
			JOY_BUTTON_DPAD_UP:
				_move(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN:
				_move(Vector2.DOWN)
			_:
				if event.is_action_pressed(&"fire"):
					accept()
				elif event.is_action_pressed(&"extra"):
					step_back()


func _key(key: InputEventKey) -> void:
	match key.keycode:
		KEY_LEFT:
			_move(Vector2.LEFT)
		KEY_RIGHT:
			_move(Vector2.RIGHT)
		KEY_UP:
			_move(Vector2.UP)
		KEY_DOWN:
			_move(Vector2.DOWN)
		KEY_ENTER, KEY_KP_ENTER:
			if not key.echo:
				accept()
		KEY_BACKSPACE:
			if not typed.is_empty():
				typed = typed.left(-1)
				_ink.queue_redraw()
			elif chosen_book >= 0 and not key.echo:
				step_back()
		_:
			var letter := char(key.unicode) if key.unicode >= 32 and key.unicode < 127 else ""
			if typed.is_empty() and (letter == " " or key.echo): # Such as the Q that opened these pages, still held.
				return
			if chosen_book >= 0 and typed.is_empty() and letter.is_valid_int(): # A chapter of the book that is open.
				typed = CathedralBible.books()[chosen_book].name + " "
			if not letter.is_empty() and typed.length() < LONGEST:
				typed += letter
				_ink.queue_redraw()


func _under(point: Vector2) -> int:
	for i: int in _items.size():
		var page := reader.page_area(_items[i].right)
		if _items[i].area.has_point((point - page.position) / page.size * LibPages.SHEET):
			return i
	return -1


func _spot(item: Item) -> Vector2:
	return item.area.position + Vector2(LibPages.SHEET.x if item.right else 0.0, item.area.size.y / 2.0)


## Goes to the nearest thing in a direction.
func _move(way: Vector2) -> void:
	typed = ""
	var from := _spot(_items[_at])
	var best := INF
	var found := _at
	for i: int in _items.size():
		var step := _spot(_items[i]) - from
		var along := step.dot(way)
		if i == _at or along < 5.0:
			continue
		var cost := along + absf(step.dot(way.orthogonal())) * 4.0
		if cost < best:
			best = cost
			found = i
	_at = found
	_ink.queue_redraw()


# Drawing.

static func _left(right: bool) -> float:
	return LibPages.INNER if right else LibPages.OUTER


func _draw_ink() -> void:
	var books := CathedralBible.books()
	var here_book := CathedralBible.book_of(_here) if _here >= 0 else -1
	for side: int in 2:
		var right := side == 1
		var area := reader.page_area(right)
		_ink.draw_set_transform(area.position, 0.0, area.size / LibPages.SHEET)
		# The pages bend into the spine.
		var spine := 0.0 if right else LibPages.SHEET.x
		var away := 1.0 if right else -1.0
		var dark := Color(0.2, 0.12, 0.05, 0.42)
		var light := Color(0.2, 0.12, 0.05, 0.0)
		_ink.draw_polygon([Vector2(spine, 0), Vector2(spine + away * 240.0, 0), Vector2(spine + away * 240.0, 2000), Vector2(spine, 2000)], [dark, light, light, dark])
		var ink := reader.book.ink
		var shows_chapters := chosen_book >= 0 and right != bool(books[chosen_book].new)
		if shows_chapters:
			_middle(String(books[chosen_book].name).to_upper(), HEAD, 56, right, ink)
		else:
			_middle("THE NEW TESTAMENT" if right else "THE OLD TESTAMENT", HEAD, 50, right, ink)
		if right:
			if chosen_book < 0:
				_words("Ribbons", Vector2(_left(true), 1340.0), "garamond_italic", 42, ink)
				for i: int in CathedralBible.RIBBONS.size():
					var id: String = CathedralBible.RIBBONS.keys()[i]
					_ink.draw_rect(Rect2(_left(true) + 4.0, 1370.0 + RIBBON_ROW * i + 26.0, 74.0, 20.0), CathedralBible.RIBBONS[id])
					if reader.ribbon_says(id).is_empty():
						_words("not in the book", Vector2(_left(true) + 110.0, 1370.0 + RIBBON_ROW * i + 50.0), "garamond_italic", 40, Color(ink, 0.6))
			_reference(ink)
		for i: int in _items.size():
			var item := _items[i]
			if item.right != right:
				continue
			var lit := i == _at and typed.is_empty()
			if lit:
				_ink.draw_rect(item.area.grow_individual(-2, -3, -2, -3), Color(CathedralBible.RIBBONS.cobalt, 0.16))
			var color := LibLeaf.LIT if lit else ink
			var foot := item.area.position.y + item.area.size.y / 2.0 + 15.0
			if item.kind == &"chapter":
				var row := _line(item.says, "garamond", POINTS)
				_put(row, Vector2(item.area.get_center().x - row.get_size().x / 2.0, foot), color)
				if item.value == _here:
					_ink.draw_rect(Rect2(item.area.get_center().x - 24.0, foot + 12.0, 48.0, 4.0), LibLeaf.LIT)
			elif item.kind == &"book":
				_words(item.says, Vector2(item.area.position.x + 30.0, foot), "garamond", POINTS, color if lit or chosen_book < 0 else LibLeaf.LIT if item.value == chosen_book else Color(ink, 0.55))
				if item.value == here_book:
					_ink.draw_circle(Vector2(item.area.position.x + 12.0, foot - 14.0), 6.0, LibLeaf.LIT)
			else:
				_words(item.says, Vector2(item.area.position.x + (110.0 if item.kind == &"ribbon" else 20.0), foot), "garamond" if item.kind == &"ribbon" else "garamond_italic", 42, color)
	_ink.draw_set_transform(Vector2.ZERO)


func _reference(ink: Color) -> void:
	var left := _left(true)
	_ink.draw_line(Vector2(left, TYPED + 20.0), Vector2(left + LibPages.WIDTH, TYPED + 20.0), Color(ink, 0.6), 3.0)
	if typed.is_empty():
		_words("Type a passage, such as John 3:16", Vector2(left, TYPED), "garamond_italic", 46, Color(ink, 0.65))
		return
	var row := _line(typed, "garamond", 56)
	_put(row, Vector2(left, TYPED), ink)
	_ink.draw_rect(Rect2(left + row.get_size().x + 5.0, TYPED - 40.0, 4.0, 52.0), LibLeaf.LIT)
	var goal := CathedralBible.parse(typed)
	var says := "Enter opens %s" % goal.says if goal.has("says") else String(goal.get("wrong", ""))
	var found := _line(says, "garamond_italic", 42)
	_put(found, Vector2(left + LibPages.WIDTH - found.get_size().x, TYPED + 78.0), LibLeaf.LIT if goal.has("says") else ink)


func _line(text: String, face: String, points: int, air := 0.0) -> TextLine:
	var row := TextLine.new()
	row.add_string(text, LibType.spaced(face, air) if air > 0.0 else LibType.font(face), points)
	return row


func _put(row: TextLine, foot: Vector2, color: Color) -> void:
	row.draw(_ink.get_canvas_item(), foot - Vector2(0, row.get_line_ascent()), color, reader.page_area(true).size.y / LibPages.SHEET.y)


func _words(text: String, foot: Vector2, face: String, points: int, color: Color) -> void:
	_put(_line(text, face, points), foot, color)


func _middle(text: String, y: float, points: int, right: bool, color: Color) -> void:
	var row := _line(text, "garamond", points, 6.0)
	_put(row, Vector2(_left(right) + (LibPages.WIDTH - row.get_size().x) / 2.0, y), color)
