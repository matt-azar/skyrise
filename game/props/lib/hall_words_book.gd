class_name LibHallWords
## The dictionary's entries, from data/grand_library/hall_dictionary.json.gz, which
## tools/assets/lib_hall_dictionary.py packs from Webster's Unabridged of 1913.

const FILE := "res://data/grand_library/hall_dictionary.json.gz"

static var _words: Dictionary = {} # Word: [[as spoken and kind, origin, [meanings]], ...]
static var _order: PackedStringArray = []
static var _days: Array = []
static var _task := -1


## Starts reading them on another thread.
static func begin() -> void:
	if _task < 0 and _order.is_empty():
		_task = WorkerThreadPool.add_task(_read)


static func is_ready() -> bool:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		finish()
	return _task < 0 and not _order.is_empty()


## Waits until they are read.
static func finish() -> void:
	begin()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _read() -> void:
	var packed := FileAccess.get_file_as_bytes(FILE)
	var all: Dictionary = JSON.parse_string(packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	_words = all.words
	_days = all.days
	_order = PackedStringArray(_words.keys())


static func has(word: String) -> bool:
	return _words.has(word)


static func entries(word: String) -> Array:
	return _words.get(word, [])


static func count() -> int:
	return _order.size()


static func at(place: int) -> String:
	return _order[clampi(place, 0, _order.size() - 1)]


static func place_of(word: String) -> int:
	return mini(_order.bsearch(word.to_lower()), _order.size() - 1)


## The word itself, or the first after where it would stand.
static func nearest(word: String) -> String:
	return at(place_of(word))


static func beside(word: String, step: int) -> String:
	return at(place_of(word) + step)


static func of_today() -> String:
	var day := Time.get_date_dict_from_system()
	return String(_days[(int(day.year) * 372 + int(day.month) * 31 + int(day.day)) * 47 % _days.size()])


## The words an entry sends its reader to, as far as they are in the book.
static func see_also(word: String) -> Array[String]:
	var sent := RegEx.create_from_string("(?:[Ss]ee|Cf\\.|Same as|called also|also called|equivalent to|opposed to) ([A-Za-z][a-z'-]+)")
	var found: Array[String] = []
	for entry: Array in entries(word):
		for text: String in [String(entry[1])] + (entry[2] as Array):
			for hit: RegExMatch in sent.search_all(text):
				var other := hit.get_string(1).to_lower()
				if other != word and _words.has(other) and other not in found and other.length() > 2 and other not in ["the", "under", "above", "below", "note"]:
					found.append(other)
	return found.slice(0, 5)
