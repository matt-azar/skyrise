class_name LibLeaf
extends Control
## One page of a book, drawn as large as this control is. It draws only when its page
## or size changes. LibFront draws the pages that aren't the book's own words.

signal drawn

const FADED := Color("6d5a42")
const LIT := Color("22355c")
const PAPER := "res://art/textures/moby_library/paper.jpg"
const ROW := 48.0 ## Between lines of the contents.

static var _paper: Texture2D

var book: LibPages
var page := 0
## The line of the contents to light up, or -1.
var chosen := -1
## A page in the room, seen from a step away, needs no shadows.
var flat := false
## The day the player must bring this copy back, for the date slip, or nothing.
var due := ""


func _init(new_book: LibPages) -> void:
	book = new_book
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)


func show_page(number: int, new_chosen := -1) -> void:
	if page == number and chosen == new_chosen:
		return
	page = number
	chosen = new_chosen
	queue_redraw()


## A point of this control in the units of the sheet.
func on_sheet(point: Vector2) -> Vector2:
	return point / size * LibPages.SHEET


## The line of the contents at a point of this control, or -1.
func entry_at(point: Vector2) -> int:
	var first := page - LibPages.FRONT
	if first < 0 or page >= book.first_page() or not Rect2(Vector2.ZERO, size).has_point(point):
		return -1
	var row := floori((on_sheet(point).y - _contents_top()) / ROW)
	var entry := first * LibPages.ENTRIES + row
	return entry if row >= 0 and row < LibPages.ENTRIES and entry < book.entries.size() else -1


## The picture at a point of this control, or null.
func picture_at(point: Vector2) -> LibPages.Run:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return null
	var at := on_sheet(point) - Vector2(left_margin(), 0)
	for run: LibPages.Run in book.runs(page):
		if not run.picture.is_empty() and run.area.has_point(at):
			return run
	return null


## The first picture on this page, or null.
func any_picture() -> LibPages.Run:
	for run: LibPages.Run in book.runs(page):
		if not run.picture.is_empty():
			return run
	return null


func left_margin() -> float:
	return LibPages.OUTER if page % 2 == 0 else LibPages.INNER


func _contents_top() -> float:
	return 340.0 if page == LibPages.FRONT else LibPages.TOP + 20.0


func _draw() -> void:
	var sheet := LibPages.SHEET
	var grow := size.y / sheet.y
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / sheet.x, grow))
	if _paper == null: # Kept, or it is gone before the page is drawn.
		_paper = load(PAPER) as Texture2D
	# The same picture turned about, so that facing pages don't match.
	var part := Rect2(Vector2(posmod(page * 137, 300), posmod(page * 71, 200)) / Vector2(1000, 1200) * _paper.get_size(), Vector2(0.7, 1000.0 / 1200.0) * _paper.get_size())
	draw_texture_rect_region(_paper, Rect2(Vector2.ZERO, sheet), part, book.paper)
	if page < 0 or page >= book.page_count():
		drawn.emit()
		return
	var chapter := book.chapter_at(page)
	if chapter >= 0:
		_words(chapter, grow)
	elif page >= LibPages.FRONT and page < book.first_page():
		_contents()
	else:
		LibFront.draw(self)
	_shade()
	draw_set_transform(Vector2.ZERO)
	drawn.emit()


func _words(chapter: int, grow: float) -> void:
	var origin := Vector2(left_margin(), 0)
	for run: LibPages.Run in book.runs(page):
		if run.picture.is_empty():
			LibPages.draw_run(get_canvas_item(), run, origin, book.ink, grow)
			continue
		var picture := LibPictures.now(run.picture)
		var area := Rect2(run.area.position + origin, run.area.size)
		if picture == null:
			draw_rect(area, Color(book.ink, 0.25), false, 3.0)
		else:
			# White paper in a drawing takes the color of the page around it.
			draw_texture_rect(picture, area, false, Color.WHITE if book.is_plates else Color("e8ddbf") * book.paper)
	if book.is_plates:
		middle(str(book.number(page)), 1918.0, "serif", 28, book.ink)
	elif page > book.start(chapter):
		var head := (book.book_title() if page % 2 == 0 else book.title(chapter)).to_upper()
		if head.length() > 43:
			head = head.get_slice(":", 0).get_slice(";", 0)
		middle(head if head.length() < 44 else head.left(42).strip_edges() + "…", 150.0, book.face, 28, book.ink, 3.0)
		_beside(str(book.number(page)), 150.0, 34)
	else:
		middle(str(book.number(page)), 1890.0, book.face, 32, book.ink)


## The page bends into the spine.
func _shade() -> void:
	if flat:
		return
	var sheet := LibPages.SHEET
	var spine := sheet.x if page % 2 == 0 else 0.0
	var away := -1.0 if page % 2 == 0 else 1.0
	for band: Array in [[0.0, 70.0, 0.5, 0.2], [70.0, 330.0, 0.2, 0.0]]:
		var a := spine + away * float(band[0])
		var b := spine + away * float(band[1])
		var dark := Color(0.2, 0.12, 0.05, band[2])
		var light := Color(0.2, 0.12, 0.05, band[3])
		draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, sheet.y), Vector2(a, sheet.y)], [dark, light, light, dark])
	var edge := sheet.x - spine
	draw_polygon([Vector2(edge, 0), Vector2(edge - away * 60.0, 0), Vector2(edge - away * 60.0, sheet.y), Vector2(edge, sheet.y)],
			[Color(0.3, 0.2, 0.1, 0.16), Color(0.3, 0.2, 0.1, 0.0), Color(0.3, 0.2, 0.1, 0.0), Color(0.3, 0.2, 0.1, 0.16)])


## A line in the middle of the measure, its foot at `y`.
func middle(text: String, y: float, face: String, points: int, color: Color, air := 0.0) -> void:
	var row := line(text, face, points, air)
	put(row, Vector2(left_margin() + (LibPages.WIDTH - row.get_size().x) / 2.0, y), color)


func _beside(text: String, y: float, points: int) -> void:
	var row := line(text, book.face, points)
	put(row, Vector2(left_margin() + (0.0 if page % 2 == 0 else LibPages.WIDTH - row.get_size().x), y), book.ink)


func line(text: String, face: String, points: int, air := 0.0) -> TextLine:
	var row := TextLine.new()
	row.add_string(text, LibType.spaced(face, air) if air > 0.0 else LibType.font(face), points)
	return row


## Draws a line with its foot at a point.
func put(row: TextLine, at: Vector2, color: Color) -> void:
	row.draw(get_canvas_item(), at - Vector2(0, row.get_line_ascent()), color, size.y / LibPages.SHEET.y)


func rule(y: float, wide: float, color: Color) -> void:
	var center := left_margin() + LibPages.WIDTH / 2.0
	draw_line(Vector2(center - wide / 2.0, y), Vector2(center + wide / 2.0, y), color, 3.0)


func _contents() -> void:
	var first := page - LibPages.FRONT
	var begin := first * LibPages.ENTRIES
	if begin >= book.entries.size():
		return
	if first == 0:
		middle("PLATES" if book.is_plates and book.chapters.size() == 1 else "CONTENTS", 262.0, book.face, 54, book.ink, 8.0)
	else:
		middle("CONTENTS", 150.0, book.face, 30, book.ink, 4.0)
	var top := _contents_top()
	var left := left_margin()
	var right := left + LibPages.WIDTH
	# Numbers stand in a column as wide as the widest on this page.
	var column := 0.0
	var marks: Array[TextLine] = []
	for i: int in range(begin, mini(begin + LibPages.ENTRIES, book.entries.size())):
		var mark: String = book.entries[i].numeral
		for word: String in ["CHAPTER ", "LETTER ", "CANTO "]:
			if mark.count(" ") == 1:
				mark = mark.trim_prefix(word)
		marks.append(line(mark, book.face, 28))
		column = maxf(column, marks[-1].get_size().x)
	column = minf(column, 420.0)
	for row: int in marks.size():
		var entry := book.entries[begin + row]
		var is_lit := begin + row == chosen
		var color := LIT if is_lit else book.ink
		var foot := top + row * ROW + 36.0
		var from := left + (column + 28.0 if column > 0.0 else 0.0)
		put(marks[row], Vector2(left + column - marks[row].get_size().x, foot), color)
		var leaf := line(str(book.number(book.start(entry.chapter) + (int(entry.block) if book.chapters[entry.chapter].get("plates", false) else 0))), book.face, 32)
		put(leaf, Vector2(right - leaf.get_size().x, foot), color)
		var words := line(entry.title, book.face + "_italic" if is_lit else book.face, 34)
		var room := right - from - 130.0
		words.width = room
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		put(words, Vector2(from, foot), color)
		var x := ceilf((from + minf(words.get_line_width(), room) + 20.0) / 26.0) * 26.0
		while x < right - 90.0:
			draw_circle(Vector2(x, foot - 8.0), 2.2, Color(color, 0.6))
			x += 26.0
