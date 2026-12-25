class_name FinalePoem
## The poem, in Longfellow's words: as a book in the library's reader, and line by line.
##
##   FinalePoem.open(player, "inferno", 5)        Opens it at a canto.
##   FinalePoem.open(player, "inferno", 5, 31)    At a line of it.
##   FinalePoem.open(player)                      Where the reader stopped, or at the title.
##   FinalePoem.lines("inferno", 5)               The words of a canto, a line each.
##
## tools/finale/poem.py fetches the words, poem_book.py makes the book and poem_pages.gd
## counts its pages.

const ID := "divine_comedy"
const PARTS: Dictionary[String, int] = {"inferno": 34, "purgatorio": 33, "paradiso": 33} ## And how many cantos each has.
const WORDS := "res://data/finale/poem.json"
const ENTRY := {"id": ID, "title": "The Divine Comedy", "author": "Dante Alighieri", "year": 1867, "mark": "", "kind": "words", "cloth": "#3a1518", "size": [0.17, 0.243, 0.06],
	"file": "res://data/finale/poem_book.json.gz", "pages": "res://data/finale/poem_book_pages.json", "is_clean": true, "is_poem": true}

static var _poem: Dictionary = {}


## Tells the library's reader about this book. Do it before asking LibBooks or LibPages for it.
static func register() -> void:
	if not LibBooks.others.has(ID):
		var entry := ENTRY.duplicate()
		entry["draw_front"] = _draw_front
		LibBooks.others[ID] = entry


## Reads the book ahead, which takes a moment. This may run on any thread.
static func warm() -> void:
	register()
	LibPages.new(ID)
	LibType.soften("generations")


static func open(player: Player, part := "", canto := 1, line := 1) -> LibReader:
	register()
	if not part.is_empty():
		var there := place(part, canto, line)
		there["size"] = LibReader.ribbon(ID, player).get("size", LibReader._usual_size(player))
		LibReader._ribbons(player)[ID] = there
	return LibReader.open(player, ID)


## A place for LibPages.
static func place(part: String, canto: int, line := 1) -> Dictionary:
	var last := lines(part, canto).size() / 3 - 1 # The line that ends a canto stands with its last three.
	return {"chapter": chapter(part, canto), "block": clampi((line - 1) / 3, 0, last), "at": 0}


## The number of a canto, counted through the whole poem from 0.
static func chapter(part: String, canto: int) -> int:
	var before := 0
	for id: String in PARTS:
		if id == part:
			break
		before += PARTS[id]
	return before + clampi(canto, 1, PARTS[part]) - 1


static func lines(part: String, canto: int) -> Array:
	if _poem.is_empty():
		_poem = Building.read_json(WORDS)
	return _poem[part][canto - 1]


## "Canto V"
static func name_of(canto: int) -> String:
	return "Canto " + LibPages.roman(canto)


static func _draw_front(leaf: LibLeaf) -> void:
	var ink := leaf.book.ink
	match leaf.page:
		1:
			leaf.middle("THE", 420.0, "garamond", 44, ink, 10.0)
			leaf.middle("DIVINE COMEDY", 560.0, "garamond", 112, ink, 10.0)
			leaf.middle("of", 660.0, "garamond_italic", 44, ink)
			leaf.middle("DANTE ALIGHIERI", 750.0, "garamond", 62, ink, 8.0)
			leaf.rule(830.0, 260.0, ink)
			leaf.middle("Translated by", 930.0, "garamond_italic", 46, ink)
			leaf.middle("HENRY WADSWORTH LONGFELLOW", 1010.0, "garamond", 48, ink, 5.0)
			leaf.middle("1867", 1600.0, "garamond", 54, ink, 4.0)
		2:
			var foot := 820.0
			for id: String in PARTS:
				leaf.middle(id.to_upper(), foot, "garamond", 56, ink, 8.0)
				leaf.middle("%d cantos" % PARTS[id], foot + 62.0, "garamond_italic", 42, ink)
				foot += 200.0
