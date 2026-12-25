class_name LibPages
extends RefCounted
## Sets one book of the library in pages, a chapter at a time, when it is asked for.
##
## Everything is laid out on a page of SHEET units, whatever the window's size, so a
## page always holds the same words. data/grand_library/pages.json knows how many pages
## each chapter takes in each size of type, and tools/library/pages.gd writes it. A book
## that isn't in it, or has changed since, is counted here when it is opened.
##
## Pages are numbered from 0. Even ones are on the left. The first three are the
## bookplate, the title and the imprint, then come the contents if there are any, and
## the words begin on the right. The very last page has the date slip.
##
## A place in a book is {"chapter", "block", "at"}: a paragraph, and a letter in it.
## A chapter of -1 is the front, where block is the page, or -1 for the back.

const COUNTS := "res://data/grand_library/pages.json"
const VERSION := 4 ## Raise it when the rules here change how much fits on a page.
const SHEET := Vector2(1400, 2000)
const TOP := 214.0
const BOTTOM := 1812.0
const INNER := 142.0 ## The margin beside the spine.
const OUTER := 128.0
const WIDTH := 1130.0
const SIZES := 3
const LEADING := 1.3
const NOTE := 0.82 ## Footnotes, next to the size of the words.
const FRONT := 3 ## Bookplate, title and imprint.
const ENTRIES := 32 ## Lines of the contents on a page.
const KEPT := 5 ## Pieces held at once.
const LONG := 16 ## A chapter is set in pieces of about this many pages.
const TEXTS_KEPT := 3
const SMALLEST_VERSE := 0.8 ## How much smaller a poem with long lines may be set.
const FILL := TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_TRIM_EDGE_SPACES | TextServer.JUSTIFICATION_SKIP_LAST_LINE
const BREAK := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_EDGE_SPACES
const DIVISION := "(chapter|book|part|letter|canto|act|scene|stave|volume|section|adventure|fable|fytte|lecture|essay|stanza|no)"
const ORDINAL := "([ivxlc]+|\\d+|the [a-z-]+|first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth|last|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)"

static var _texts: Dictionary[String, Dictionary] = {} # Id: what the book says.
static var _known: Dictionary = {}
static var _numbered: RegEx
static var _numbered_later: RegEx
static var _roman: RegEx
static var _speaker: RegEx
static var _named: RegEx
static var _counted: RegEx
static var _ornament: RegEx
static var _plate: RegEx

var id := ""
var entry: Dictionary = {}
var front: Array = []
var chapters: Array = []
## Which of three sizes the words are in.
var size := 1
## The size of the letters on the page, in sheet units.
var body := 44
var face := "serif"
var paper := Color.WHITE
var ink := Color("241c14")
## The lines of the contents: {"title", "numeral", "chapter", "block"}.
var entries: Array[Dictionary] = []
var is_plates := false

var _counts: Array = [] # For each chapter its pieces: [first block, pages].
var _shapes: Dictionary = {} # Picture: its width and height, in its own dots.
var _pieces: Array[Vector4i] = [] # Chapter, first block, first page, pages.
var _laid: Dictionary[int, Array] = {} # Piece: its pages, each a list of Runs.
var _order: Array[int] = []
var _starts: PackedInt32Array = [] # Of the chapters.

# While a chapter is being set.
var _out: Array = []
var _here: Array[Run] = []
var _y := 0.0
var _waiting: Array = [] # A picture that goes at the top of the next page.


## Some lines of one paragraph on a page, or a picture.
class Run extends RefCounted:
	var words: TextParagraph
	var from := 0
	var to := 0 ## Not included.
	var at := Vector2.ZERO ## The top left of the first line.
	var step := 0.0 ## From one line to the next.
	var block := 0 ## Which paragraph of the chapter it is. -1 for headings.
	var faint := false
	var initial := "" ## The tall capital, which isn't among the words.
	var picture := "" ## The path of a picture, which fills `area`.
	var area := Rect2()
	var lines := 0 ## How tall a row of a table is, which is never parted.
	var is_last := false


func _init(new_id: String, new_size := 1, from: Node = null) -> void:
	id = new_id
	size = clampi(new_size, 0, SIZES - 1)
	LibType.busy.lock()
	_compile()
	var text := _text(id, from)
	entry = text.entry
	front = text.front
	chapters = text.chapters
	is_plates = entry.get("kind", "") == "plates"
	_choose_type()
	for chapter: int in chapters.size():
		if chapters[chapter].get("plates", false):
			var list: Array = chapters[chapter].paragraphs
			for i: int in list.size():
				entries.append({"title": caption(list[i]).replace("_", ""), "numeral": roman(i + 1) + ".", "chapter": chapter, "block": i})
		else:
			var listed: String = chapters[chapter].get("listed", chapters[chapter].title) # The name in the contents. "" leaves it out.
			if listed.is_empty() and chapters[chapter].has("listed"):
				continue
			var parts := split_title(listed)
			var whole := listed.replace("_", "").strip_edges()
			if parts[1].is_empty() or parts[0].length() > 18:
				parts = ["", whole.trim_suffix(".")]
			entries.append({"title": parts[1], "numeral": parts[0], "chapter": chapter, "block": 0})
	if entries.size() < 2:
		entries.clear()
	var known := _known_of(id)
	if not known.is_empty() and known.get("key", "") == key_of(id):
		_shapes = known.get("pictures", {})
		_counts = (known.counts[size] as Array).duplicate(true)
	LibType.busy.unlock()


static func _compile() -> void:
	LibType.busy.lock()
	if _numbered == null:
		_make_rules()
	LibType.busy.unlock()


static func _make_rules() -> void:
	_numbered = RegEx.create_from_string("(?i)^\\s*(%s\\.?\\s+%s\\b)[.:,—–-]*\\s*(.*)$" % [DIVISION, ORDINAL])
	_numbered_later = RegEx.create_from_string("(?i)^([^.]{2,60}\\.)\\s+%s\\.?\\s+%s\\b" % [DIVISION, ORDINAL])
	_roman = RegEx.create_from_string("^\\s*([IVXLC]+|\\d+)\\.[—–-]?\\s+(\\S.*)$")
	_speaker = RegEx.create_from_string("^_?([A-Z][A-Z’'. -]*[A-Z])_?(?:([.:])_?(?=\\s|$)|(?=\\n))")
	_named = RegEx.create_from_string("^([A-Z][a-zé]+(?: [A-Z][a-zé]+)?)([.:])(?= [A-Z(_“])")
	_counted = RegEx.create_from_string("^(.*\\S)\\s+(\\d{1,4})$")
	_ornament = RegEx.create_from_string("^[\\s*·.•—–_-]+$")
	_plate = RegEx.create_from_string("^!\\[([^\\]]*)\\]\\(([\\s\\S]*)\\)\\s*$")
	if FileAccess.file_exists(COUNTS):
		_known = JSON.parse_string(FileAccess.get_file_as_string(COUNTS))


## Reads a book and tidies it, or remembers it. A book without words still has pages.
static func _text(of: String, from: Node) -> Dictionary:
	if _texts.has(of) and not of.begins_with(LibBooks.OWN):
		return _texts[of]
	var about := LibBooks.entry(of, from)
	var words := LibBooks.text(of, from)
	if about.get("is_clean", false):
		_texts[of] = {"entry": about, "front": words.front, "chapters": words.chapters}
		return _texts[of]
	if about.is_empty() and of.begins_with(LibBooks.OWN) and from != null: # Far from the library, the book itself knows.
		for volume: Node in from.get_tree().get_nodes_in_group(LibVolume.GROUP):
			if (volume as LibVolume).book_id == of:
				about = (volume as LibVolume).entry
				words = about.get("text", {})
	var out: Array = []
	for chapter: Dictionary in words.get("chapters", []):
		if not (chapter.get("paragraphs", []) as Array).is_empty() or not String(chapter.get("title", "")).is_empty():
			out.append({"title": LibType.clean(String(chapter.get("title", ""))), "raw": chapter.get("paragraphs", [])}) # Tidied when it is read.
	if not (about.get("plates", []) as Array).is_empty():
		var list: Array = (about.plates as Array).map(func(plate: Dictionary) -> String: return "![%s](%s)" % [plate.file, LibType.clean(plate.get("caption", ""))])
		out.append({"title": "Plates", "paragraphs": list, "plates": true})
	if out.is_empty():
		out.append({"title": "", "paragraphs": ["The leaves of this copy are blank."]})
	var lines: Array = (words.get("front", []) as Array).map(func(line: String) -> String: return LibType.clean(line).strip_edges())
	var made := {"entry": about, "front": lines.filter(func(line: String) -> bool: return not line.is_empty()), "chapters": out}
	_texts[of] = made
	while _texts.size() > TEXTS_KEPT:
		_texts.erase(_texts.keys()[0])
	return made


## Changes when the words of a book do, or the rules here.
static func key_of(of: String) -> String:
	if of.begins_with(LibBooks.OWN):
		return ""
	var about := LibBooks.entry(of)
	var words := FileAccess.get_md5(LibBooks.file_of(of)) if FileAccess.file_exists(LibBooks.file_of(of)) else ""
	return "%d %s" % [VERSION, (words + JSON.stringify(about.get("plates", [])) + String(about.get("mark", "")).left(1) + str(about.get("year", 0))).md5_text().left(12)]


static func _known_of(of: String) -> Dictionary:
	if LibBooks.others.has(of) and not _known.has(of) and FileAccess.file_exists(LibBooks.others[of].pages):
		_known[of] = JSON.parse_string(FileAccess.get_file_as_string(LibBooks.others[of].pages))
	return _known.get(of, {}) if not of.begins_with(LibBooks.OWN) else {}


## Children get larger letters. Poems, plays and old books get an older face.
func _choose_type() -> void:
	var shelf := String(entry.get("mark", "")).left(1)
	var old := int(entry.get("year", 1900)) < 1800
	body = [38, 44, 54][size]
	if shelf == "B" or old or entry.get("is_poem", false):
		face = "garamond"
		body = [42, 48, 58][size]
	elif shelf == "F":
		body = [46, 54, 66][size]
	var dice := absi(id.hash())
	# Some paper was better than other paper, and all of it is a hundred years old.
	paper = [Color(1.0, 1.0, 1.0), Color(1.06, 1.07, 1.09), Color(1.09, 1.1, 1.14), Color(1.04, 1.04, 1.01), Color(1.08, 1.07, 1.07), Color(1.12, 1.13, 1.19)][dice % 6]
	ink = [Color("241c14"), Color("1c1a1a"), Color("2b2018"), Color("211d1b")][dice / 6 % 4]


# What the book says.

static func roman(number: int) -> String:
	var out := ""
	for step: Array in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while number >= int(step[0]):
			out += String(step[1])
			number -= int(step[0])
	return out


## ["CHAPTER II.", "The Pool of Tears"] from "Chapter II. The Pool of Tears". Either may be empty.
static func split_title(whole: String) -> PackedStringArray:
	_compile()
	var number := PackedStringArray()
	var rest := whole.replace("_", "").replace("\n", " ").strip_edges()
	while true:
		var found := _numbered.search(rest)
		if found == null:
			break
		number.append(found.get_string(1).to_upper() + ".")
		rest = found.get_string(4).strip_edges()
		var later := _numbered_later.search(rest) # "Book I. Recalled to Life. Chapter II. The Mail"
		if later != null:
			number.append(later.get_string(1).to_upper())
			rest = rest.substr(later.get_end(1)).strip_edges()
	if number.is_empty():
		var found := _roman.search(rest)
		if found != null:
			number.append(found.get_string(1) + ".")
			rest = found.get_string(2)
	return [" ".join(number), rest.trim_suffix(".") if not rest.ends_with("..") else rest]


## The name a chapter goes by in the head of a page.
func title(chapter: int) -> String:
	var parts := split_title(chapters[chapter].title)
	if not parts[1].is_empty():
		return parts[1]
	return parts[0].trim_suffix(".") if not parts[0].is_empty() else String(entry.get("title", ""))


func paragraphs(chapter: int) -> Array:
	var one: Dictionary = chapters[chapter]
	LibType.busy.lock() # Every copy of a book shares its words.
	if not one.has("paragraphs"):
		one["paragraphs"] = (one.raw as Array).filter(func(text: String) -> bool: return not text.strip_edges().is_empty()).map(LibType.clean)
		one.erase("raw")
	var list: Array = one.paragraphs
	LibType.busy.unlock()
	return list


func book_title() -> String:
	return String(entry.get("title", "A book"))


static func is_picture(text: String) -> bool:
	return text.begins_with("![")


static func caption(text: String) -> String:
	var found := _plate.search(text)
	return found.get_string(2).strip_edges() if found != null else ""


## Where the file of a picture paragraph is.
func picture_path(text: String) -> String:
	var found := _plate.search(text)
	return LibBooks.PLATES % id + found.get_string(1) if found != null else ""


## A picture's own width and height. Knowing them ahead saves opening it.
func shape_of(path: String) -> Vector2:
	var file := path.get_file()
	if not _shapes.has(file):
		var picture := LibPictures.now(path)
		_shapes[file] = [picture.get_width(), picture.get_height()] if picture != null else [400, 300]
	return Vector2(_shapes[file][0], _shapes[file][1])


func shapes() -> Dictionary:
	return _shapes


# Where things are.

## An even number, so that the words begin on the right. The second may be blank.
func contents_pages() -> int:
	var many := ceili(float(entries.size()) / ENTRIES)
	return many + many % 2


func first_page() -> int:
	return FRONT + contents_pages()


## How many pages a chapter takes.
func length(chapter: int) -> int:
	return start(chapter + 1) - start(chapter)


func start(chapter: int) -> int:
	if _starts.is_empty():
		if _counts.size() != chapters.size():
			_counts = count()
		_pieces.clear()
		var at := first_page()
		for i: int in chapters.size():
			_starts.append(at)
			for piece: Array in _counts[i]:
				_pieces.append(Vector4i(i, int(piece[0]), at, int(piece[1])))
				at += int(piece[1])
		_starts.append(at)
	return _starts[chapter]


## All of them, with the date slip on the last, which is a right-hand page.
func page_count() -> int:
	var words := start(chapters.size()) + 1
	return words + words % 2


func slip_page() -> int:
	return page_count() - 1


## The last page with words on it.
func last_page() -> int:
	return start(chapters.size()) - 1


## The chapter a page belongs to, or -1 for the front of the book and past the end.
func chapter_at(page: int) -> int:
	if page < first_page() or page >= start(chapters.size()):
		return -1
	return _starts.bsearch(page, false) - 1


## The number printed on a page. The words start at 1.
func number(page: int) -> int:
	return page - first_page() + 1


## What is set on a page.
func runs(page: int) -> Array:
	if chapter_at(page) < 0:
		return []
	var piece := _pieces.size() - 1
	while _pieces[piece].z > page:
		piece -= 1
	var laid := _pages(piece)
	return laid[page - _pieces[piece].z] if page - _pieces[piece].z < laid.size() else []


## A place in the book that doesn't depend on the size of the type.
func place_of(page: int) -> Dictionary:
	var chapter := chapter_at(page)
	if chapter < 0:
		return {"chapter": -1, "block": page if page < first_page() else -1, "at": 0}
	var picture := -1
	for run: Run in runs(page):
		if run.block >= 0 and run.picture.is_empty() and run.words != null and not is_picture(paragraphs(chapter)[run.block]):
			return {"chapter": chapter, "block": run.block, "at": run.words.get_line_range(run.from).x}
		if run.block >= 0 and picture < 0:
			picture = run.block
	return {"chapter": chapter, "block": maxi(picture, 0), "at": 0}


func page_of(place: Dictionary) -> int:
	var chapter := int(place.get("chapter", -1))
	var block := int(place.get("block", 0))
	if chapter < 0:
		return clampi(block, 0, first_page() - 1) if block >= 0 else page_count() - 1
	chapter = mini(chapter, chapters.size() - 1)
	var piece := 0
	start(chapter)
	for i: int in _pieces.size():
		if _pieces[i].x == chapter and (_pieces[i].y <= block or _pieces[i].y == 0):
			piece = i
	var laid := _pages(piece)
	var first := _pieces[piece].z
	var found := first
	var wants_picture := block < paragraphs(chapter).size() and is_picture(paragraphs(chapter)[block])
	for i: int in laid.size():
		for run: Run in laid[i]:
			if run.block < 0:
				continue
			if wants_picture:
				if run.block == block:
					return first + i
				continue
			if is_picture(paragraphs(chapter)[run.block]): # It may stand later than its turn.
				continue
			if run.block > block or run.block == block and run.words.get_line_range(run.from).x > int(place.get("at", 0)):
				return found
			found = first + i
	return found


## Where a reader is who went on for some pages from a place.
func further(place: Dictionary, by: int) -> Dictionary:
	return place_of(clampi(page_of(place) + by, first_page(), last_page()))


# Setting the type.

## The pages of a chapter, each a list of Runs. All of a long one takes a while.
func pages(chapter: int) -> Array:
	var out: Array = []
	start(chapter)
	for i: int in _pieces.size():
		if _pieces[i].x == chapter:
			out.append_array(_pages(i))
	return out


func _pages(piece: int) -> Array:
	if not _laid.has(piece):
		var one := _pieces[piece]
		var last := piece + 1 == _pieces.size() or _pieces[piece + 1].x != one.x
		_laid[piece] = _lay_out(one.x, one.y, paragraphs(one.x).size() if last else _pieces[piece + 1].y)
		if _laid[piece].size() > one.w: # It can only be a few lines. Nothing may be lost.
			push_warning("%s: chapter %d takes %d pages, not %d. Run tools/library/pages.gd" % [id, one.x, _laid[piece].size(), one.w])
			for extra: Array in _laid[piece].slice(one.w):
				_laid[piece][one.w - 1].append_array(extra)
	_order.erase(piece)
	_order.append(piece)
	while _order.size() > KEPT:
		_laid.erase(_order.pop_front())
	return _laid[piece]


## The pieces of every chapter and how many pages each takes. A long chapter is parted
## where a page happens to begin with a new paragraph, so that nobody can tell.
func count() -> Array:
	var out: Array = []
	for i: int in chapters.size():
		var laid := _lay_out(i, 0, paragraphs(i).size())
		var pieces: Array = [[0, 0]]
		for page: int in laid.size():
			if int(pieces[-1][1]) >= LONG and laid.size() - page > LONG / 2.0 and not chapters[i].get("plates", false):
				var from := _fresh_start(laid[page - 1], laid[page])
				if from > 0:
					pieces.append([from, 0])
			pieces[-1][1] += 1
		out.append(pieces)
	return out


## The paragraph that a page begins with, or 0 if something runs on from the page before.
static func _fresh_start(before: Array, page: Array) -> int:
	if page.is_empty() or before.is_empty():
		return 0
	var first := page[0] as Run
	if first.block <= 0 or first.from > 0 or not first.picture.is_empty() or first.words == null:
		return 0
	for run: Run in before:
		if run.block >= first.block or run.block < 0:
			return 0
	for run: Run in page:
		if run.block < first.block:
			return 0
	return first.block


## Sets some paragraphs of a chapter, from one up to another. The first bring the title along.
func _lay_out(chapter: int, begin: int, end: int) -> Array:
	LibType.busy.lock()
	var out := _set_words(chapter, begin, end)
	LibType.busy.unlock()
	return out


func _set_words(chapter: int, begin: int, end: int) -> Array:
	_out = []
	_here = []
	_waiting = []
	_y = TOP
	if chapters[chapter].get("plates", false):
		for text: String in paragraphs(chapter):
			_set_plate(text, _out.size())
			_out.append(_here)
			_here = []
		return _out
	if begin == 0:
		_set_title(chapter)
	var words: Array = paragraphs(chapter)
	var names := _speakers(words)
	var is_play := not names.is_empty()
	var poems := _measure_verse(words) if not is_play else PackedVector2Array()
	var opening := not is_play and begin == 0
	for i: int in range(begin, end):
		var text: String = words[i]
		if is_picture(text):
			_set_picture(text, i, i == words.size() - 1)
			continue
		var note := text.begins_with("*") and not text.begins_with("* *") and not text.begins_with("**")
		var points := roundi(body * NOTE) if note else body
		var step := roundf(points * LEADING)
		var rows: Array[Run] = []
		var gap := 0.0
		var together := 0 # Lines that must not be parted from the first.
		if _ornament.search(text) != null:
			rows = [_paragraph("* * *", points, step, 0.0, HORIZONTAL_ALIGNMENT_CENTER)]
			gap = step * 0.35
		elif "\t" in text:
			rows = _table(text, body, step)
			gap = step * 0.6
		elif is_play and _opens_speech(text, names) != null:
			opening = false
			rows = _speech(text, _opens_speech(text, names), points, step)
			gap = step * 0.3
			together = mini(rows.size(), 2)
		elif "\n" in text:
			opening = false
			var place := poems[i] if not poems.is_empty() else Vector2(body * 1.5, 1.0)
			points = roundi(points * place.y)
			step = roundf(points * LEADING)
			rows = _verse(text, points, step, place.x)
			gap = step * (0.12 if entry.get("is_poem", false) else 0.5)
			together = rows.size() if rows.size() <= 8 else 2
		elif _is_subhead(text):
			rows = [_paragraph(text, roundi(points * 0.92), step, 0.0, HORIZONTAL_ALIGNMENT_CENTER)]
			gap = step * 0.7
			together = 4
		elif is_play:
			rows = [_paragraph(text, points, step, 0.0, HORIZONTAL_ALIGNMENT_FILL)]
			gap = step * 0.3
		else:
			var tall := _tall_capital(text) if opening and not note else ""
			opening = false
			if not tall.is_empty():
				rows = [_opening(text, tall, points, step)]
				if rows[0].words.get_line_count() < 2:
					rows = []
			if rows.is_empty():
				rows = [_paragraph(text, points, step, 0.0 if note else body * 1.25, HORIZONTAL_ALIGNMENT_FILL)]
			if note:
				gap = step * 0.35
		if _y > TOP:
			_y += gap
		if together > 1 and _y + together * step > BOTTOM and not _here.is_empty():
			_new_page()
		for row: Run in rows:
			row.block = i
			row.faint = note
			_pour_out(row)
		_y += gap
	if chapter == chapters.size() - 1 and end == words.size() and not entry.get("is_poem", false) and not _ends_itself(words):
		if _y > BOTTOM - 150.0:
			_new_page()
		_heading("THE END", face, 38, 8.0, _y + 70.0)
	if not _waiting.is_empty():
		_new_page()
	_out.append(_here)
	return _out


## Lets the lines of a paragraph run on over as many pages as they need.
func _pour_out(row: Run) -> void:
	var all := row.words.get_line_count()
	var from := 0
	if row.lines > 0: # A cell of a table. The first of its row makes room, and the last goes on below.
		if row.to == 0 and _y + row.lines * row.step > BOTTOM and not _here.is_empty():
			_new_page()
		row.at.y = _y
		row.to = all
		_here.append(row)
		if row.is_last:
			_y += row.lines * row.step
		return
	while from < all:
		var fits := floori((BOTTOM - _y + 1.0) / row.step)
		var left := all - from
		var take := mini(left, fits)
		if take < left:
			if left - take == 1 and take > 2: # No last line alone on a new page.
				take -= 1
			if from == 0 and take < mini(2, all):
				take = 0
		if take <= 0:
			if _here.is_empty():
				take = 1
			else:
				_new_page()
				continue
		var run := Run.new()
		run.words = row.words
		run.from = from
		run.to = from + take
		run.at = Vector2(row.at.x, _y)
		run.step = row.step
		run.block = row.block
		run.faint = row.faint
		run.initial = row.initial
		_here.append(run)
		from += take
		_y += take * row.step


func _new_page() -> void:
	_out.append(_here)
	_here = []
	_y = TOP
	if not _waiting.is_empty():
		var waiting := _waiting
		_waiting = []
		_place_picture(waiting)


# The title of a chapter.

func _set_title(chapter: int) -> void:
	var parts := split_title(chapters[chapter].title)
	if parts[0].is_empty() and parts[1].is_empty():
		return
	_y += 96.0
	if not parts[0].is_empty():
		_y = _heading(parts[0], face, 52 if parts[1].is_empty() else 46, 6.0, _y) + 22.0
	if not parts[1].is_empty():
		var long := parts[1].length()
		var points := 60 if long < 45 else 50 if long < 90 else 40
		_y = _heading(parts[1].to_upper() if long < 60 else parts[1], "serif_bold" if face == "serif" else face, points, 3.0 if long < 60 else 0.0, _y)
	_y += 58.0


## A line or two in the middle of the page. Returns where it ends.
func _heading(text: String, in_face: String, points: int, air: float, y: float) -> float:
	var run := Run.new()
	run.words = _plain(WIDTH - 60.0, HORIZONTAL_ALIGNMENT_CENTER)
	run.words.add_string(text, LibType.spaced(in_face, air), points)
	run.to = run.words.get_line_count()
	run.at = Vector2(30.0, y)
	run.step = roundf(points * 1.35)
	run.block = -1
	_here.append(run)
	return y + run.step * run.to


func _ends_itself(words: Array) -> bool:
	if words.is_empty() or is_picture(words[-1]):
		return false
	var last := String(words[-1]).to_upper().replace("_", "").strip_edges()
	return last.length() < 60 and ("END" in last or "FINIS" in last or "CURTAIN" in last)


## Short lines in capitals inside a chapter, such as a number or the name of a part.
static func _is_subhead(text: String) -> bool:
	var bare := text.replace("_", "").strip_edges()
	if bare.length() > 70 or bare.is_empty() or bare[0] in ["“", "\"", "‘", "'", "—", "(", "["] or bare[-1] in ["!", "?", ",", ";"]:
		return false
	return bare == bare.to_upper() and bare != bare.to_lower() and not bare.contains("  ")


# Pictures.

func _set_plate(text: String, block: int) -> void:
	_y = TOP - 60.0
	var laid := _measure_picture(text, block, BOTTOM + 50.0 - _y, 2.6)
	_y += maxf((BOTTOM + 50.0 - _y - float(laid[2])) * 0.42, 0.0)
	_place_picture(laid)


func _set_picture(text: String, block: int, is_last: bool) -> void:
	var shape := shape_of(picture_path(text))
	var most := (BOTTOM - TOP) * (0.62 if shape.x > shape.y * 0.85 else 0.92)
	var laid := _measure_picture(text, block, most, 1.9)
	if float(laid[2]) - (laid[0] as Run).area.size.y > most * 0.5: # Its words are a page of their own. They run on below it.
		laid = _measure_picture("![%s]()" % picture_path(text).get_file(), block, most * 0.6, 1.9)
		if _y + float(laid[2]) > BOTTOM and not _here.is_empty():
			_new_page()
		_place_picture(laid)
		var under := _paragraph(caption(text), 34, 44.0, 0.0, HORIZONTAL_ALIGNMENT_FILL)
		under.block = block
		_pour_out(under)
		_y += body * 0.7
		return
	if _y > TOP:
		_y += body * 0.7
	if _y + float(laid[2]) > BOTTOM and not _here.is_empty():
		if _waiting.is_empty() and not is_last and BOTTOM - _y > body * LEADING * 4.0:
			_waiting = laid # The words go on, and it comes at the top of the next page.
			return
		_new_page()
		if _y + float(laid[2]) > BOTTOM and not _here.is_empty():
			_new_page()
	_place_picture(laid)


## [Run of the picture, Run of its caption or null, height of both].
func _measure_picture(text: String, block: int, most: float, enlarge: float) -> Array:
	var path := picture_path(text)
	var words := caption(text)
	var under: Run = null
	var below := 0.0
	if not words.is_empty():
		for points: int in [34, 30, 26]:
			under = _paragraph(words, points, roundf(points * 1.28), 0.0, HORIZONTAL_ALIGNMENT_CENTER, WIDTH - 90.0)
			under.at.x = 45.0
			below = under.words.get_line_count() * under.step + 26.0
			if below < most * 0.35:
				break
		under.block = block
		under.to = under.words.get_line_count()
	var shape := shape_of(path)
	var grow := minf(minf(WIDTH / shape.x, maxf(most - below, 300.0) / shape.y), enlarge)
	var run := Run.new()
	run.picture = path
	run.block = block
	run.area = Rect2(Vector2((WIDTH - shape.x * grow) / 2.0, 0), shape * grow)
	return [run, under, run.area.size.y + below]


func _place_picture(laid: Array) -> void:
	var run := laid[0] as Run
	run.area.position.y = _y
	_here.append(run)
	var under := laid[1] as Run
	if under != null:
		under.at.y = _y + run.area.size.y + 18.0
		_here.append(under)
	_y += float(laid[2]) + body * 0.8


# Paragraphs.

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


## The letter to print tall, with a quotation mark before it, or nothing.
static func _tall_capital(text: String) -> String:
	var many := 2 if text.left(1) in ["“", "‘"] else 1
	var letter := text.substr(many - 1, 1)
	return text.left(many) if letter >= "A" and letter <= "Z" and text.length() > 60 else ""


## A chapter's first paragraph, with a capital two lines tall.
func _opening(text: String, initial: String, points: int, step: float) -> Run:
	var run := Run.new()
	run.words = _plain(WIDTH, HORIZONTAL_ALIGNMENT_FILL)
	run.step = step
	var letters := LibType.font(face)
	var tall := roundi((step + points * 0.68) / 0.68)
	run.words.set_dropcap(initial, letters, tall)
	run.words.add_string("x", letters, points)
	# It counts as nearly two lines tall, so that two lines stand beside it.
	var spare := run.words.get_dropcap_size().y - run.words.get_line_size(0).y * 1.87
	run.words.clear()
	run.words.set_dropcap(initial, letters, tall, Rect2(0, 0, points * 0.12, -spare))
	run.initial = initial
	_pour(run.words, text.substr(initial.length()), points)
	return run


## Adds words, with _these_ in italics and long ones ready to be parted.
func _pour(words: TextParagraph, text: String, points: int) -> void:
	if "_" not in text:
		words.add_string(LibType.soften(text), LibType.font(face), points)
		return
	var slanted := false
	for piece: String in text.split("_"):
		if not piece.is_empty():
			words.add_string(LibType.soften(piece), LibType.font(face + "_italic" if slanted else face), points)
		slanted = not slanted


# Poems and plays.

## Every poem stands in the middle as one block, so stanzas that follow each other
## share their left edge, and are set smaller if their lines are long. Gives the edge
## and the size for each paragraph.
func _measure_verse(words: Array) -> PackedVector2Array:
	var out: PackedVector2Array = []
	out.resize(words.size())
	var letters := LibType.font(face)
	var from := 0
	while from < words.size():
		if "\n" not in words[from] or "\t" in words[from]:
			from += 1
			continue
		var to := from
		var widest := 0.0
		while to < words.size() and ("\n" in words[to] or to + 1 < words.size() and "\n" in words[to + 1] and String(words[to]).length() < 70) and "\t" not in words[to] and not is_picture(words[to]):
			for line: String in String(words[to]).split("\n"):
				if line.length() * body * 0.62 > widest: # Only lines that may be the longest are worth measuring.
					widest = maxf(widest, _set_in(line) + letters.get_string_size(line.strip_edges().replace("_", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, body).x)
			to += 1
		var smaller := clampf((WIDTH - 40.0) / widest, SMALLEST_VERSE, 1.0)
		for i: int in range(from, to):
			out[i] = Vector2(maxf(20.0, (WIDTH - widest * smaller) / 2.0), smaller)
		from = maxi(to, from + 1)
	return out


## How far a line of verse is set in from the edge, by the spaces before it.
func _set_in(line: String) -> float:
	return minf((line.length() - line.strip_edges(true, false).length()) * body * 0.42, WIDTH * 0.6)


## Each line of a poem is a paragraph of its own. One too long for the page goes on
## below, set in further. The number of a line stands at the far edge.
func _verse(text: String, points: int, step: float, edge: float) -> Array[Run]:
	var out: Array[Run] = []
	var slanted := false # Emphasis may run over several lines.
	for line: String in text.split("\n"):
		var bare := line.strip_edges()
		if slanted:
			bare = "_" + bare
		slanted = bare.count("_") % 2 == 1
		var x := edge + _set_in(line)
		var counted := _counted.search(bare)
		if counted != null and int(counted.get_string(2)) % 5 == 0 and int(counted.get_string(2)) > 0:
			var alone := _paragraph(counted.get_string(1), points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - x)
			if alone.words.get_line_count() == 1 and x + alone.words.get_line_width(0) < WIDTH - 90.0:
				var number_beside := _paragraph(counted.get_string(2), roundi(points * 0.8), step, 0.0, HORIZONTAL_ALIGNMENT_RIGHT, 80.0)
				number_beside.at.x = WIDTH - 80.0
				number_beside.to = 1
				number_beside.is_last = true
				alone.at.x = x
				for run: Run in [alone, number_beside]:
					run.lines = 1
					out.append(run)
				continue
		var run := _paragraph(bare, points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - x)
		run.at.x = x
		if run.words.get_line_count() > 1:
			var first := set_text(run).left(run.words.get_line_range(0).y).strip_edges()
			var rest := _part_line(bare, first)
			run = _paragraph(rest[0], points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - x + 60.0)
			run.at.x = x
			out.append(run)
			x = minf(x + points * 1.6, WIDTH * 0.7)
			run = _paragraph(rest[1], points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - x)
			run.at.x = x
		if run.words.get_line_width(0) > WIDTH - x + 1.0: # One word wider than the page.
			run = _paragraph(bare, floori(points * (WIDTH - x) / run.words.get_line_width(0)) - 1, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - x)
			run.at.x = x
		out.append(run)
	return out


## Parts a line after some words, and keeps emphasis on both sides.
static func _part_line(line: String, first: String) -> PackedStringArray:
	var wanted := LibType.plain(first).length()
	var i := 0
	var seen := 0
	var slanted := false
	while i < line.length() and (seen < wanted or line[i] == "_"):
		if line[i] == "_":
			slanted = not slanted
		else:
			seen += 1
		i += 1
	while i > 0 and i < line.length() and line[i] != " ": # Back to the last whole word.
		i -= 1
		if line[i] == "_":
			slanted = not slanted
	return [line.left(i) + ("_" if slanted else ""), ("_" if slanted else "") + line.substr(i).strip_edges()]


## Who speaks in a chapter of a play, or nobody if it isn't one. "*" stands for names in
## capitals. Others count when they come again and again.
static func _speakers(words: Array) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	var loud := 0
	var quiet: Dictionary[String, int] = {}
	for text: String in words:
		if _speaker.search(text) != null:
			loud += 1
			continue
		var found := _named.search(text)
		if found != null:
			quiet[found.get_string(1)] = quiet.get(found.get_string(1), 0) + 1
	if loud > 3 and loud * 4 > words.size():
		out["*"] = true
	var spoken := 0
	for who: String in quiet:
		if quiet[who] > 2 and who not in ["Mr", "Mrs", "Dr", "No", "Yes", "Oh"]:
			spoken += quiet[who]
	if spoken > 20 and spoken * 5 > words.size() * 2:
		for who: String in quiet:
			out[who] = true
	return out


static func _opens_speech(text: String, names: Dictionary[String, bool]) -> RegExMatch:
	if names.has("*"):
		return _speaker.search(text)
	var found := _named.search(text)
	return found if found != null and names.has(found.get_string(1)) else null


## Who speaks, in small capitals, and what they say. Verse stands under the name.
func _speech(text: String, found: RegExMatch, points: int, step: float) -> Array[Run]:
	var who := found.get_string(1)
	var rest := text.substr(found.get_end()).strip_edges(false)
	var is_verse := "\n" in rest.strip_edges()
	var out: Array[Run] = []
	if is_verse or rest.begins_with("\n"):
		var lines := rest.trim_prefix("\n").split("\n")
		var name_line := _paragraph("", points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		_name(name_line.words, who, found.get_string(2), points)
		if not rest.begins_with("\n"): # A direction, or the first line of the speech.
			var beside := rest.get_slice("\n", 0).strip_edges()
			if beside.begins_with("(") or beside.begins_with("[") or beside.begins_with("_"):
				_pour(name_line.words, " " + beside, points)
				lines = rest.trim_prefix(rest.get_slice("\n", 0) + "\n").split("\n")
		out.append(name_line)
		out.append_array(_verse("\n".join(lines), points, step, body * 1.5))
		return out
	var run := _paragraph("", points, step, 0.0, HORIZONTAL_ALIGNMENT_FILL)
	_name(run.words, who, found.get_string(2), points)
	_pour(run.words, " " + rest.strip_edges(), points)
	return [run]


func _name(words: TextParagraph, who: String, mark: String, points: int) -> void:
	var small := ""
	for i: int in who.length():
		small += who[i] if i == 0 or who[i - 1] in " -" else who[i].to_lower()
	words.add_string(small + mark, LibType.small_capitals(), roundi(points * (1.0 if face == "garamond" else 1.06)))


func _table(text: String, points: int, step: float) -> Array[Run]:
	var out: Array[Run] = []
	var lines := text.split("\n")
	var columns := 2
	for line: String in lines:
		columns = maxi(columns, line.count("\t") + 1)
	points = roundi(points * (1.0 if columns < 3 else 0.86 if columns < 5 else 0.66))
	var wide := (WIDTH - 60.0) / columns
	for line: String in lines:
		var row: Array[Run] = []
		var tallest := 1
		for column: int in columns:
			if column > 0 and column > line.count("\t"):
				break
			var run := _paragraph(line.get_slice("\t", column), points, step, 0.0, HORIZONTAL_ALIGNMENT_LEFT, wide - 24.0)
			run.at.x = 30.0 + wide * column
			run.to = column
			tallest = maxi(tallest, run.words.get_line_count())
			row.append(run)
		for run: Run in row:
			run.lines = tallest
		row[-1].is_last = true
		out.append_array(row)
	return out


# Drawing.

## Draws some lines on a canvas. `origin` is the left edge of the words, in sheet
## units, and `sharp` is how many dots of the screen one unit takes.
static func draw_run(canvas: RID, run: Run, origin: Vector2, color: Color, sharp: float) -> void:
	if run.words == null:
		return
	var tint := color.lerp(Color(color, 0.0), 0.18) if run.faint else color
	var beside := 0 if run.initial.is_empty() else 2 # Lines next to the tall capital.
	if beside > 0 and run.from == 0:
		var foot := run.at + origin + Vector2(0, run.step + run.words.get_line_ascent(0))
		TextServerManager.get_primary_interface().shaped_text_draw(run.words.get_dropcap_rid(), canvas, foot, -1, -1, tint, sharp)
	var ascent := run.words.get_line_ascent(run.from) # A taller letter from another face must not bring two lines nearer.
	for i: int in range(run.from, run.to):
		var at := run.at + origin + Vector2(0, (i - run.from) * run.step + ascent - run.words.get_line_ascent(i))
		if i < beside:
			at.x += run.words.get_dropcap_size().x
		if run.words.alignment == HORIZONTAL_ALIGNMENT_CENTER:
			at.x += (run.words.width - run.words.get_line_width(i)) / 2.0
		elif run.words.alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			at.x += run.words.width - run.words.get_line_width(i)
		run.words.draw_line(canvas, at, i, tint, sharp)


## The words set on a page, without the marks for parting them.
func text_on(page: int) -> String:
	var out := ""
	for run: Run in runs(page):
		if run.block < 0 or run.words == null:
			continue
		var whole := set_text(run)
		var from := run.words.get_line_range(run.from).x
		var to := run.words.get_line_range(run.to - 1).y
		out += (run.initial if run.from == 0 else "") + whole.substr(from, to - from)
	return LibType.plain(out)


## The words of a run's whole paragraph, as they were set.
static func set_text(run: Run) -> String:
	return TextServerManager.get_primary_interface().shaped_get_text(run.words.get_rid())
