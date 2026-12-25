class_name LibHallDictionaryPage
extends Control
## Two pages of the dictionary, four columns wide, starting at one word and running on
## through the ones after it.

const PAPER := Color("e6dcc2")
const INK := Color("231c15")
const FADED := Color("6b5b45")
const BLUE := Color("22355c")
const MARGIN := Vector2(58, 104)
const GUTTER := 64.0
const GAP := 30.0
const BOTTOM := 118.0
const BIG := 35
const BODY := 25
const SMALL := 21

## Where the numbers lead.
var also: Array[String] = []

var _word := ""
var _today := false


func show_word(word: String, today: bool) -> void:
	_word = word
	_today = today
	also = LibHallWords.see_also(word)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for i: int in 26: # The shadow of the fold
		var deep := 0.16 * (1.0 - i / 26.0)
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(size.x / 2.0 + side * i * 3.0 - 1.5, 0, 3.0, size.y), Color(0.25, 0.17, 0.08, deep))
	var wide := (size.x / 2.0 - MARGIN.x - GUTTER - GAP) / 2.0
	var starts: Array[float] = [MARGIN.x, MARGIN.x + wide + GAP, size.x / 2.0 + GUTTER, size.x / 2.0 + GUTTER + wide + GAP]
	for x: float in [starts[1] - GAP / 2.0, starts[3] - GAP / 2.0]:
		draw_line(Vector2(x, MARGIN.y), Vector2(x, size.y - BOTTOM), FADED, 1.5)
	if _word.is_empty(): # Nobody is near enough to read it.
		for x: float in starts:
			for row: int in 32:
				draw_rect(Rect2(x, MARGIN.y + 14.0 + row * 31.0, wide * (0.6 if row % 7 == 6 else 1.0), 9.0), Color(0.3, 0.25, 0.18, 0.45))
		return
	var column := 0
	var y := MARGIN.y
	var place := LibHallWords.place_of(_word)
	var last := _word
	while column < 4 and place < LibHallWords.count():
		var word := LibHallWords.at(place)
		for piece: TextParagraph in _set_entry(word, wide, place == LibHallWords.place_of(_word)):
			for i: int in piece.get_line_count():
				var tall := piece.get_line_size(i).y + piece.line_spacing
				if y + tall > size.y - BOTTOM:
					column += 1
					y = MARGIN.y
					if column > 3:
						break
				last = word
				piece.draw_line(get_canvas_item(), Vector2(starts[column], y), i, piece.get_meta(&"ink"))
				y += tall
			if column > 3:
				break
			y += float(piece.get_meta(&"after"))
		place += 1
	_line(_word.to_upper(), Vector2(MARGIN.x, 66), "serif_bold", 34, BLUE)
	var end := last.to_upper()
	_line(end, Vector2(size.x - MARGIN.x - _long(end, "serif_bold", 34), 66), "serif_bold", 34, BLUE)
	for x: float in [MARGIN.x, size.x / 2.0 + GUTTER]:
		draw_line(Vector2(x, 82), Vector2(x + size.x / 2.0 - MARGIN.x - GUTTER, 82), BLUE, 2.5)
	if _today:
		_line("The word of the day", Vector2(size.x / 2.0 + GUTTER, 66), "serif_italic", 30, FADED)
	if not also.is_empty():
		var words := PackedStringArray()
		for i: int in also.size():
			words.append("[%d] %s" % [i + 1, also[i]])
		_line("See also   " + "     ".join(words), Vector2(MARGIN.x, size.y - 56), "serif_italic", 32, BLUE)


func _line(text: String, at: Vector2, font: String, points: int, ink: Color) -> void:
	draw_string(Lettering.font(font), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


func _long(text: String, font: String, points: int) -> float:
	return Lettering.font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x


## An entry as paragraphs, each with its ink and the space after it.
func _set_entry(word: String, wide: float, first: bool) -> Array[TextParagraph]:
	var made: Array[TextParagraph] = []
	for entry: Array in LibHallWords.entries(word):
		var spoken := String(entry[0])
		var cut := spoken.find(",")
		var head := _paragraph(wide, INK if not first else BLUE, 3.0)
		head.add_string(spoken if cut < 0 else spoken.left(cut), Lettering.font("serif_bold"), BIG if first else BODY + 2)
		if cut >= 0:
			head.add_string(spoken.substr(cut), Lettering.font("serif_italic"), BODY)
		made.append(head)
		if not String(entry[1]).is_empty():
			var origin := _paragraph(wide, FADED, 3.0)
			origin.add_string("[" + String(entry[1]) + "]", Lettering.font("serif"), SMALL)
			made.append(origin)
		for meaning: String in entry[2]:
			var lines := meaning.split("\n")
			var body := _paragraph(wide, INK, 4.0)
			body.add_string(lines[0], Lettering.font("serif"), BODY)
			made.append(body)
			if lines.size() > 1:
				var quoted := _paragraph(wide, FADED, 5.0)
				quoted.add_string(lines[1], Lettering.font("serif_italic"), SMALL + 1)
				made.append(quoted)
		made[-1].set_meta(&"after", 15.0)
	return made


func _paragraph(wide: float, ink: Color, after: float) -> TextParagraph:
	var paragraph := TextParagraph.new()
	paragraph.width = wide
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.line_spacing = 1.0
	paragraph.set_meta(&"ink", ink)
	paragraph.set_meta(&"after", after)
	return paragraph
