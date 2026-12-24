extends SceneTree
## Counts the pages of each chapter of the novel in every size of type, and writes
## data/moby_dick/pages.json. Run it after changing the words, the type or
## game/props/moby/library_pages.gd:
##
##   godot --headless --path . --script res://tools/moby/pages.gd


func _init() -> void:
	var pages: GDScript = load("res://game/props/moby/library_pages.gd")
	var lines := PackedStringArray()
	for size: int in (pages.get(&"SIZES") as Array).size():
		var book: RefCounted = pages.new(size)
		var counts: Array[int] = []
		var began := Time.get_ticks_msec()
		var longest := 0
		for chapter: int in pages.call(&"chapter_count"):
			var from := Time.get_ticks_msec()
			counts.append((book.call(&"pages", chapter) as Array).size())
			longest = maxi(longest, Time.get_ticks_msec() - from)
		lines.append(" \"%d\": %s" % [(pages.get(&"SIZES") as Array)[size], JSON.stringify(counts)])
		print("%d pages, set in %d ms, the longest chapter in %d ms" % [counts.reduce(func(a: int, b: int) -> int: return a + b, 0), Time.get_ticks_msec() - began, longest])
	var file := FileAccess.open("res://data/moby_dick/pages.json", FileAccess.WRITE)
	file.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	quit()
