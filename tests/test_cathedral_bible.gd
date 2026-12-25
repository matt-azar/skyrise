extends CathedralSuite
## The great Bible on the eagle lectern.


func pages(size := 1) -> LibPages:
	CathedralBible.register()
	return LibPages.new(CathedralBible.ID, size)


func reader() -> CathedralBibleReader:
	return LibReader._open_now as CathedralBibleReader


func open_it() -> CathedralBibleLectern:
	var lectern := await enter("BibleBook") as CathedralBibleLectern
	await stand(lectern, Vector3(0, 0, 0.85))
	(lectern.get_node(^"Station") as ActivityStation).use(game.player)
	await wait_until(func() -> bool: return lectern.reader != null, 5.0, "the Bible to open")
	return lectern


func close_it(lectern: CathedralBibleLectern) -> void:
	reader().close()
	await wait_until(func() -> bool: return lectern.reader == null and game.player.station == null, 5.0, "the Bible to close")


func press_key(key: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.unicode = unicode
	event.pressed = true
	await get_tree().process_frame
	reader().handle(event)


func type(words: String) -> void:
	for letter: String in words:
		await press_key(OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))


func test_the_whole_bible_is_there() -> void:
	var bible := pages()
	equal(CathedralBible.books().size(), 66, "books")
	equal(bible.chapters.size(), 1189, "chapters")
	var verses := 0
	for book: Dictionary in CathedralBible.books():
		for i: int in (book.verses as Array).size():
			var chapter := int(book.first) + i
			if bible.chapters[chapter].title != CathedralBible.name_of(chapter) or not String(bible.chapters[chapter].title).ends_with(" %d" % (i + 1)):
				check(false, "chapter %d is called %s" % [chapter, bible.chapters[chapter].title])
			var number := 0
			for text: String in bible.paragraphs(chapter):
				if text[0].is_valid_int():
					number += 1
					if text.to_int() != number:
						check(false, "%s has verse %d where %d belongs" % [bible.chapters[chapter].title, text.to_int(), number])
			if number != int(book.verses[i]):
				check(false, "%s has %d verses" % [bible.chapters[chapter].title, number])
			verses += number
	equal(verses, 31102, "verses")
	equal(bible.entries.size(), 66, "lines of the contents")
	check(LibType.missing("¶’æ—אתק").is_empty(), "letters that can't be printed: " + LibType.missing("¶’æ—אתק"))


func test_page_counts_are_of_these_words() -> void:
	CathedralBible.register()
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CathedralBible.ENTRY.pages))
	equal(known.key, LibPages.key_of(CathedralBible.ID), "the key in bible_pages.json. Run tools/cathedral/bible_pages.gd")


func test_a_reference_is_understood() -> void:
	for line: Array in [["john 3:16", "John 3:16"], ["Jn 3.16", "John 3:16"], ["psalm 23", "Psalm 23"], ["ps23", "Psalm 23"], ["1 cor 13", "1 Corinthians 13"], ["I John 4:8", "1 John 4:8"], ["first kings 19:12", "1 Kings 19:12"],
			["song of songs 2", "Song of Solomon 2"], ["jude 5", "Jude 1:5"], ["isa", "Isaiah 1"], ["Rev 22 21", "Revelation 22:21"], ["phil 4:8", "Philippians 4:8"], ["philem", "Philemon 1"], ["gen 1:1", "Genesis 1:1"], ["john 3:16-18", "John 3:16"]]:
		equal(CathedralBible.parse(line[0]).get("says", ""), line[1], line[0])
	check(CathedralBible.parse("john 22").has("wrong"), "John has a chapter 22")
	check(CathedralBible.parse("john 3:99").has("wrong"), "John 3 has a verse 99")
	check(CathedralBible.parse("herman 3").has("wrong"), "there is a book called Herman")
	check(CathedralBible.parse("").is_empty(), "nothing means something")
	var bible := pages()
	var goal := CathedralBible.parse("john 3:16")
	var there := CathedralBible.place(bible, goal.chapter, goal.verse)
	check(String(bible.paragraphs(goal.chapter)[there.block]).begins_with("16 ¶ For God so loved the world"), "John 3:16 is something else")


func test_typing_a_reference_goes_there() -> void:
	var lectern := await open_it()
	await press_key(KEY_Q)
	check(reader().index.visible, "no pages to find a passage on")
	await type("john 3:16")
	await press_key(KEY_ENTER)
	reader()._finish_turn()
	check(not reader().index.visible, "still choosing")
	var text := reader().book.text_on(reader().spread) + reader().book.text_on(reader().spread + 1)
	check("16 ¶ For God so loved the world" in text, "opened at: " + text.left(80))
	check(not reader().asked.is_empty(), "the verse isn't marked")
	await close_it(lectern)


func test_books_and_chapters_are_chosen_and_turned() -> void:
	var lectern := await open_it()
	var bible := reader().book
	reader().go_to_passage(0)
	reader()._finish_turn()
	check("In the beginning God created" in bible.text_on(bible.start(0)), "Genesis doesn't begin")
	await press_key(KEY_Q)
	await press_key(KEY_ENTER) # Genesis, where the reader is
	equal(reader().index.chosen_book, 0, "the book chosen")
	await press_key(KEY_RIGHT)
	await press_key(KEY_ENTER)
	reader()._finish_turn()
	equal(bible.chapter_at(bible.page_of(reader().place())), 1, "the chapter chosen")
	reader().go_by_chapter(1)
	reader()._finish_turn()
	check(bible.start(2) in [reader().spread, reader().spread + 1], "the next chapter isn't open")
	reader().go_to_passage(1188)
	reader()._finish_turn()
	var last := bible.text_on(bible.last_page()) + bible.text_on(bible.last_page() - 1)
	check("The grace of our Lord Jesus Christ be with you all. Amen." in last, "the end is missing: " + last.right(100))
	reader().go_by_chapter(1) # Nothing is beyond it.
	reader().turn(1)
	reader()._finish_turn()
	await close_it(lectern)


func test_the_place_and_the_ribbons_are_kept() -> void:
	var lectern := await open_it()
	reader().go_to_passage(CathedralBible.parse("ruth 2").chapter)
	reader().use_ribbon("ruby")
	equal(reader().ribbon_says("ruby").get_slice(":", 0), "Ruth 2", "the ruby ribbon")
	reader().go_to_passage(CathedralBible.parse("isaiah 40").chapter)
	reader()._finish_turn()
	reader().use_ribbon("ruby")
	reader()._finish_turn()
	equal(CathedralBible.name_of(int(reader().place().chapter)), "Ruth 2", "where the ruby ribbon went")
	reader().go_to_passage(CathedralBible.parse("isaiah 40").chapter)
	await close_it(lectern)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(cathedral().capture()))
	cathedral().memory.erase("bible")
	Save.section(LibReader.AWAY).clear() # As the library does.
	cathedral().restore(saved)
	await open_it()
	equal(CathedralBible.name_of(int(reader().place().chapter)), "Isaiah 40", "the place after loading")
	equal(reader().ribbon_says("ruby").get_slice(":", 0), "Ruth 2", "the ruby ribbon after loading")
	await close_it(lectern)


func test_the_card_opens_a_lesson() -> void:
	var card := await enter("BibleCard")
	await stand(card, Vector3(0, -0.93, 0.75))
	var handles := card.find_children("*", "Interactable", true, false)
	equal(handles.size(), 8, "lessons")
	await use(handles[2] as Interactable, "the lesson for Christmas Eve")
	await wait_until(func() -> bool: return LibReader.is_open(game.player), 5.0, "the Bible to open")
	equal(CathedralBible.name_of(int(reader().place().chapter)), "Luke 2", "the lesson")
	reader().close()
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "the Bible to close")


func test_nothing_runs_off_a_page() -> void:
	for size: int in LibPages.SIZES:
		var bible := pages(size)
		for reference: String in ["gen 1", "num 7", "1 sam 1", "ps 3", "ps 117", "ps 119", "esther 8", "rom 16", "rev 22"]:
			var chapter := int(CathedralBible.parse(reference).chapter)
			var laid := bible.pages(chapter)
			equal(laid.size(), bible.length(chapter), "pages of " + reference)
			for page: Array in laid:
				for run: LibPages.Run in page:
					var foot := run.at.y + (run.to - run.from) * run.step
					if foot > LibPages.BOTTOM + run.step * 0.5 or run.at.x < -1.0:
						check(false, "%s runs to %d in size %d" % [reference, foot, size])
					for i: int in range(run.from, run.to):
						if run.words.get_line_width(i) > LibPages.WIDTH + 2.0:
							check(false, "%s has a line %d wide in size %d" % [reference, run.words.get_line_width(i), size])


# At real speed: it measures how long opening takes.
func test_it_opens_at_once() -> void:
	CathedralBible.register()
	LibPages._texts.erase(CathedralBible.ID)
	var from := Time.get_ticks_usec()
	CathedralBible.warm()
	var warmed := Time.get_ticks_usec()
	var bible := pages()
	bible.page_of(CathedralBible.place(bible, CathedralBible.parse("ps 119:105").chapter, 105))
	var opened := Time.get_ticks_usec()
	bible.runs(bible.start(int(CathedralBible.parse("rom 8").chapter)))
	print("Bible: %d ms to read, %d ms to open at the longest chapter, %d ms for another" % [(warmed - from) / 1000, (opened - warmed) / 1000, (Time.get_ticks_usec() - opened) / 1000])
	check(opened - warmed < 1000000, "it took %d ms to open" % ((opened - warmed) / 1000))
