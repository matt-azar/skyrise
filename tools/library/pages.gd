extends SceneTree
## Counts the pages of each chapter of the library's books in every size of type, and
## measures their pictures. Writes data/grand_library/pages.json, which lets a book open
## at once. Run it after adding or changing books, or raising LibPages.VERSION:
##
##   godot --headless --path . --script res://tools/library/pages.gd [-- ID...]
##
## Only books that changed are counted again, or the ones named. The game counts a book
## that is missing here when it is opened, which can take some seconds.

const OUT := "res://data/grand_library/pages.json"


func _initialize() -> void:
	# Loaded late, as a script on the command line is read before the autoloads are there.
	var books: GDScript = load("res://game/props/lib/core_books.gd")
	var setter: GDScript = load("res://game/props/lib/core_pages.gd")
	var known: Dictionary = {}
	if FileAccess.file_exists(OUT):
		known = JSON.parse_string(FileAccess.get_file_as_string(OUT))
	var named := OS.get_cmdline_user_args()
	var out: Dictionary = {}
	var began := Time.get_ticks_msec()
	for id: String in books.call(&"all"):
		var key: String = setter.call(&"key_of", id)
		if (known.get(id, {}) as Dictionary).get("key", "") == key and id not in named:
			out[id] = known[id]
			continue
		var from := Time.get_ticks_msec()
		var counts: Array = []
		var pictures: Dictionary = {}
		for size: int in int(setter.get(&"SIZES")):
			var book: RefCounted = setter.new(id, size)
			counts.append(book.call(&"count"))
			pictures = book.call(&"shapes")
		out[id] = {"key": key, "counts": counts, "pictures": pictures}
		print("%s: %d pages, set three times in %d ms" % [id, (counts[1] as Array).reduce(func(sum: int, pieces: Array) -> int: return sum + int(pieces.reduce(func(a: int, b: Array) -> int: return a + int(b[1]), 0)), 0), Time.get_ticks_msec() - from])
	var ids := out.keys()
	ids.sort()
	var lines := PackedStringArray()
	for id: String in ids:
		lines.append("\"%s\": %s" % [id, JSON.stringify(_whole(out[id]))])
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	file.close()
	print("%d books in %d s" % [ids.size(), (Time.get_ticks_msec() - began) / 1000])
	quit()


## Numbers read from JSON are written without a fraction again.
static func _whole(what: Variant) -> Variant:
	if what is float:
		return int(what)
	if what is Array:
		return (what as Array).map(_whole)
	if what is Dictionary:
		var out: Dictionary = {}
		for key: String in what:
			out[key] = _whole(what[key])
		return out
	return what
