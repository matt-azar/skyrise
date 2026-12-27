extends FinaleSuite
## The poem as a book, and the stones that carry its first lines.


func reader() -> LibReader:
	return LibReader._open_now


func test_the_poem_is_whole() -> void:
	FinalePoem.register()
	var many := 0
	var canto := 0
	var book := LibPages.new(FinalePoem.ID)
	equal(book.chapters.size(), 100, "cantos in the book")
	for part: String in FinalePoem.PARTS:
		for number: int in range(1, FinalePoem.PARTS[part] + 1):
			var lines := FinalePoem.lines(part, number)
			many += lines.size()
			equal(FinalePoem.chapter(part, number), canto, "where %s %d is" % [part, number])
			var set_in: Array = "\n".join(book.paragraphs(canto).filter(func(text: String) -> bool: return not text.begins_with("* "))).replace("*", "").split("\n")
			equal(set_in.map(func(line: String) -> String: return line.strip_edges()), lines, "the words of %s %d in the book" % [part, number])
			check(book.paragraphs(canto).all(func(text: String) -> bool: return text.count("\n") >= 2), "tercets in %s %d" % [part, number])
			canto += 1
	equal(many, 14233, "lines of the poem")
	equal(FinalePoem.lines("paradiso", 33)[-1], "The Love which moves the sun and the other stars.", "the last line")


func test_the_pages_were_counted() -> void:
	FinalePoem.register()
	for size: int in LibPages.SIZES:
		var book := LibPages.new(FinalePoem.ID, size)
		equal(book._counts.size(), 100, "counts at size %d. Run tools/finale/poem_pages.gd" % size)
		for chapter: int in [0, 4, 59, 99]:
			equal(book.pages(chapter).size(), book.length(chapter), "pages of canto %d at size %d" % [chapter, size])
	var there := FinalePoem.place("inferno", 5, 142)
	var last := LibPages.new(FinalePoem.ID)
	check("falls" in last.text_on(last.page_of(there)), "the last line of a canto can be found")


func test_the_pages_of_a_stone_hold_the_whole_canto() -> void:
	for part: String in FinalePoem.PARTS:
		var form: Dictionary = FinaleCanto.FORMS[part]
		for number: int in range(1, FinalePoem.PARTS[part] + 1, 4):
			var all := FinalePoem.lines(part, number)
			var starts := FinaleCanto.pages_of(part, number, 9)
			var said := PackedStringArray()
			for i: int in starts.size():
				var count: int = (starts[i + 1] if i + 1 < starts.size() else all.size()) - starts[i]
				check(count > 1, "a line stands alone on a page of %s %d" % [part, number])
				var words := FinaleCantoWords.new()
				words.lay_out(part, number, count, form.size, form.head, starts[i])
				said.append(" ".join(words.rows.map(func(row: Dictionary) -> String: return row.text)))
				check((words.rows[-1].at as Vector2).y + words.points * 0.3 <= words.size.y, "page %d of %s %d runs over" % [i, part, number])
				words.free()
			equal(" ".join(said), " ".join(all), "the pages of %s %d" % [part, number])


func test_every_canto_fits_its_stone() -> void:
	for part: String in FinalePoem.PARTS:
		var form: Dictionary = FinaleCanto.FORMS[part]
		for number: int in range(1, FinalePoem.PARTS[part] + 1):
			var words := FinaleCantoWords.new()
			words.lay_out(part, number, 9, form.size, form.head)
			var said := " ".join(words.rows.map(func(row: Dictionary) -> String: return row.text))
			equal(said, " ".join(FinalePoem.lines(part, number).slice(0, 9)), "the words on %s %d" % [part, number])
			for row: Dictionary in words.rows:
				var end: Vector2 = row.at + Vector2(words._long(row.text), words.points * 0.3)
				check(row.at.x >= 0.0 and end.x <= words.size.x and end.y <= words.size.y, "%s %d runs over its edge" % [part, number])
			check(words.points >= FinaleCantoWords.SMALLEST * FinaleCantoWords.DOTS - 1.0, "%s %d is set too small" % [part, number])
			words.free()


func test_reading_the_stone_on_b11() -> void:
	await start_finale(-11)
	var stone := prop("canto_5") as FinaleCanto
	var read := stone.find_child("Read", true, false) as Interactable
	game.player.place(stone.to_global(Vector3(0, 0.05, 1.4)), stone.global_rotation.y, -0.3)
	await physics_frames(5)
	check(game.player.global_position.distance_to(stone.global_position) < 1.8, "there is room to stand before it")
	equal(game.player.target, read, "what the player looks at")
	read.use(game.player)
	equal(game.player.station, read, "what the player does")
	check(not LibReader.is_open(game), "no book opens where none lies")
	var last := stone.pages().size() - 1
	check(last > 5, "the canto has more pages")
	await press(&"left")
	equal(stone.page, 0, "nothing comes before the first page")
	for i: int in last + 2:
		await press(&"right")
	equal(stone.page, last, "the last page")
	await press(&"left")
	equal(stone.page, last - 1, "one page back")
	(read as PropStation).leave()
	equal(stone.page, 0, "the stone shows its first lines again")
	# A book opens where the reader stopped.
	FinalePoem.open(game.player, "inferno", 5)
	var opened := reader().spread
	check("Thus I descended out of the first circle" in reader().book.text_on(reader()._reading_page()) + reader().book.text_on(reader().spread + 1), "it opens at the canto")
	reader().close()
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the book to close")
	var again := FinalePoem.open(game.player)
	equal(again.spread, opened, "the pages where the reader stopped")
	again.close()
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the book to close again")
	var far := FinalePoem.open(game.player, "paradiso", 33, 145)
	equal(int(far.place().chapter), 99, "the last canto")
	far.close()
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the book to close at last")
	await end_finale()


func test_the_shared_sounds() -> void:
	for id: String in ["finale_slab", "finale_veil", "finale_lamp", "finale_lamp_out", "finale_mark", "loop_finale_inferno", "loop_finale_purgatorio", "loop_finale_paradiso"]:
		check(ResourceLoader.exists(Sounds.FOLDER + id + ".ogg"), "no sound called " + id)
	equal(Sounds.stream("finale_slab").get_length() > FinaleGate.SINKING, true, "the slab is heard until it rests")
