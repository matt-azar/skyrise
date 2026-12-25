extends SceneTree
## Counts the pages of each canto in every size of type, which lets the book open at once.
## Run it after tools/finale/poem_book.py, or after raising LibPages.VERSION:
##
##   godot --headless --path . --script res://tools/finale/poem_pages.gd


func _initialize() -> void:
	# Loaded late, as a script on the command line is read before the autoloads are there.
	var poem: GDScript = load("res://game/finale/finale_poem.gd")
	var setter: GDScript = load("res://game/props/lib/core_pages.gd")
	poem.call(&"register")
	var id: String = poem.get_script_constant_map().ID
	var counts: Array = []
	for size: int in int(setter.get_script_constant_map().SIZES):
		counts.append((setter.new(id, size) as RefCounted).call(&"count"))
	var file := FileAccess.open(poem.get_script_constant_map().ENTRY.pages, FileAccess.WRITE)
	file.store_string(JSON.stringify({"key": setter.call(&"key_of", id), "counts": counts, "pictures": {}}) + "\n")
	file.close()
	var many: Array = []
	for list: Array in counts:
		many.append(list.reduce(func(sum: int, pieces: Array) -> int: return sum + pieces.reduce(func(part: int, piece: Array) -> int: return part + int(piece[1]), 0), 0))
	print("%d, %d and %d pages" % many)
	quit()
