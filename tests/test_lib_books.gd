extends TestSuite
## The library's real books: their catalog, their words and their pictures.

const LETTERS := "ABCDEFGH"
const FIELDS: Array[String] = ["id", "title", "author", "year", "mark", "case", "kind", "cloth", "size", "subjects", "note", "source"]
## Which bookcases hold which class, from the table in docs/grand_library.md.
const CASES := {
	"A": ["hall_west_1", "hall_west_2", "hall_west_3"],
	"B": ["hall_east_1", "hall_east_2", "hall_east_3"],
	"C": ["hall_gallery_west", "hall_gallery_east"],
	"D": ["stacks_low_1", "stacks_low_2", "stacks_low_3", "stacks_low_4"],
	"E": ["stacks_high_1", "stacks_high_2", "stacks_high_3", "stacks_high_4"],
	"F": ["children_case_1", "children_case_2"],
	"G": ["maps_case_1"],
	"H": ["rare_case_1", "rare_case_2"],
}
## What a careless copy of a web page leaves behind.
const LEFT_OVER := "(?i)</?[a-z][^<>\\n]*>|&[a-z]+;|&#\\d+;|\\[(illustration|transcriber|sidenote|footnote|pg|page)\\b|project gutenberg|^produced by|[\\x{E000}-\\x{F8FF}\\x{FFFD}\\x{00AD}]"


func test_every_book_has_a_full_entry() -> void:
	var marks: Dictionary = {}
	var ids: Dictionary = {}
	var classes: Dictionary = {}
	var list: Array = (JSON.parse_string(FileAccess.get_file_as_string(LibBooks.CATALOG)) as Dictionary).books
	check(list.size() >= 100, "only %d books" % list.size())
	for book: Dictionary in list:
		var id: String = book.get("id", "?")
		for field: String in FIELDS:
			check(book.has(field) and str(book[field]) != "", "%s has no %s" % [id, field])
		check(not ids.has(id), "two books are called " + id)
		check(not marks.has(book.mark), "%s and %s have one mark" % [id, marks.get(book.mark, "")])
		ids[id] = true
		marks[book.mark] = id
		var letter := String(book.mark).left(1)
		classes[letter] = int(classes.get(letter, 0)) + 1
		check(RegEx.create_from_string("^[A-H] \\d+$").search(book.mark) != null, "%s has the mark %s" % [id, book.mark])
		check(String(book.case) in CASES.get(letter, []), "%s, class %s, is in %s" % [id, letter, book.case])
		check(int(book.year) < 1931, "%s is from %d" % [id, int(book.year)])
		check((book.size as Array).size() == 3, id + " has no size")
		check(Color.html_is_valid(book.cloth), id + " has no color")
		check(not (book.subjects as Array).is_empty(), id + " has no subjects")
		check(String(book.source).begins_with("https://"), id + " has no source")
	for letter: String in LETTERS.split(""):
		check(int(classes.get(letter, 0)) >= 10, "class %s has %d books" % [letter, int(classes.get(letter, 0))])


func test_every_text_opens_and_is_clean() -> void:
	var left_over := RegEx.create_from_string(LEFT_OVER)
	for id: String in LibBooks.all():
		var book: Dictionary = LibBooks.all()[id]
		if book.kind != "words":
			continue
		var text := LibBooks.text(id)
		check(not text.is_empty(), id + " doesn't open")
		if text.is_empty():
			continue
		check((text.front as Array).size() >= 3, id + " has no title page")
		check(int(book.get("words", 0)) > 0, id + " has no count of words")
		check(not (text.chapters as Array).is_empty(), id + " has no chapters")
		for chapter: Dictionary in text.chapters:
			var title: String = chapter.title
			var paragraphs: Array = chapter.paragraphs
			check(title.strip_edges() != "" and title.length() <= 110 and "\n" not in title, "%s has the title '%s'" % [id, title])
			check(not paragraphs.is_empty(), "%s: %s is empty" % [id, title])
			for paragraph: String in paragraphs:
				if paragraph.begins_with("!["):
					var file := paragraph.substr(2).get_slice("](", 0)
					check(paragraph.ends_with(")") and ResourceLoader.exists(LibBooks.PLATES % id + file), "%s has no picture %s" % [id, file])
					continue
				if paragraph.strip_edges() == "":
					check(false, "%s: %s has an empty paragraph" % [id, title])
				var found := left_over.search(paragraph)
				if found != null:
					check(false, "%s: %s has '%s' left in it" % [id, title, found.get_string()])
		await get_tree().process_frame


func test_every_plate_is_there() -> void:
	for id: String in LibBooks.all():
		var book: Dictionary = LibBooks.all()[id]
		if book.kind != "plates":
			continue
		var plates: Array = book.get("plates", [])
		check(plates.size() >= 12 and plates.size() <= 40, "%s has %d plates" % [id, plates.size()])
		for plate: Dictionary in plates:
			check(String(plate.caption) != "", "%s: %s has no caption" % [id, plate.file])
			check(ResourceLoader.exists(LibBooks.PLATES % id + String(plate.file)), "%s has no %s" % [id, plate.file])
