class_name LibBooks
## The library's real books, from data/grand_library/catalog.json, and the ones
## the player bound. An entry is a Dictionary; docs/grand_library.md describes it.

const CATALOG := "res://data/grand_library/catalog.json"
const TEXTS := "res://data/grand_library/books/%s.json.gz"
const PLATES := "res://art/grand_library/plates/%s/"
const OWN := "own_" ## Ids of the player's books start with this. They live in Lanthorn.memory.own_books.

## Books that belong to other floors, by id. Such an entry also has "file", where its words are, and "pages", where
## its page counts are. "is_clean" says its words need no tidying, and "draw_front" draws the pages LibFront would.
## "is_poem" is for one long poem: an older face, little space between its stanzas and no "The End".
static var others: Dictionary[String, Dictionary] = {}
static var _entries: Dictionary = {} # id: entry, in the order of the marks.


## Every printed book by id, in the order of their marks.
static func all() -> Dictionary:
	if _entries.is_empty():
		var list: Array = (JSON.parse_string(FileAccess.get_file_as_string(CATALOG)) as Dictionary).books
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return is_before(a.mark, b.mark))
		for book: Dictionary in list:
			_entries[String(book.id)] = book
	return _entries


## "C 9" comes before "C 14", and after every B.
static func is_before(a: String, b: String) -> bool:
	return a.naturalnocasecmp_to(b) < 0


## The entry of a printed book or, given a node in the library, one of the player's.
## Empty if there is no such book.
static func entry(id: String, from: Node = null) -> Dictionary:
	if others.has(id):
		return others[id]
	if id.begins_with(OWN):
		return own(from).get(id, {})
	return all().get(id, {})


## The books the player has bound, by id: {"id", "title", "author", "year", "mark", "case",
## "kind": "words", "cloth", "size", "subjects", "note", "text": {"front", "chapters"}}.
static func own(from: Node) -> Dictionary:
	var library := Lanthorn.of(from) if from != null else null
	return library.memory.get("own_books", {}) if library != null else {}


## What belongs in a bookcase, in the order it stands there.
static func in_case(id: String, from: Node = null) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for book: Dictionary in all().values() + own(from).values():
		if book.case == id:
			found.append(book)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return is_before(a.mark, b.mark))
	return found


## The words of a book: {"front": [...], "chapters": [{"title", "paragraphs"}]}.
static func text(id: String, from: Node = null) -> Dictionary:
	if id.begins_with(OWN):
		return entry(id, from).get("text", {})
	var packed := FileAccess.get_file_as_bytes(file_of(id))
	if packed.is_empty():
		return {}
	return JSON.parse_string(packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())


## Where the words of a printed book are.
static func file_of(id: String) -> String:
	return others[id].file if others.has(id) else TEXTS % id


static func cloth(book: Dictionary) -> Color:
	return Color(String(book.get("cloth", "#5a2a1f")))


## Width of the page, height, and thickness, in meters.
static func size(book: Dictionary) -> Vector3:
	var list: Array = book.get("size", [0.14, 0.21, 0.035])
	return Vector3(list[0], list[1], list[2])


## "H. G. Wells" from "Wells, H. G."
static func author(book: Dictionary) -> String:
	var name: String = book.get("author", "")
	return (name.get_slice(", ", 1) + " " + name.get_slice(", ", 0)).strip_edges() if ", " in name else name
