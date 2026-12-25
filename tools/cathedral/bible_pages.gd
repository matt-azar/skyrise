extends SceneTree
## Counts the pages of each chapter of the great Bible in every size of type, which lets it open
## at once. Run it after tools/cathedral/bible_text.py, or after raising LibPages.VERSION:
##
##   godot --headless --path . --script res://tools/cathedral/bible_pages.gd


func _initialize() -> void:
	write()
	quit()


static func write() -> void:
	# Loaded late, as a script on the command line is read before the autoloads are there.
	var bible: GDScript = load("res://game/props/cathedral/bible_book.gd")
	var setter: GDScript = load("res://game/props/lib/core_pages.gd")
	bible.call(&"register")
	var id: String = bible.get_script_constant_map().ID
	var began := Time.get_ticks_msec()
	var counts: Array = []
	for size: int in int(setter.get_script_constant_map().SIZES):
		counts.append((setter.new(id, size) as RefCounted).call(&"count"))
	var file := FileAccess.open(bible.get_script_constant_map().ENTRY.pages, FileAccess.WRITE)
	file.store_string(JSON.stringify({"key": setter.call(&"key_of", id), "counts": counts, "pictures": {}}) + "\n")
	file.close()
	var many: Array = []
	for list: Array in counts:
		var pages := 0
		for pieces: Array in list:
			for piece: Array in pieces: # [first paragraph, pages]
				pages += int(piece[1])
		many.append(pages)
	print("%d, %d and %d pages, set in %d s" % (many + [(Time.get_ticks_msec() - began) / 1000]))
