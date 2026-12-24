class_name MobyLibraryLeaf
extends Control
## One page of the novel, drawn as large as this control is. It draws only when
## its page or size changes.

signal drawn

const INK := Color("241c14")
const FADED := Color("6d5a42")
const LIT := Color("7c2f22")
const PAPER := "res://art/textures/moby_library/paper.jpg"
const ROW := 48.0 ## Between lines of the contents.

static var _paper: Texture2D

var book: MobyLibraryPages
var page := 0
## The line of the contents to light up, counting chapters, or -1.
var chosen := -1
## Lets words be seen from across the room: a page in the room needs no shadows.
var flat := false


func _init(new_book: MobyLibraryPages) -> void:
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


## The chapter whose line in the contents is at a point of this control, or -1.
func entry_at(point: Vector2) -> int:
	var first := page - MobyLibraryPages.FRONT
	if first < 0 or page >= book.first_page() or not Rect2(Vector2.ZERO, size).has_point(point):
		return -1
	var at := point / size * MobyLibraryPages.SHEET
	var row := floori((at.y - _contents_top()) / ROW)
	var entry := first * MobyLibraryPages.ENTRIES + row
	return entry if row >= 0 and row < MobyLibraryPages.ENTRIES and entry < MobyLibraryPages.chapter_count() else -1


func _contents_top() -> float:
	return 340.0 if page == MobyLibraryPages.FRONT else MobyLibraryPages.TOP + 20.0


func _left_margin() -> float:
	return MobyLibraryPages.OUTER if page % 2 == 0 else MobyLibraryPages.INNER


func _draw() -> void:
	var sheet := MobyLibraryPages.SHEET
	var grow := size.y / sheet.y
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / sheet.x, grow))
	if _paper == null: # Kept, or it is gone before the page is drawn.
		_paper = load(PAPER) as Texture2D
	# The same picture turned about, so that facing pages don't match.
	var part := Rect2(Vector2(page * 137 % 300, page * 71 % 200), Vector2(700, 1000))
	draw_texture_rect_region(_paper, Rect2(Vector2.ZERO, sheet), part)
	_shade()
	var origin := Vector2(_left_margin(), 0)
	var chapter := book.chapter_at(page)
	if chapter >= 0:
		for run: MobyLibraryPages.Run in book.pages(chapter)[page - book.start(chapter)]:
			MobyLibraryPages.draw_run(get_canvas_item(), run, origin, INK, grow)
		if page > book.start(chapter):
			var head := MobyLibraryPages.title(chapter).to_upper()
			_middle(head if head.length() < 44 else head.left(42).strip_edges() + "…", 150.0, "serif", 30, INK, 3.0)
			_beside(str(book.number(page)), 150.0, 34, INK)
		else:
			_middle(str(book.number(page)), 1890.0, "serif", 32, INK)
	elif page >= MobyLibraryPages.FRONT and page < book.first_page():
		_contents()
	else:
		_front()
	draw_set_transform(Vector2.ZERO)
	drawn.emit()


## The page bends into the spine.
func _shade() -> void:
	if flat:
		return
	var sheet := MobyLibraryPages.SHEET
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


func _middle(text: String, y: float, face: String, points: int, ink: Color, air := 0.0) -> void:
	var line := _line(text, face, points, air)
	line.draw(get_canvas_item(), Vector2(_left_margin() + (MobyLibraryPages.WIDTH - line.get_size().x) / 2.0, y - line.get_line_ascent()), ink, size.y / MobyLibraryPages.SHEET.y)


func _beside(text: String, y: float, points: int, ink: Color) -> void:
	var line := _line(text, "serif", points, 0.0)
	var x := _left_margin() + (0.0 if page % 2 == 0 else MobyLibraryPages.WIDTH - line.get_size().x)
	line.draw(get_canvas_item(), Vector2(x, y - line.get_line_ascent()), ink, size.y / MobyLibraryPages.SHEET.y)


func _line(text: String, face: String, points: int, air := 0.0) -> TextLine:
	var letters := MobyLibraryPages.font(face)
	if air > 0.0:
		var spaced := FontVariation.new()
		spaced.base_font = letters
		spaced.spacing_glyph = roundi(air)
		letters = spaced
	var line := TextLine.new()
	line.add_string(text, letters, points)
	return line


func _rule(y: float, wide: float) -> void:
	var middle := _left_margin() + MobyLibraryPages.WIDTH / 2.0
	draw_line(Vector2(middle - wide / 2.0, y), Vector2(middle + wide / 2.0, y), INK, 3.0)


func _front() -> void:
	match page:
		0:
			var plate := Rect2(_left_margin() + 285.0, 640.0, 560.0, 640.0)
			draw_rect(plate, Color("e9dfc4"))
			draw_rect(plate, FADED, false, 4.0)
			draw_rect(plate.grow(-16.0), FADED, false, 2.0)
			_middle("EX LIBRIS", 760.0, "serif", 44, INK, 8.0)
			_middle("a Sub-Sub-Librarian", 850.0, "serif_italic", 46, INK)
			_rule(905.0, 160.0)
			for i: int in 4:
				_middle(["Read it in any order.", "Read it in any weather.", "The ribbon will keep your place.", "Wash your hands of oil first."][i],
						990.0 + i * 62.0, "serif", 36, INK)
		1:
			_middle("MOBY-DICK;", 470.0, "serif_bold", 128, INK, 6.0)
			_middle("OR,", 590.0, "serif", 44, INK, 5.0)
			_middle("THE WHALE.", 740.0, "serif", 104, INK, 10.0)
			_middle("BY", 920.0, "serif", 32, INK, 4.0)
			_middle("HERMAN MELVILLE,", 1000.0, "serif", 60, INK, 5.0)
			_middle("AUTHOR OF", 1090.0, "serif", 26, INK, 3.0)
			_middle("“TYPEE,” “OMOO,” “REDBURN,” “MARDI,” “WHITE-JACKET.”", 1142.0, "serif", 32, INK)
			_rule(1300.0, 220.0)
			_middle("NEW YORK:", 1500.0, "serif", 40, INK, 5.0)
			_middle("HARPER & BROTHERS, PUBLISHERS.", 1566.0, "serif", 42, INK, 3.0)
			_middle("LONDON: RICHARD BENTLEY.", 1626.0, "serif", 32, INK, 2.0)
			_middle("1851.", 1700.0, "serif", 44, INK, 3.0)
		2:
			for i: int in 5:
				_middle(["The words of this copy are those of Project", "Gutenberg’s edition, and belong to everybody.", "", "Set aboard, by hand, in calm weather,", "for a reader with some time."][i],
						900.0 + i * 58.0, "serif", 36, INK)
		3:
			_middle("IN TOKEN", 720.0, "serif", 46, INK, 5.0)
			_middle("OF MY ADMIRATION FOR HIS GENIUS,", 790.0, "serif", 36, INK, 3.0)
			_middle("This Book is Inscribed", 890.0, "serif_italic", 54, INK)
			_middle("TO", 990.0, "serif", 34, INK, 4.0)
			_middle("NATHANIEL HAWTHORNE.", 1080.0, "serif", 56, INK, 5.0)


func _contents() -> void:
	var first := page - MobyLibraryPages.FRONT
	if first == 0:
		_middle("CONTENTS.", 262.0, "serif", 56, INK, 8.0)
	else:
		_middle("CONTENTS", 150.0, "serif", 30, INK, 4.0)
	var top := _contents_top()
	var left := _left_margin()
	var right := left + MobyLibraryPages.WIDTH
	var sharp := size.y / MobyLibraryPages.SHEET.y
	for row: int in MobyLibraryPages.ENTRIES:
		var chapter := first * MobyLibraryPages.ENTRIES + row
		if chapter >= MobyLibraryPages.chapter_count():
			break
		var ink := LIT if chapter == chosen else INK
		var y := top + row * ROW
		var face := "serif_italic" if chapter == chosen else "serif"
		var mark := MobyLibraryPages.numeral(chapter).trim_prefix("CHAPTER ")
		var line := _line(mark, "serif", 28)
		line.draw(get_canvas_item(), Vector2(left + 150.0 - line.get_size().x, y + 4.0), ink, sharp)
		var leaf := _line(str(book.number(book.start(chapter))), "serif", 32)
		leaf.draw(get_canvas_item(), Vector2(right - leaf.get_size().x, y), ink, sharp)
		var name_line := _line(MobyLibraryPages.title(chapter), face, 34)
		name_line.width = WIDTH_OF_NAME
		name_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_line.draw(get_canvas_item(), Vector2(left + 178.0, y), ink, sharp)
		var x := left + 178.0 + minf(name_line.get_line_width(), WIDTH_OF_NAME) + 20.0
		x = ceilf(x / 26.0) * 26.0
		while x < right - 90.0:
			draw_circle(Vector2(x, y + 28.0), 2.2, Color(ink, 0.6))
			x += 26.0


const WIDTH_OF_NAME := 830.0
