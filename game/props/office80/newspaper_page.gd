class_name Office80NewsPage
extends Control
## One frame of microfilm: a newspaper page, a building plan or a title card,
## laid out from data/office80/newspapers.json.
##
## A page is a stack of bands. A band is a row of cells, each "w" columns wide,
## and a cell is a list of blocks: banner, head, deck, by, text, art, box, ads,
## label, table, stocks, hours, rule and gap. Space left over goes to pictures, then
## to the short fillers every newspaper kept for the purpose.

const FILE := "res://data/office80/newspapers.json"
const UPRIGHT := Vector2i(1500, 2200)
const LYING := Vector2i(2200, 1500)
const EDGE := 56.0
const GUTTER := 24.0
const SPACE := 13.0
const JUSTIFY := TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_SKIP_LAST_LINE

## Headlines, body, advertisements.
const FACES: Dictionary[String, Array] = {
	"old": ["serif_bold", "serif", "deco"],
	"middle": ["serif_bold", "serif", "script"],
	"late": ["serif_bold", "serif", "round"],
	"plan": ["sign", "sign_light", "sign"],
}

static var _data: Dictionary = {}
## Paragraphs do not keep their typeface loaded, so something has to.
static var _fonts: Dictionary[String, Font] = {}

## Pixels of height the page needs but does not have. Zero or less if it fits.
var overflow := 0.0
## The largest hole left at the foot of a cell.
var hole := 0.0

## What is where: [place, block], in reading order.
var printed: Array[Array] = []

var _reel: Dictionary
var _page: Dictionary
var _paper := Color("efe9dc")
var _ink := Color("171513")
var _faces: Array
var _marks: Array[Callable] = []
var _fillers: Array = []
var _next_filler := 0
## Body text is set larger on a page with room to spare.
var _body := 1.0
var _boxed := false


## A block measured for one width. `stretch` is how much taller it may grow.
class Piece:
	var height := 0.0
	var stretch := 0.0
	var draw: Callable # (at: Vector2, height: float)
	var opens := false # Starts an item, so room may be left above it.
	var block: Dictionary


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(FILE)
	return _data


static func _font(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


static func reels() -> Dictionary:
	return data().get("reels", {})


## Frames on a reel: a title card, the pages and an end card.
static func frames(reel: String) -> int:
	return (reels()[reel].pages as Array).size() + 2


static func pixels(reel: String) -> Vector2i:
	return LYING if reels()[reel].get("lying", false) else UPRIGHT


func _init(reel: String, frame: int) -> void:
	_reel = reels()[reel]
	size = pixels(reel)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_faces = FACES[String(_reel.get("era", "old"))]
	_fillers = _reel.get("fillers", [])
	_next_filler = (frame - 1) * 4
	var pages: Array = _reel.pages
	if frame <= 0:
		_title_card()
	elif frame > pages.size():
		_end_card()
	else:
		_page = pages[frame - 1]
		if _page.has("sheet"):
			_plan_sheet()
		else:
			_news(frame)


## What a copy of the story at a point says, as the blocks of a Document.
func copy_of(at: Vector2) -> Array:
	var start := -1
	var nearest := INF
	for i: int in printed.size():
		var place: Rect2 = printed[i][0]
		var away := at.distance_to(at.clamp(place.position, place.end))
		if away < nearest:
			nearest = away
			start = i
	var column := (printed[start][0] as Rect2).position.x if start >= 0 else 0.0
	while start > 0 and not _begins(printed[start][1]) and (printed[start - 1][0] as Rect2).position.x == column:
		start -= 1
	var result: Array = []
	for i: int in range(maxi(start, 0), printed.size()):
		if i > start and ((printed[i][0] as Rect2).position.x != column or not result.is_empty() and _begins(printed[i][1])):
			break
		_copy(printed[i][1], result)
	return result


static func _begins(block: Dictionary) -> bool:
	return block.has("head") or block.has("banner") or block.has("label") or block.has("box")


static func _copy(block: Dictionary, result: Array) -> void:
	for key: String in ["banner", "head", "label"]:
		if block.has(key):
			result.append({"title": block[key], "points": 46})
	if block.has("deck"):
		result.append({"text": block.deck, "points": 32})
	if block.has("by"):
		result.append({"small": block.by})
	if block.has("text"):
		for part: String in String(block.text).split("\n", false):
			result.append({"text": part})
	if block.has("ads"):
		for item: String in block.ads:
			result.append({"text": item})
	if block.has("table"):
		result.append({"columns": block.table})
	if block.has("caption"):
		result.append({"small": "[Picture]  " + String(block.caption)})
	for inner: Dictionary in block.get("box", []):
		_copy(inner, result)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _paper)
	for mark: Callable in _marks:
		mark.call()


# Newspaper pages

func _news(frame: int) -> void:
	var top := _masthead() if _page.get("front", false) else _running_head(frame)
	var bottom := size.y - EDGE
	var wide := size.x - 2 * EDGE
	var bands: Array = _page.bands
	var laid: Array = []
	for body: float in [1.24, 1.16, 1.08, 1.0]:
		_body = body
		laid = _measure_bands(bands, wide)
		overflow = laid.reduce(func(sum: float, band: Dictionary) -> float: return sum + band.height + 2 * SPACE, top - bottom)
		if overflow < -40:
			break
	var spare := maxf(-overflow, 0.0)
	var grow := 0.0
	for i: int in bands.size():
		grow += float(bands[i].get("grow", 1.0))
	var y := top
	for i: int in laid.size():
		var tall: float = laid[i].height + spare * float(bands[i].get("grow", 1.0)) / maxf(grow, 0.01)
		if i > 0:
			_rule(Vector2(EDGE, y - SPACE), Vector2(size.x - EDGE, y - SPACE), 2.0)
		var x := EDGE
		for number: int in (laid[i].cells as Array).size():
			var cell: Dictionary = laid[i].cells[number]
			if number > 0:
				_rule(Vector2(x - GUTTER / 2, y), Vector2(x - GUTTER / 2, y + tall), 1.0)
			_place(cell.pieces, Vector2(x, y), cell.width, tall)
			x += cell.width + GUTTER
		y += tall + 2 * SPACE


func _measure_bands(bands: Array, wide: float) -> Array:
	var laid: Array = []
	for band: Dictionary in bands:
		var total := 0.0
		for cell: Dictionary in band.cells:
			total += float(cell.w)
		var column := (wide + GUTTER) / total
		var cells: Array = []
		var tall := 0.0
		for cell: Dictionary in band.cells:
			var width := column * float(cell.w) - GUTTER
			var pieces := _measure(cell.blocks, width)
			var height := _height(pieces)
			cells.append({"width": width, "pieces": pieces, "height": height})
			tall = maxf(tall, height)
		laid.append({"cells": cells, "height": tall})
	return laid


func _masthead() -> float:
	var name_of: String = _reel.get("masthead", "The Manhattan Evening Ledger")
	var font := _font("masthead")
	var ears: Array = _page.get("ears", ["", ""])
	var room := size.x - 2 * EDGE - 420
	var points := int(200 * room / font.get_string_size(name_of, HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x)
	_line(name_of, font, points, Vector2(size.x / 2, 150), HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in 2:
		var x := EDGE + 4 if i == 0 else size.x - EDGE - 194
		var ear := _paragraph(String(ears[i]), _font(_faces[1]), 24, 180, HORIZONTAL_ALIGNMENT_CENTER)
		var tall := ear.get_size().y
		var at := Vector2(x + 5, 104 - tall / 2)
		_marks.append(func() -> void: ear.draw(get_canvas_item(), at, _ink))
		_frame_box(Rect2(x, at.y - 10, 190, tall + 20), 2.0)
	_rule(Vector2(EDGE, 188), Vector2(size.x - EDGE, 188), 4.0)
	var small := _font(_faces[1])
	_line(String(_page.get("volume", "")), small, 25, Vector2(EDGE, 218), HORIZONTAL_ALIGNMENT_LEFT)
	_line(String(_page.date), _font("serif_bold"), 27, Vector2(size.x / 2, 218), HORIZONTAL_ALIGNMENT_CENTER)
	_line(String(_page.get("price", "")), small, 25, Vector2(size.x - EDGE, 218), HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(Vector2(EDGE, 230), Vector2(size.x - EDGE, 230), 2.0)
	return 250.0


func _running_head(frame: int) -> float:
	var small := _font(_faces[1])
	var number := String(_page.get("number", str(frame)))
	_line(number, _font("serif_bold"), 36, Vector2(EDGE, 84), HORIZONTAL_ALIGNMENT_LEFT)
	_line("%s, %s" % [String(_reel.get("masthead", "The Manhattan Evening Ledger")).to_upper(), _page.date], small, 27, Vector2(size.x / 2, 82), HORIZONTAL_ALIGNMENT_CENTER)
	_line(String(_page.get("section", "")), _font("serif_bold"), 28, Vector2(size.x - EDGE, 82), HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(Vector2(EDGE, 98), Vector2(size.x - EDGE, 98), 4.0)
	_rule(Vector2(EDGE, 104), Vector2(size.x - EDGE, 104), 1.0)
	return 124.0


# Blocks

func _height(pieces: Array[Piece]) -> float:
	var total := 0.0
	for piece: Piece in pieces:
		total += piece.height
	return total + SPACE * maxi(pieces.size() - 1, 0)


func _place(pieces: Array[Piece], at: Vector2, width: float, tall: float) -> void:
	var spare := tall - _height(pieces)
	var stretch := 0.0
	for piece: Piece in pieces:
		stretch += piece.stretch
	var used := minf(spare, stretch)
	spare -= used
	while spare > 120 and not _fillers.is_empty():
		var filler := _filler(width)
		if filler.height + SPACE > spare:
			break
		pieces.append(filler)
		spare -= filler.height + SPACE
	var opening := pieces.slice(1).filter(func(piece: Piece) -> bool: return piece.opens).size()
	var between := minf(spare / maxi(opening, 1), 44.0)
	hole = maxf(hole, spare - between * opening)
	var y := at.y
	for i: int in pieces.size():
		var piece := pieces[i]
		if i > 0 and piece.opens:
			y += between
		var height := piece.height + (used * piece.stretch / stretch if stretch > 0 else 0.0)
		piece.draw.call(Vector2(at.x, y), height)
		if not piece.block.is_empty():
			printed.append([Rect2(at.x, y, width, height), piece.block])
		y += height + SPACE


func _filler(width: float) -> Piece:
	var words := String(_fillers[_next_filler % _fillers.size()])
	_next_filler += 1
	var inside := _measure([{"text": words}], width)
	var piece := Piece.new()
	piece.height = inside[0].height + 16
	piece.opens = true
	piece.draw = func(at: Vector2, _h: float) -> void:
		_rule(at + Vector2(width * 0.35, 2), at + Vector2(width * 0.65, 2), 2.0)
		inside[0].draw.call(at + Vector2(0, 16), inside[0].height)
	return piece


func _measure(blocks: Array, width: float) -> Array[Piece]:
	var result: Array[Piece] = []
	for block: Dictionary in blocks:
		var piece := _piece(block, width)
		piece.opens = block.has("head") or block.has("label") or block.has("box") or block.has("art")
		piece.block = block
		result.append(piece)
	return result


func _piece(block: Dictionary, width: float) -> Piece:
	var head := _font(_faces[0])
	var body := _font(_faces[1])
	if block.has("banner"):
		var words := String(block.banner)
		var wide := head.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
		var points := mini(int(100 * width / wide), int(block.get("points", 150)))
		var banner := _words(words, head, points, width, HORIZONTAL_ALIGNMENT_CENTER, 0.84)
		var inner := banner.draw
		banner.height += points * 0.04
		banner.draw = func(at: Vector2, h: float) -> void: inner.call(at + Vector2(0, points * 0.05), h)
		return banner
	if block.has("head"):
		return _words(block.head, _font(block.get("font", _faces[0])), block.get("points", 42), width, _way(block, HORIZONTAL_ALIGNMENT_CENTER if _boxed or _reel.get("era", "old") == "old" else HORIZONTAL_ALIGNMENT_LEFT), 0.9)
	if block.has("deck"):
		return _words(block.deck, body, block.get("points", 32), width, _way(block, HORIZONTAL_ALIGNMENT_CENTER), 0.94)
	if block.has("by"):
		return _words(String(block.by).to_upper(), body, 21, width, _way(block, HORIZONTAL_ALIGNMENT_CENTER), 1.0)
	if block.has("label"):
		var piece := _words(String(block.label).to_upper(), head, block.get("points", 28), width, HORIZONTAL_ALIGNMENT_CENTER, 1.0)
		var inner := piece.draw
		piece.height += 10
		piece.draw = func(at: Vector2, h: float) -> void:
			_rule(at, at + Vector2(width, 0), 3.0)
			inner.call(at + Vector2(0, 4), h)
			_rule(at + Vector2(0, h), at + Vector2(width, h), 1.0)
		return piece
	if block.has("text"):
		return _story(block.text, body, roundi(float(block.get("points", 28)) * _body), width, block.get("flow", 1), _way(block, HORIZONTAL_ALIGNMENT_FILL))
	if block.has("ads"):
		return _classified(block.ads, width, block.get("flow", 1), roundi(float(block.get("points", 25)) * _body))
	if block.has("table"):
		return _table(block.table, width, block.get("points", 24), block.get("bold", false))
	if block.has("stocks"):
		return _stocks(int(block.stocks), width)
	if block.has("box"):
		return _box(block, width)
	if block.has("art"):
		return _art(block, width)
	var piece := Piece.new()
	if block.has("rule"):
		piece.height = 8
		piece.draw = func(at: Vector2, _h: float) -> void: _rule(at + Vector2(0, 4), at + Vector2(width, 4), float(block.rule))
	else:
		piece.height = block.get("gap", 20)
		piece.draw = func(_at: Vector2, _h: float) -> void: pass
	return piece


func _way(block: Dictionary, normal: HorizontalAlignment) -> HorizontalAlignment:
	match String(block.get("align", "")):
		"left": return HORIZONTAL_ALIGNMENT_LEFT
		"center": return HORIZONTAL_ALIGNMENT_CENTER
		"right": return HORIZONTAL_ALIGNMENT_RIGHT
	return normal


## A headline or line that may wrap. `lead` squeezes its lines together.
func _words(words: String, font: Font, points: int, width: float, way: HorizontalAlignment, lead: float) -> Piece:
	var text := _paragraph(words, font, points, width, way)
	# A long word must shrink the line, not run into the next column.
	var widest := 0.0
	for word: String in words.replace("\n", " ").split(" "):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
	if widest > width:
		return _words(words, font, int(points * width / widest) - 1, width, way, lead)
	var step := font.get_height(points) * lead
	var piece := Piece.new()
	piece.height = step * text.get_line_count()
	var tint := _ink
	piece.draw = func(at: Vector2, _h: float) -> void:
		_marks.append(func() -> void:
			for i: int in text.get_line_count():
				text.draw_line(get_canvas_item(), at + Vector2(_shift(text, i, width, way), i * step - font.get_height(points) * (1.0 - lead) * 0.5), i, tint))
	return piece


## Paragraphs only line themselves up when drawn whole.
static func _shift(text: TextParagraph, line: int, width: float, way: HorizontalAlignment) -> float:
	var left := width - text.get_line_size(line).x
	return left / 2.0 if way == HORIZONTAL_ALIGNMENT_CENTER else left if way == HORIZONTAL_ALIGNMENT_RIGHT else 0.0


## Marks where long words may be split, between two consonants, for narrow columns.
static func _hyphenate(words: String) -> String:
	const VOWELS := "aeiouy"
	const TOGETHER := ["th", "sh", "ch", "ph", "wh", "ck", "gh", "bl", "br", "cl", "cr", "dr", "fl", "fr", "gl", "gr", "pl", "pr", "tr", "tw", "sc", "st", "sp", "sk", "wr"]
	var out := PackedStringArray()
	for word: String in words.split(" "):
		if word.length() < 7:
			out.append(word)
			continue
		var made := ""
		for i: int in word.length():
			if i >= 3 and i < word.length() - 3 and word[i] >= "a" and word[i] <= "z" and word[i - 1] >= "a" and word[i - 1] <= "z" \
					and not word[i] in VOWELS and not word[i - 1] in VOWELS and not word.substr(i - 1, 2) in TOGETHER \
					and word[i - 2] in VOWELS and word[i + 1] in VOWELS and not word.substr(i + 1).left(2) in ["ed", "in"] \
					and word.substr(i, 3).to_lower() == word.substr(i, 3):
				made += "\u00ad"
			made += word[i]
		out.append(made)
	return " ".join(out)


func _paragraph(words: String, font: Font, points: int, width: float, way: HorizontalAlignment) -> TextParagraph:
	var text := TextParagraph.new()
	text.width = width
	text.alignment = way
	text.justification_flags = JUSTIFY
	text.add_string(words, font, points)
	return text


## Body text, set in one or more columns with every paragraph indented.
func _story(words: String, font: Font, points: int, width: float, columns: int, way: HorizontalAlignment) -> Piece:
	var column := (width - GUTTER * (columns - 1)) / columns
	var lines: Array[Array] = []
	for part: String in words.split("\n"):
		var text := TextParagraph.new()
		text.width = column
		text.alignment = way
		text.justification_flags = JUSTIFY
		if way == HORIZONTAL_ALIGNMENT_FILL:
			text.add_object("indent", Vector2(points * 0.8, 2))
		text.add_string(_hyphenate(part) if way == HORIZONTAL_ALIGNMENT_FILL else part, font, points)
		for i: int in text.get_line_count():
			lines.append([text, i])
	return _lines(lines, font.get_height(points) * 0.99, column, columns, way)


func _lines(lines: Array[Array], step: float, column: float, columns: int, way := HORIZONTAL_ALIGNMENT_FILL) -> Piece:
	var each := ceili(float(lines.size()) / columns)
	var piece := Piece.new()
	var tint := _ink
	piece.height = each * step
	piece.draw = func(at: Vector2, h: float) -> void:
		for i: int in range(1, columns):
			var x := at.x + i * (column + GUTTER) - GUTTER / 2
			_rule(Vector2(x, at.y), Vector2(x, at.y + h), 1.0)
		_marks.append(func() -> void:
			for i: int in lines.size():
				var spot := at + Vector2((i / each) * (column + GUTTER) + _shift(lines[i][0], lines[i][1], column, way), (i % each) * step)
				(lines[i][0] as TextParagraph).draw_line(get_canvas_item(), spot, lines[i][1], tint))
	return piece


## Small ads. The words before the first full stop or colon are set bold.
func _classified(items: Array, width: float, columns: int, points: int) -> Piece:
	var column := (width - GUTTER * (columns - 1)) / columns
	var bold := _font("serif_bold")
	var plain := _font(_faces[1])
	var lines: Array[Array] = []
	for item: String in items:
		var text := TextParagraph.new()
		text.width = column
		text.alignment = HORIZONTAL_ALIGNMENT_FILL
		text.justification_flags = JUSTIFY
		var cut := -1
		for i: int in mini(item.length(), 40):
			if item[i] in ".,:":
				cut = i + 1
				break
		if cut > 0:
			text.add_string(item.left(cut), bold, points)
			text.add_string(_hyphenate(item.substr(cut)), plain, points)
		else:
			text.add_string(_hyphenate(item), plain, points)
		for i: int in text.get_line_count():
			lines.append([text, i])
		lines.append([TextParagraph.new(), -1]) # Half a line would be nicer; a hairline does it.
	lines.pop_back()
	var step := plain.get_height(points) * 0.97
	var each := ceili(float(lines.size()) / columns)
	var piece := Piece.new()
	var tint := _ink
	piece.height = each * step
	piece.draw = func(at: Vector2, h: float) -> void:
		for i: int in range(1, columns):
			var x := at.x + i * (column + GUTTER) - GUTTER / 2
			_rule(Vector2(x, at.y), Vector2(x, at.y + h), 1.0)
		_marks.append(func() -> void:
			for i: int in lines.size():
				var spot := at + Vector2((i / each) * (column + GUTTER), (i % each) * step)
				if lines[i][1] < 0:
					draw_line(spot + Vector2(column * 0.4, step * 0.55), spot + Vector2(column * 0.6, step * 0.55), tint, 1.5)
				else:
					(lines[i][0] as TextParagraph).draw_line(get_canvas_item(), spot, lines[i][1], tint))
	return piece


## Rows of cells: the first to the left, the rest to the right, with dots.
func _table(rows: Array, width: float, points: int, bold: bool) -> Piece:
	var font := _font("serif_bold" if bold else _faces[1])
	var step := points * 1.28
	var piece := Piece.new()
	var tint := _ink
	piece.height = rows.size() * step
	piece.stretch = rows.size() * points * 0.35
	piece.draw = func(at: Vector2, h: float) -> void:
		_marks.append(func() -> void:
			var gap := h / rows.size()
			for i: int in rows.size():
				var row: Array = rows[i]
				var y := at.y + gap * i + points
				draw_string(font, Vector2(at.x, y), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)
				var room := width * 0.62 if row.size() > 2 else 0.0
				var left := at.x + font.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
				for j: int in range(1, row.size()):
					var right := at.x + width - (row.size() - 1 - j) * room / (row.size() - 1)
					var wide := font.get_string_size(row[j], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
					if j == 1:
						var x := right - wide - 10
						while x > left + 8:
							draw_rect(Rect2(x, y - 2, 2, 2), tint)
							x -= 11
					draw_string(font, Vector2(right - wide, y), row[j], HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint))
	return piece


## A market table of companies nobody has heard of. The one that never moves is ours.
func _stocks(count: int, width: float) -> Piece:
	const FIRST := ["Amal", "Atl", "Bway", "Cent", "Cons", "Empr", "Fulton", "Genl", "Hud", "Intl", "Knick", "Linc", "Metro", "Natl", "Nor", "Pan", "Penin", "Queens", "Std", "Tri", "Un"]
	const LAST := ["Button", "Can", "Coal", "Cork", "Dredge", "Felt", "Ferry", "Gas", "Glass", "Ice", "Lard", "Lamp", "Paper", "Rope", "Salt", "Soap", "Starch", "Tin", "Tube", "Wire"]
	const PARTS := ["", "\u00bc", "\u00bd", "\u00be"]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(String(_page.date)) + count
	var rows: Array = [["Company", "High", "Low", "Last"]]
	for i: int in count:
		var low := dice.randi_range(8, 140)
		var high := low + dice.randi_range(1, 4)
		rows.append(["%s %s" % [FIRST[i * FIRST.size() / count], LAST[dice.randi() % LAST.size()]],
				str(high) + PARTS[dice.randi() % 4], str(low) + PARTS[dice.randi() % 4], str(dice.randi_range(low, high - 1)) + PARTS[dice.randi() % 4]])
	rows.append(["Vesper Mut", "26\u00bc", "26\u00bc", "26\u00bc"])
	return _table(rows, width, 23, false)


func _box(block: Dictionary, width: float) -> Piece:
	var dark: bool = block.get("dark", false)
	var pad := 18.0
	if dark:
		_ink = Color("efe9dc")
	_boxed = true
	var inside := _measure(block.box, width - 2 * pad)
	_boxed = false
	_ink = Color("171513")
	var border: String = block.get("border", "plain")
	var piece := Piece.new()
	piece.height = _height(inside) + 2 * pad
	for inner: Piece in inside:
		piece.stretch += inner.stretch
	piece.stretch += 60
	piece.draw = func(at: Vector2, h: float) -> void:
		var frame := Rect2(at, Vector2(width, h))
		if dark:
			_marks.append(func() -> void: draw_rect(frame, _ink))
		match border:
			"none":
				pass
			"double":
				_frame_box(frame, 5.0)
				_frame_box(frame.grow(-8), 1.5)
			"thick":
				_frame_box(frame, 9.0)
			"dots":
				_marks.append(func() -> void:
					var steps := Vector2i((frame.size / 13.0).round())
					for i: int in steps.x + 1:
						for y: float in [frame.position.y, frame.end.y]:
							draw_circle(Vector2(frame.position.x + frame.size.x * i / steps.x, y), 4, _ink)
					for i: int in steps.y + 1:
						for x: float in [frame.position.x, frame.end.x]:
							draw_circle(Vector2(x, frame.position.y + frame.size.y * i / steps.y), 4, _ink))
			_:
				_frame_box(frame, 3.0)
		_place(inside, at + Vector2(pad, pad), width - 2 * pad, h - 2 * pad)
	return piece


func _art(block: Dictionary, width: float) -> Piece:
	var caption: Piece = null
	if block.has("caption"):
		caption = _words(block.caption, _font(_faces[1]), 24, width, HORIZONTAL_ALIGNMENT_CENTER, 0.95)
	var under := caption.height + 6 if caption != null else 0.0
	var piece := Piece.new()
	piece.height = float(block.get("height", 300)) + under
	piece.stretch = float(block.get("height", 300)) * (0.0 if block.get("fixed", false) else 0.35)
	piece.draw = func(at: Vector2, h: float) -> void:
		var picture := Office80NewsArt.new(block)
		picture.position = at
		picture.size = Vector2(width, h - under)
		add_child(picture)
		if caption != null:
			caption.draw.call(at + Vector2(0, h - under + 6), caption.height)
	return piece


# Marks

func _rule(from: Vector2, to: Vector2, thick: float) -> void:
	_marks.append(func() -> void: draw_line(from, to, _ink, thick))


func _frame_box(frame: Rect2, thick: float) -> void:
	_marks.append(func() -> void: draw_rect(frame, _ink, false, thick))


func _line(words: String, font: Font, points: int, at: Vector2, way: HorizontalAlignment) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var x := at.x - (wide / 2 if way == HORIZONTAL_ALIGNMENT_CENTER else wide if way == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
	_marks.append(func() -> void: draw_string(font, Vector2(x, at.y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, _ink))


# Cards and plans

func _title_card() -> void:
	var lines: Array = _reel.get("card", [])
	var middle := size.x / 2
	_frame_box(Rect2(Vector2.ONE * 70, size - Vector2.ONE * 140), 8.0)
	_frame_box(Rect2(Vector2.ONE * 88, size - Vector2.ONE * 176), 2.0)
	var top := size.y * 0.16
	_line("LUMASCAN", _font("sign"), 130, Vector2(middle, top), HORIZONTAL_ALIGNMENT_CENTER)
	_line("PRESERVATION MICROFILM     35 MM     REDUCTION 18X", _font("sign_light"), 40, Vector2(middle, top + 70), HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in lines.size():
		var points := 74 if i == 0 else 52
		var wide := _font("serif_bold").get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		points = int(points * minf(1.0, (size.x - 260) / maxf(wide, 1.0)))
		_line(lines[i], _font("serif_bold" if i == 0 else "typed"), points, Vector2(middle, size.y * 0.36 + i * 84 + (30 if i > 0 else 0)), HORIZONTAL_ALIGNMENT_CENTER)
	_line("START", _font("bold"), 190, Vector2(middle, size.y * 0.72), HORIZONTAL_ALIGNMENT_CENTER)
	_target(Vector2(middle, size.y * 0.84), minf(size.x, size.y) * 0.11)


func _end_card() -> void:
	var middle := size / 2
	_frame_box(Rect2(Vector2.ONE * 70, size - Vector2.ONE * 140), 8.0)
	_line("END", _font("bold"), 330, Vector2(middle.x, middle.y - 60), HORIZONTAL_ALIGNMENT_CENTER)
	_line("OF REEL", _font("bold"), 170, Vector2(middle.x, middle.y + 110), HORIZONTAL_ALIGNMENT_CENTER)
	_line(String(_reel.get("last", "Please rewind.")), _font("typed"), 46, Vector2(middle.x, middle.y + 230), HORIZONTAL_ALIGNMENT_CENTER)
	_target(Vector2(middle.x, size.y * 0.85), minf(size.x, size.y) * 0.1)


## The line patterns a camera operator focused on.
func _target(at: Vector2, reach: float) -> void:
	_marks.append(func() -> void:
		for i: int in 24:
			if i % 2 == 0:
				var a := TAU * i / 24.0
				var b := TAU * (i + 1) / 24.0
				draw_colored_polygon(PackedVector2Array([at, at + Vector2(cos(a), sin(a)) * reach, at + Vector2(cos(b), sin(b)) * reach]), _ink)
		for side: float in [-1.0, 1.0]:
			var x := at.x + side * reach * 1.3
			for set_of: int in 4:
				var thick := 9.0 - set_of * 2.2
				for i: int in 4:
					var y := at.y - reach * 0.9 + set_of * reach * 0.46 + i * thick * 2
					draw_line(Vector2(x, y), Vector2(x + side * reach, y), _ink, thick))


func _plan_sheet() -> void:
	var sheet: Dictionary = _page.sheet
	_frame_box(Rect2(Vector2.ONE * 40, size - Vector2.ONE * 80), 7.0)
	var block := Rect2(size.x - 560, size.y - 330, 520, 290)
	var picture := Office80NewsArt.new({"art": sheet.art})
	picture.position = Vector2(60, 60)
	picture.size = Vector2(size.x - 640, size.y - 120)
	add_child(picture)
	_rule(Vector2(size.x - 560, 40), Vector2(size.x - 560, size.y - 40), 4.0)
	_frame_box(block, 4.0)
	var sign_font := _font("sign")
	var light := _font("sign_light")
	var left := block.position.x + 22
	_line("VESPER MUTUAL ASSURANCE CO.", sign_font, 40, Vector2(left, block.position.y + 52), HORIZONTAL_ALIGNMENT_LEFT)
	var title := _paragraph(sheet.title, sign_font, 34, 476, HORIZONTAL_ALIGNMENT_LEFT)
	_marks.append(func() -> void: title.draw(get_canvas_item(), Vector2(left, block.position.y + 72), _ink))
	_line("SCALE  " + String(sheet.scale), light, 28, Vector2(left, block.end.y - 58), HORIZONTAL_ALIGNMENT_LEFT)
	_line("DATE  " + String(sheet.date), light, 28, Vector2(left, block.end.y - 22), HORIZONTAL_ALIGNMENT_LEFT)
	_line(sheet.number, _font("bold"), 96, Vector2(block.end.x - 20, block.end.y - 22), HORIZONTAL_ALIGNMENT_RIGHT)
	var pieces := _measure(sheet.notes, 480)
	overflow = _height(pieces) - (block.position.y - 90)
	_place(pieces, Vector2(size.x - 540, 66), 480, _height(pieces))
