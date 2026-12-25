class_name CathedralBible
## The great Bible: what it is called, where its chapters are, and what a reference such as
## "john 3:16" means. tools/cathedral/bible_text.py writes its words, and LibPages sets them.
##
## The place where the reader stopped and the three ribbons are in the cathedral's memory, under "bible".

const ID := "king_james"
const BOOKS := "res://data/cathedral/bible_books.json"
const ENTRY := {"id": ID, "title": "The Holy Bible", "author": "", "year": 1769, "mark": "", "kind": "words", "cloth": "#35201a", "size": [0.27, 0.386, 0.085],
	"file": "res://data/cathedral/bible.json.gz", "pages": "res://data/cathedral/bible_pages.json", "is_clean": true}
const RIBBONS: Dictionary[String, Color] = {"cobalt": Color("2f55b8"), "ruby": Color("9c2434"), "gold": Color("c79a45")}
const FIRST_PLACE := "Psalm 107" ## Where it lies open before anybody has read in it.
## Other ways to write a book's name, besides its first letters.
const ALSO: Dictionary[String, String] = {
	"gn": "Genesis", "lv": "Leviticus", "nm": "Numbers", "nb": "Numbers", "dt": "Deuteronomy", "jsh": "Joshua", "jdg": "Judges", "jg": "Judges", "rt": "Ruth",
	"1sm": "1 Samuel", "2sm": "2 Samuel", "1kgs": "1 Kings", "2kgs": "2 Kings", "1kg": "1 Kings", "2kg": "2 Kings", "1chr": "1 Chronicles", "2chr": "2 Chronicles",
	"jb": "Job", "ps": "Psalms", "pss": "Psalms", "prv": "Proverbs", "pr": "Proverbs", "qoheleth": "Ecclesiastes", "songofsongs": "Song of Solomon", "sos": "Song of Solomon", "sg": "Song of Solomon", "canticles": "Song of Solomon",
	"jr": "Jeremiah", "ezk": "Ezekiel", "dn": "Daniel", "jl": "Joel", "jon": "Jonah", "mc": "Micah", "hb": "Habakkuk", "zp": "Zephaniah", "hg": "Haggai", "zc": "Zechariah", "ml": "Malachi",
	"mt": "Matthew", "mk": "Mark", "mr": "Mark", "lk": "Luke", "jn": "John", "jhn": "John", "rm": "Romans", "phlm": "Philemon", "phm": "Philemon", "pm": "Philemon", "phil": "Philippians", "php": "Philippians",
	"1jn": "1 John", "2jn": "2 John", "3jn": "3 John", "1pt": "1 Peter", "2pt": "2 Peter", "1thes": "1 Thessalonians", "2thes": "2 Thessalonians", "1tm": "1 Timothy", "2tm": "2 Timothy",
	"jas": "James", "jm": "James", "jd": "Jude", "rv": "Revelation", "revelations": "Revelation", "apocalypse": "Revelation"}

static var _books: Array = []
static var _reference: RegEx


## Tells the library's reader about this book. Do it before asking LibBooks or LibPages for it.
static func register() -> void:
	if not LibBooks.others.has(ID):
		var entry := ENTRY.duplicate()
		entry["draw_front"] = CathedralBibleFront.draw
		LibBooks.others[ID] = entry


## Reads the words ahead, which takes a moment. This may run on any thread.
static func warm() -> void:
	register()
	books()
	LibPages.new(ID)
	LibType.soften("generations")


## All 66: {"name", "new", "first", "verses"}. "first" is the number of its first chapter,
## counted through the whole Bible from 0, and "verses" says how many each chapter has.
static func books() -> Array:
	if _books.is_empty():
		_books = JSON.parse_string(FileAccess.get_file_as_string(BOOKS))
	return _books


## Which book a chapter of the whole Bible is in.
static func book_of(chapter: int) -> int:
	var found := 0
	for i: int in books().size():
		if int(books()[i].first) <= chapter:
			found = i
	return found


## "John 3", from a chapter of the whole Bible.
static func name_of(chapter: int) -> String:
	if chapter < 0:
		return "The title page"
	var book: Dictionary = books()[book_of(chapter)]
	return "%s %d" % [_singular(book), chapter - int(book.first) + 1]


static func _singular(book: Dictionary) -> String:
	return "Psalm" if book.name == "Psalms" else String(book.name)


## The book that a name or its first letters mean, or -1.
static func find_book(name: String) -> int:
	var short := name.to_lower().replace(" ", "").replace(".", "")
	for number: Array in [["first", "1"], ["1st", "1"], ["second", "2"], ["2nd", "2"], ["third", "3"], ["3rd", "3"], ["iii", "3"], ["ii", "2"]]:
		if short.begins_with(number[0]):
			short = number[1] + short.trim_prefix(number[0])
	if short.begins_with("i") and not "isaiah".begins_with(short): # "I John"
		short = "1" + short.substr(1)
	if short.is_empty():
		return -1
	var meant := String(ALSO.get(short, "")).to_lower().replace(" ", "")
	for wanted: String in [meant, short]:
		if wanted.is_empty():
			continue
		for exact: bool in [true, false]:
			for i: int in books().size():
				var whole := String(books()[i].name).to_lower().replace(" ", "")
				if whole == wanted or not exact and whole.begins_with(wanted):
					return i
	return -1


## What was typed: {"chapter", "verse", "says"}, where chapter counts through the whole Bible and
## verse is 0 if none was given, or {"wrong"} with the reason. Empty if it is not yet a name.
static func parse(typed: String) -> Dictionary:
	if _reference == null:
		_reference = RegEx.create_from_string("^\\s*((?:[1-3]\\s*)?[A-Za-z][A-Za-z. ]*?)[. ]*(?:(\\d+)(?:\\s*[:., v]+\\s*(\\d+))?.*)?$")
	var found := _reference.search(typed)
	if found == null:
		return {}
	var at := find_book(found.get_string(1))
	if at < 0:
		return {"wrong": "There is no book of that name."} if typed.strip_edges().length() > 2 else {}
	var book: Dictionary = books()[at]
	var verses: Array = book.verses
	var chapter := maxi(found.get_string(2).to_int(), 1) if not found.get_string(2).is_empty() else 1
	var verse := found.get_string(3).to_int()
	if verses.size() == 1 and chapter > 1 and verse == 0: # "Jude 5"
		verse = chapter
		chapter = 1
	if chapter > verses.size():
		return {"wrong": "%s has %d chapter%s." % [book.name, verses.size(), "s" if verses.size() > 1 else ""]}
	if verse > int(verses[chapter - 1]):
		return {"wrong": "%s %d has %d verses." % [_singular(book), chapter, int(verses[chapter - 1])]}
	return {"chapter": int(book.first) + chapter - 1, "verse": verse, "says": "%s %d%s" % [_singular(book), chapter, ":%d" % verse if verse > 0 else ""]}


## A place for LibPages: the verse, or the top of the chapter.
static func place(pages: LibPages, chapter: int, verse := 0) -> Dictionary:
	var block := 0
	if verse > 0:
		var list := pages.paragraphs(chapter)
		for i: int in list.size():
			if String(list[i]).begins_with("%d " % verse):
				block = i
				break
	return {"chapter": chapter, "block": block, "at": 0}


## The number of the verse at a place, or 0 for a title.
static func verse_at(pages: LibPages, place_there: Dictionary) -> int:
	var chapter := int(place_there.get("chapter", -1))
	return String(pages.paragraphs(chapter)[int(place_there.block)]).to_int() if chapter >= 0 and String(pages.paragraphs(chapter)[int(place_there.block)])[0].is_valid_int() else 0


## What is kept: {"place", "ribbons": {"cobalt": place}}.
static func memory(from: Node) -> Dictionary:
	var here := Cathedral.of(from)
	return (here.memory if here != null else Save.section("cathedral_bible")).get_or_add("bible", {})


## Puts the reader's own ribbon where it was left. The library may have taken it along.
static func lay_place(from: Node) -> void:
	register()
	var place_kept: Dictionary = memory(from).get("place", {})
	if place_kept.is_empty():
		var first := parse(FIRST_PLACE)
		place_kept = {"chapter": first.chapter, "block": 0, "at": 0}
	LibReader._ribbons(from)[ID] = place_kept.duplicate()
