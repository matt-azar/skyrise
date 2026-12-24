class_name LibDeskCardFace
extends Control
## A catalog card: typewritten, with the mark top left, headings in red, a punched hole, and
## Mr. Pym's note in ink. Some were typed wrong, and he has put them right.

const DOTS := Vector2i(1250, 750)
const MARGIN := 224.0

var card: Dictionary = {}
var by := "author"


func _draw() -> void:
	LibDeskPaper.ground(self, Color("e6dbbd"), hash(card.get("sort", "blank")) % 9999)
	for y: float in [116.0, 178.0, 240.0, 302.0, 364.0, 426.0, 488.0, 550.0]:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.3, 0.45, 0.65, 0.16), 1.5)
	for x: float in [MARGIN - 14, MARGIN + 60]:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(LibDeskPaper.RED, 0.28), 1.5)
	var hole := Vector2(size.x / 2.0, size.y - 52)
	draw_circle(hole + Vector2(0, 2), 26, Color(0.35, 0.25, 0.12, 0.5))
	draw_circle(hole, 24, Color("2a2018"))
	if card.has("entry"):
		_book()
	elif card.has("see"):
		_reference()
	else: # Room has been left.
		LibDeskPaper.written(self, String(card.get("note", "")), Vector2(MARGIN + 80, 300), 800.0, 58, LibDeskPaper.INK, -0.012)


func _reference() -> void:
	var color := LibDeskPaper.RED if by == "subject" else LibDeskPaper.TYPE
	LibDeskPaper.typed(self, String(card.head), Vector2(MARGIN + 60, 110), 48, color)
	LibDeskPaper.typed(self, "See", Vector2(MARGIN + 130, 234), 48)
	LibDeskPaper.typed(self, String(card.see), Vector2(MARGIN + 60, 358), 48, color)


func _book() -> void:
	var book: Dictionary = card.entry
	var y := 110.0
	var parts := String(book.get("mark", "")).split(" ", false)
	for i: int in parts.size():
		LibDeskPaper.typed(self, parts[i], Vector2(44, y + i * 58), 48)
	const MOST := 32
	if by == "subject": # In red, above everything.
		for line: String in LibDeskPaper.wrapped(String(card.head).to_upper(), MOST).slice(0, 2):
			LibDeskPaper.typed(self, line, Vector2(MARGIN + 60, y), 48, LibDeskPaper.RED)
			y += 62
	elif by == "title":
		for line: String in LibDeskPaper.wrapped(String(book.title), MOST).slice(0, 2):
			LibDeskPaper.typed(self, line, Vector2(MARGIN + 60, y), 48)
			y += 62
	var author := String(book.get("author", ""))
	if not author.is_empty():
		LibDeskPaper.typed(self, author if author.length() < 36 else author.left(35) + ".", Vector2(MARGIN, y), 48)
		y += 62
	var seed_number := absi(hash(book.get("id", "")))
	var wrong := slip_in(String(book.title), seed_number)
	var lines := LibDeskPaper.wrapped(String(book.title), MOST).slice(0, 3)
	for line: String in lines:
		var at := line.find(wrong[0]) if not wrong[0].is_empty() else -1
		if at >= 0:
			var x := MARGIN + 60 + at * 28.8
			var typed := line.substr(0, at) + wrong[1] + line.substr(at + wrong[0].length())
			LibDeskPaper.typed(self, typed, Vector2(MARGIN + 60, y), 48)
			draw_line(Vector2(x - 4, y - 13), Vector2(x + wrong[0].length() * 28.8 + 4, y - 18), LibDeskPaper.INK, 4.0, true)
			LibDeskPaper.ink(self, wrong[0] + ".  Really.", Vector2(x + 6, y - 34), 46, LibDeskPaper.INK, -0.03)
			wrong = ["", ""]
		else:
			LibDeskPaper.typed(self, line, Vector2(MARGIN + 60, y), 48)
		y += 62
	var year := int(book.get("year", 0))
	LibDeskPaper.typed(self, ("%d.  " % year if year > 0 else ("[%d B.C.]  " % -year if year < 0 else "[n.d.]  ")) + ("Plates." if book.get("kind", "") == "plates" else "%d cm." % ceili(LibBooks.size(book).y * 100.0)), Vector2(MARGIN + 60, y), 42)
	y += 66
	var subjects: Array = book.get("subjects", [])
	if by == "author" and not subjects.is_empty(): # The tracings.
		var trace := ""
		for i: int in subjects.size():
			trace += "%d. %s.  " % [i + 1, subjects[i]]
		for line: String in LibDeskPaper.wrapped(trace, 46).slice(0, 2):
			LibDeskPaper.typed(self, line, Vector2(MARGIN, y), 34, Color(LibDeskPaper.TYPE, 0.8))
			y += 44
	var note := String(book.get("note", ""))
	if not note.is_empty():
		var points := 46
		var wide := size.x - MARGIN - 90
		var font := Lettering.font("hand")
		var room := size.y - y - 30 # Two lines beside the hole are fine: he writes around it.
		while points > 28 and font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, wide, points).y > room - 40:
			points -= 2
		LibDeskPaper.written(self, note, Vector2(MARGIN + 30, maxf(y + 16, 470)), wide, points, LibDeskPaper.INK, -0.006)


## For one book in six, a word of its title and how the typist had it. Else two empty strings.
static func slip_in(title: String, seed_number: int) -> PackedStringArray:
	if seed_number % 6 == 0:
		for word: String in title.split(" ", false):
			if word.length() >= 6 and word.is_valid_identifier():
				var at := 2 + seed_number / 6 % (word.length() - 4)
				if word[at] != word[at + 1]:
					return [word, word.substr(0, at) + word[at + 1] + word[at] + word.substr(at + 2)]
	return ["", ""]
