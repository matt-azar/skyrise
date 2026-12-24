class_name MobyLibraryPages
extends RefCounted
## Sets the whole novel in pages, one chapter at a time, when it is asked for.
##
## Everything is laid out on a page of SHEET units, whatever the window's size, so
## a page always holds the same words. data/moby_dick/pages.json says how many pages
## each chapter takes in each size of type. tools/moby/pages.gd counts them again
## after a change to the words, the type or the rules here.
##
## Pages are numbered from 0. Even ones are on the left. After the title and the
## contents, the novel begins on a right-hand page.

const BOOK := "res://data/moby_dick/book.json"
const HYPHENS := "res://data/moby_dick/hyphens.json"
const COUNTS := "res://data/moby_dick/pages.json"
const SHEET := Vector2(1400, 2000)
const TOP := 214.0
const BOTTOM := 1812.0
const INNER := 142.0 ## The margin beside the spine.
const OUTER := 128.0
const WIDTH := 1130.0
const SIZES: Array[int] = [38, 44, 54]
const LEADING := 1.3
const NOTE := 0.82 ## Footnotes, next to the size of the words.
const FRONT := 4 ## Bookplate, title, imprint and dedication.
const ENTRIES := 32 ## Lines of the contents on a page.
const KEPT := 5 ## Chapters held at once.
const SOFT_HYPHEN := "\u00ad"
const JOINER := "\u2060" ## Keeps a dash with the word before it.
const FILL := TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_TRIM_EDGE_SPACES | TextServer.JUSTIFICATION_SKIP_LAST_LINE
const BREAK := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_EDGE_SPACES

static var _chapters: Array = []
static var _parted: Dictionary[String, String] = {}
static var _fonts: Dictionary[String, Font] = {}
static var _long: RegEx
static var _counts: Dictionary = {}

## Which of SIZES the words are in.
var size := 1

var _laid: Dictionary[int, Array] = {} # Chapter: its pages, each a list of Runs.
var _order: Array[int] = []
var _starts: PackedInt32Array = []


## Some lines of one paragraph on a page.
class Run extends RefCounted:
	var words: TextParagraph
	var from := 0
	var to := 0 ## Not included.
	var at := Vector2.ZERO ## The top left of the first line.
	var step := 0.0 ## From one line to the next.
	var block := 0 ## Which paragraph of the chapter it is. -1 for headings.
	var faint := false
	var initial := "" ## The tall capital, which isn't among the words.


func _init(new_size := 1) -> void:
	size = new_size
	open()


## Reads the book, once.
static func open() -> void:
	if not _chapters.is_empty():
		return
	_chapters = (JSON.parse_string(FileAccess.get_file_as_string(BOOK)) as Dictionary).chapters
	for word: String in String(JSON.parse_string(FileAccess.get_file_as_string(HYPHENS))).split(" "):
		_parted[word.replace("-", "")] = word
	_long = RegEx.create_from_string("[A-Za-z]{6,}")
	if FileAccess.file_exists(COUNTS):
		_counts = JSON.parse_string(FileAccess.get_file_as_string(COUNTS))


static func chapter_count() -> int:
	open()
	return _chapters.size()


static func paragraphs(chapter: int) -> Array:
	open()
	return _chapters[chapter].paragraphs


## "Loomings", "Etymology" or "Epilogue".
static func title(chapter: int) -> String:
	open()
	var whole: String = _chapters[chapter].title
	if whole.begins_with("CHAPTER"):
		return whole.substr(whole.find(". ") + 2).trim_suffix(".")
	return whole.get_slice(".", 0).capitalize()


## "CHAPTER XXXII.", or nothing for the parts that have no number.
static func numeral(chapter: int) -> String:
	open()
	var whole: String = _chapters[chapter].title
	return "CHAPTER %s." % roman(whole.get_slice(" ", 1).to_int()) if whole.begins_with("CHAPTER") else ""


static func roman(number: int) -> String:
	var out := ""
	for step: Array in [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while number >= int(step[0]):
			out += String(step[1])
			number -= int(step[0])
	return out


## The book's own copies of the typefaces, which may stand between two dots of the
## screen, so that the spaces between letters are even at every size.
static func font(id: String) -> Font:
	if not _fonts.has(id):
		var face := (load("res://art/fonts/%s.ttf" % id) as FontFile).duplicate() as FontFile
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		face.hinting = TextServer.HINTING_NONE
		face.allow_system_fallback = false
		if id in ["serif", "serif_italic"]:
			face.fallbacks = [load("res://art/fonts/serif_greek.ttf") as Font, load("res://art/fonts/serif_hebrew.ttf") as Font]
			var inked := FontVariation.new() # Old presses pressed harder than screens do.
			inked.base_font = face
			inked.variation_embolden = 0.12
			_fonts[id] = inked
		else:
			_fonts[id] = face
	return _fonts[id]


# Where things are.

func contents_pages() -> int:
	var many := ceili(float(chapter_count()) / ENTRIES)
	return many + 1 - many % 2 # So that the novel begins on the right.


func first_page() -> int:
	return FRONT + contents_pages()


## How many pages a chapter takes.
func length(chapter: int) -> int:
	var known: Array = _counts.get(str(SIZES[size]), [])
	return int(known[chapter]) if known.size() == chapter_count() else pages(chapter).size()


func start(chapter: int) -> int:
	if _starts.is_empty():
		var at := first_page()
		for i: int in chapter_count():
			_starts.append(at)
			at += length(i)
		_starts.append(at)
	return _starts[chapter]


## All of them, to the end of the last pair.
func page_count() -> int:
	return start(chapter_count()) + start(chapter_count()) % 2


## The chapter a page belongs to, or -1 for the front of the book and past the end.
func chapter_at(page: int) -> int:
	if page < first_page() or page >= start(chapter_count()):
		return -1
	return _starts.bsearch(page, false) - 1


## The number printed on a page. The novel starts at 1.
func number(page: int) -> int:
	return page - first_page() + 1


## A place in the book that doesn't depend on the size of the type.
func place_of(page: int) -> Dictionary:
	var chapter := chapter_at(page)
	if chapter < 0:
		return {"chapter": -1, "block": page if page < first_page() else -1, "at": 0}
	for run: Run in pages(chapter)[page - start(chapter)]:
		if run.block >= 0:
			return {"chapter": chapter, "block": run.block, "at": run.words.get_line_range(run.from).x}
	return {"chapter": chapter, "block": 0, "at": 0}


func page_of(place: Dictionary) -> int:
	var chapter := int(place.get("chapter", -1))
	var block := int(place.get("block", 0))
	if chapter < 0:
		return clampi(block, 0, first_page() - 1) if block >= 0 else page_count() - 1
	chapter = mini(chapter, chapter_count() - 1)
	var found := start(chapter)
	var set_pages := pages(chapter)
	for i: int in set_pages.size():
		for run: Run in set_pages[i]:
			if run.block > block or run.block == block and run.words.get_line_range(run.from).x > int(place.get("at", 0)):
				return found
			if run.block >= 0:
				found = start(chapter) + i
	return found


# Setting the type.

## The pages of a chapter, each a list of Runs.
func pages(chapter: int) -> Array:
	if not _laid.has(chapter):
		_laid[chapter] = _lay_out(chapter)
	_order.erase(chapter)
	_order.append(chapter)
	while _order.size() > KEPT:
		_laid.erase(_order.pop_front())
	return _laid[chapter]


func _lay_out(chapter: int) -> Array:
	var body := SIZES[size]
	var out: Array = []
	var here: Array[Run] = []
	var y := TOP
	var front := numeral(chapter).is_empty()
	# The heading.
	y += 96.0
	if not front:
		y = _heading(here, numeral(chapter), "serif", 52, 6.0, y) + 26.0
	y = _heading(here, title(chapter).to_upper() + ".", "serif" if not front else "serif_bold", 40 if not front else 60, 3.0, y) + 58.0
	var words: Array = paragraphs(chapter)
	var opening := true
	for i: int in words.size():
		var text: String = words[i]
		var note := text.begins_with("*") and not text.begins_with("* *")
		var points := roundi(body * NOTE) if note else body
		var step := roundf(points * LEADING)
		var rows: Array[Run] = []
		var gap := 0.0
		if "\t" in text:
			rows = _table(text, body, step)
			gap = step * 0.6
		elif "\n" in text:
			rows = _verse(text, body, step)
			gap = step * 0.6
		elif _is_centered(chapter, i, text):
			rows = [_paragraph(text, roundi(points * 0.88), step, 0.0, HORIZONTAL_ALIGNMENT_CENTER)]
			gap = step * 0.5
		elif chapter < 2: # Quotations, each by itself.
			rows = [_paragraph(text, points, step, 0.0, HORIZONTAL_ALIGNMENT_FILL)]
			gap = step * 0.5
		else:
			var letter := text.left(1)
			var capital := opening and letter >= "A" and letter <= "Z" and not text.get_slice(" ", 0) in ["AHAB", "STARBUCK."]
			rows = [_paragraph(text, points, step, 0.0 if note else body * 1.25, HORIZONTAL_ALIGNMENT_FILL)]
			if capital:
				rows = [_opening(text, points, step)]
			opening = false
			if note:
				gap = step * 0.35
		y += gap
		for row: Run in rows:
			row.block = i
			row.faint = note
			var all := row.words.get_line_count() if row.words != null else 0
			var from := 0
			if row.to > 0: # Beside the one before it, as in a table.
				y -= row.step
			while from < all:
				var fits := floori((BOTTOM - y + 1.0) / step)
				var left := all - from
				var take := mini(left, fits)
				if take < left:
					if left - take == 1 and take > 2: # No last line alone on a new page.
						take -= 1
					if from == 0 and take < mini(2, all) or from == 0 and not row.initial.is_empty() and take < 2:
						take = 0
				if take <= 0:
					if here.is_empty():
						take = 1
					else:
						out.append(here)
						here = []
						y = TOP
						continue
				var run := Run.new()
				run.words = row.words
				run.from = from
				run.to = from + take
				run.at = Vector2(row.at.x, y)
				run.step = step
				run.block = i
				run.faint = note
				run.initial = row.initial
				here.append(run)
				from += take
				y += take * step
		y += gap
	if chapter == chapter_count() - 1:
		_heading(here, "FINIS.", "serif", 44, 8.0, y + 90.0)
	out.append(here)
	return out


func _is_centered(chapter: int, i: int, text: String) -> bool:
	return text.begins_with("* *") or text.begins_with("—_J. Ross") or chapter == 0 and i == 0 or text == "EXTRACTS." \
			or chapter == chapter_count() - 1 and i == 0


## A line or two in capitals in the middle of the page. Returns where it ends.
func _heading(onto: Array[Run], text: String, face: String, points: int, air: float, y: float) -> float:
	var spaced := FontVariation.new()
	spaced.base_font = font(face)
	spaced.spacing_glyph = roundi(air)
	var run := Run.new()
	run.words = _plain(WIDTH - 60.0, HORIZONTAL_ALIGNMENT_CENTER)
	run.words.add_string(text, spaced, points)
	run.to = run.words.get_line_count()
	run.at = Vector2(30.0, y)
	run.step = roundf(points * 1.35)
	run.block = -1
	onto.append(run)
	return y + run.step * run.to


func _plain(width: float, alignment: HorizontalAlignment) -> TextParagraph:
	var words := TextParagraph.new()
	words.width = width
	words.alignment = alignment
	words.justification_flags = FILL
	words.break_flags = BREAK
	return words


func _paragraph(text: String, points: int, step: float, indent: float, alignment: HorizontalAlignment, width := WIDTH) -> Run:
	var run := Run.new()
	run.words = _plain(width, alignment)
	run.step = step
	if indent > 0.0:
		run.words.add_object(&"indent", Vector2(indent, 1), INLINE_ALIGNMENT_CENTER)
	_pour(run.words, text, points)
	return run


## A chapter's first paragraph, with a capital two lines tall.
func _opening(text: String, points: int, step: float) -> Run:
	var run := Run.new()
	run.words = _plain(WIDTH, HORIZONTAL_ALIGNMENT_FILL)
	run.step = step
	var tall := roundi((step + points * 0.68) / 0.68)
	run.words.set_dropcap(text.left(1), font("serif"), tall)
	run.words.add_string("x", font("serif"), points)
	# It counts as nearly two lines tall, so that two lines stand beside it.
	var spare := run.words.get_dropcap_size().y - run.words.get_line_size(0).y * 1.87
	run.words.clear()
	run.words.set_dropcap(text.left(1), font("serif"), tall, Rect2(0, 0, points * 0.12, -spare))
	run.initial = text.left(1)
	_pour(run.words, text.substr(1), points)
	return run


## Adds words, with _these_ in italics and long ones ready to be parted.
static func _pour(words: TextParagraph, text: String, points: int) -> void:
	var slanted := false
	for piece: String in text.split("_"):
		if not piece.is_empty():
			words.add_string(_soften(piece), font("serif_italic" if slanted else "serif"), points)
		slanted = not slanted


static func _soften(text: String) -> String:
	text = text.replace("—", JOINER + "—").replace(" " + JOINER + "—", " —" + JOINER)
	var out := PackedStringArray()
	var from := 0
	for found: RegExMatch in _long.search_all(text):
		var word := found.get_string()
		var parted: String = _parted.get(word.to_lower(), "")
		if parted.is_empty():
			continue
		out.append(text.substr(from, found.get_start() - from))
		var at := 0
		for part: String in parted.split("-"):
			out.append((SOFT_HYPHEN if at > 0 else "") + word.substr(at, part.length()))
			at += part.length()
		from = found.get_end()
	out.append(text.substr(from))
	return "".join(out)


## Each line of a poem is a paragraph of its own, and the whole stands in the middle.
func _verse(text: String, points: int, step: float) -> Array[Run]:
	var out: Array[Run] = []
	var widest := 0.0
	for line: String in text.split("\n"):
		var run := _paragraph(line.strip_edges(), points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 60.0)
		run.at.x = points * 1.6 if line.begins_with("  ") else 0.0
		widest = maxf(widest, run.at.x + run.words.get_non_wrapped_size().x)
		out.append(run)
	for run: Run in out:
		run.at.x += maxf(30.0, (WIDTH - widest) / 2.0)
	return out


func _table(text: String, points: int, step: float) -> Array[Run]:
	var out: Array[Run] = []
	for line: String in text.split("\n"):
		for column: int in 2:
			var run := _paragraph(line.get_slice("\t", column), points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 560.0)
			run.at.x = 110.0 + 560.0 * column
			run.to = column # Marks the second cell, which stands beside the first.
			out.append(run)
	return out


# Drawing.

## Draws some lines on a canvas. `origin` is the left edge of the words, in sheet
## units, and `sharp` is how many dots of the screen one unit takes.
static func draw_run(canvas: RID, run: Run, origin: Vector2, ink: Color, sharp: float) -> void:
	var tint := ink.lerp(Color(ink, 0.0), 0.18) if run.faint else ink
	var beside := 0 if run.initial.is_empty() else 2 # Lines next to the tall capital.
	if beside > 0 and run.from == 0:
		var foot := run.at + origin + Vector2(0, run.step + run.words.get_line_ascent(0))
		TextServerManager.get_primary_interface().shaped_text_draw(run.words.get_dropcap_rid(), canvas, foot, -1, -1, tint, sharp)
	for i: int in range(run.from, run.to):
		var at := run.at + origin + Vector2(0, (i - run.from) * run.step)
		if i < beside:
			at.x += run.words.get_dropcap_size().x
		if run.words.alignment == HORIZONTAL_ALIGNMENT_CENTER:
			at.x += (run.words.width - run.words.get_line_width(i)) / 2.0
		run.words.draw_line(canvas, at, i, tint, sharp)


## The words set on a page, without the marks for parting them, for tests.
func text_on(page: int) -> String:
	var chapter := chapter_at(page)
	var out := ""
	if chapter >= 0:
		for run: Run in pages(chapter)[page - start(chapter)]:
			if run.block < 0:
				continue
			var whole := set_text(run)
			var from := run.words.get_line_range(run.from).x
			var to := run.words.get_line_range(run.to - 1).y
			out += (run.initial if run.from == 0 else "") + whole.substr(from, to - from)
	return out.replace(SOFT_HYPHEN, "").replace(JOINER, "").replace("\ufffc", "")


## The words of a run's whole paragraph, as they were set.
static func set_text(run: Run) -> String:
	var server := TextServerManager.get_primary_interface()
	return server.shaped_get_text(run.words.get_rid())
