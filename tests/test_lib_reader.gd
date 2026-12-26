extends LibSuite
## The open book before the reader's eyes, for every book in the library.

const TEST := "test_reader"


## A book of our own with everything in it that a page can hold, so that these tests
## don't depend on the catalog.
func add_test_book(id := TEST, kind := "words") -> void:
	var prose := "The keeper went round the reading room and put out every lamp but one, which she said was wanted. "
	var chapters: Array = []
	for i: int in 6:
		var list: Array = []
		for k: int in 12:
			list.append("“" + prose.repeat(3) + "It was _extraordinarily_ quiet—number %d.”" % k)
		list.insert(3, "O lamp,\n  O _lamp\n  that_ burns\nfor nobody at all,")
		list.insert(4, "*A note about the lamp.")
		list.insert(6, "* * *")
		list.insert(8, "Oil\t2 pints\nWicks\t14")
		chapters.append({"title": "CHAPTER %s. The Lamp, Part %d" % [LibPages.roman(i + 1), i + 1], "paragraphs": list})
	LibBooks.all()[id] = {"id": id, "title": "The Lamp", "author": "Pym, A.", "year": 1911, "mark": "A 999", "case": "", "kind": kind, "cloth": "#22355c", "size": [0.14, 0.21, 0.04], "subjects": [], "note": "", "source": ""}
	LibPages._texts[id] = {"entry": LibBooks.all()[id], "front": ["THE LAMP", "A Tale", "by P. Pym", "NEW YORK", "1911"], "chapters": chapters}


func clean_up() -> void:
	LibBooks.all().erase(TEST)
	LibPages._texts.erase(TEST)
	await super()


func bare(text: String) -> String:
	for mark: String in ["_", " ", "\n", "\t"]:
		text = text.replace(mark, "")
	return text


func landed(reader: LibReader, what: String) -> void:
	await wait_until(func() -> bool: return not reader.is_turning(), 2.0, what)


func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


func test_lib_reader_hyphens() -> void:
	for word: String in ["hyphen-ation", "inter-rup-tion", "lamp", "as-so-ciate", "Extra-or-di-nary"]:
		equal(LibType.part(word.replace("-", "")).replace(LibType.SOFT_HYPHEN, "-") if word != "as-so-ciate" else LibType.soften("associate").replace(LibType.SOFT_HYPHEN, "-"), word, "parts of a word")
	equal(LibType.missing("Ænæas said: “Ἰλιάς, ☿ and ♄, שלום — 3⅓′.”"), "", "letters no face has")


func test_lib_reader_titles() -> void:
	for one: Array in [["Chapter II. The Pool of Tears", "CHAPTER II.", "The Pool of Tears"], ["ACT I. SCENE II. A room.", "ACT I. SCENE II.", "A room"], ["Epilogue", "", "Epilogue"], ["Book the First. Recalled to Life. Chapter I. The Period", "BOOK THE FIRST. RECALLED TO LIFE. CHAPTER I.", "The Period"],
			["IV. Time Travelling", "IV.", "Time Travelling"], ["CHAPTER XII", "CHAPTER XII.", ""], ["I", "", "I"], ["No Name", "", "No Name"], ["Part of the Tale", "", "Part of the Tale"]]:
		var parts := LibPages.split_title(one[0])
		equal([parts[0], parts[1]], [one[1], one[2]], "the title " + one[0])


func test_lib_reader_every_word_is_set() -> void:
	add_test_book()
	for size: int in LibPages.SIZES:
		var book := LibPages.new(TEST, size)
		for chapter: int in book.chapters.size():
			var found := ""
			for page: int in book.length(chapter):
				found += bare(book.text_on(book.start(chapter) + page))
			equal(found, bare("".join(PackedStringArray(book.paragraphs(chapter)))), "the words of chapter %d in size %d" % [chapter, size])
		equal(book.page_count() % 2, 0, "an odd number of pages")
		equal(book.first_page() % 2, 1, "the words begin on the right")
	var small := LibPages.new(TEST, 0)
	var large := LibPages.new(TEST, 2)
	for page: int in range(small.first_page(), small.last_page()):
		check(absi(small.page_of(large.place_of(large.page_of(small.place_of(page)))) - page) <= 1, "page %d comes back as another" % page)
	await clean_up()


func test_lib_reader_from_the_hand() -> void:
	await start_on_floor()
	add_test_book()
	var player := game.player
	Hands.of(player).take(LibVolume.make(TEST, game))
	await settle()
	await press(&"use_held")
	check(LibReader.is_open(player), "F did not open the book")
	var reader := LibReader._open_now
	equal(reader.book.size, 1, "the size of type, which the same key must not change")
	equal(reader.spread, 0, "the page a new ribbon marks")
	await key(KEY_D)
	await landed(reader, "the page to turn")
	equal(reader.spread, 2, "pages after turning one")
	await key(KEY_Q)
	await landed(reader, "the contents")
	check(reader.shows_contents(), "no contents")
	reader._choose(3)
	await key(KEY_E)
	await landed(reader, "the chapter")
	equal(reader.spread, reader.book.start(3) / 2 * 2, "the page of the chosen chapter")
	await click(get_viewport().get_visible_rect().size * Vector2(0.75, 0.5))
	await landed(reader, "the mouse")
	equal(reader.spread, reader.book.start(3) / 2 * 2 + 2, "pages after a click")
	var words := reader.book.text_on(reader.spread).left(12)
	await key(KEY_F)
	equal(reader.book.size, 2, "the larger type")
	check(words in reader.book.text_on(reader.spread) + reader.book.text_on(reader.spread + 1), "the place was lost as the type grew")
	var walked := player.global_position
	await press(&"leave")
	await settle()
	check(player.station == null and not LibReader.is_open(player), "the book would not close")
	check(not get_viewport().disable_3d, "the room is still dark")
	check(walked.distance_to(player.global_position) < 0.05, "turning pages moved the player")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(library().capture()))
	library().restore(kept)
	equal(int(LibReader.ribbon(TEST, player).chapter), 3, "the chapter the ribbon keeps")
	equal(String(library().memory.last_read.id), TEST, "the last book read")
	check(not library().has_stamp("reading"), "stamped for looking in the contents")
	reader = LibReader.open(player, TEST)
	await settle()
	equal(reader.book.size, 2, "the size of type kept")
	check(words in reader.book.text_on(reader.spread) + reader.book.text_on(reader.spread + 1), "the ribbon lost the place")
	await key(KEY_END)
	await landed(reader, "the end")
	check(not reader._is_finished, "stamped for jumping to the end")
	await key(KEY_HOME)
	await landed(reader, "the front")
	while reader.spread < reader.book.last_page() / 2 * 2:
		reader.turn(1)
		reader._finish_turn()
	reader.close()
	await settle()
	check(library().has_stamp("reading"), "no stamp for reading to the end")
	check(player.station == null, "still reading")


func start_on_floor() -> void:
	await start_on(28)
	await stand_on(0, 0.0, 4.3)
	await settle()


func test_lib_reader_over_another_station_and_away() -> void:
	await start_on_floor()
	add_test_book()
	var player := game.player
	var prop := Prop.new()
	game.floors.floor_root.add_child(prop)
	prop.global_position = player.global_position + Vector3(0, 0, 1)
	var station := prop.station("Sit", "a hint", Vector3.ONE * 0.2, Vector3.UP, Vector3(0, 1.5, 0), Vector3(0, 1, 1))
	station.use(player)
	var heard: Array[bool] = []
	var reader := LibReader.open(player, TEST)
	reader.closed.connect(func() -> void: heard.append(player.station == station))
	await settle()
	check(player.station != station, "the lectern still has the keys")
	await press(&"leave")
	await settle()
	equal(heard, [true] as Array[bool], "closing gave the keys back before it said so")
	equal(station.player, player, "the lectern lost its reader")
	station.leave()
	check(player.station == null, "stuck at the lectern")
	# The floor goes while a book is open on something there.
	station.use(player)
	reader = LibReader.open(player, TEST)
	reader.turn(1)
	await game.floors.load_floor(1)
	await settle()
	if LibReader.is_open(player):
		await press(&"leave")
		await settle()
	check(player.station == null and not get_viewport().disable_3d, "stuck in a book after its floor went")
	# Read elsewhere, the ribbon comes home.
	reader = LibReader.open(player, TEST)
	await settle()
	reader.go_to_chapter(4)
	reader.close()
	var left := reader.place()
	await game.floors.load_floor(28)
	await settle()
	check(int(left.chapter) >= 3, "it opened at %s" % left)
	equal(LibReader.ribbon(TEST, player).block, left.block, "the ribbon of a book read elsewhere")
	equal(library().memory.ribbons[TEST].chapter, left.chapter, "the ribbon in the library's memory")


## A key held to turn pages must not move a picture that isn't there.
func test_lib_reader_zoom_rests() -> void:
	await start_on_floor()
	add_test_book()
	var reader := LibReader.open(game.player, TEST)
	await settle()
	check(not reader._zoom.is_processing(), "the large picture is at work with none to show")
	Input.action_press(&"right")
	for i: int in 5:
		await get_tree().process_frame
	Input.action_release(&"right")
	await landed(reader, "the page")
	reader._zoom.look(PlaceholderTexture2D.new(), "")
	check(reader._zoom.is_processing(), "a picture that can't be moved")
	reader._zoom.leave()
	check(not reader._zoom.is_processing(), "still at work after the picture went")
	reader.close()


# At real speed: the pages are set on another thread.
func test_lib_reader_open_book() -> void:
	await start_on_floor()
	add_test_book()
	var lying := LibOpenBook.new()
	lying.book = TEST
	lying.high = 1.0
	lying.chapter = 2
	game.floors.floor_root.add_child(lying)
	lying.global_position = Vector3(0, Building.elevation(28), 3.6) # Between the elevator and the desk.
	await stand_on(0, 0.0, 4.3)
	await wait_until(lying.is_drawn, 3.0, "its pages")
	equal(lying._leaves[0].page, lying._leaves[0].book.start(2) / 2 * 2, "the page it lies open at")
	await use(lying._station, "the open book")
	await wait_until(func() -> bool: return lying.reader != null, 3.0, "the book to open")
	lying.reader.go_to_chapter(5)
	await landed(lying.reader, "the chapter")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 2.0, "the lectern to let go")
	await settle()
	await wait_until(lying.is_drawn, 3.0, "its pages after reading")
	equal(lying._leaves[0].page, lying._leaves[0].book.start(5) / 2 * 2, "the page after reading")
	lying.show_book(TEST, {"chapter": 1, "block": 0, "at": 0})
	await wait_until(lying.is_drawn, 3.0, "the pages of that place")
	equal(lying._leaves[0].page, lying._leaves[0].book.start(1) / 2 * 2, "a place of its own")
	lying.show_book("")
	check(not lying.visible, "a book that isn't there")


func test_lib_reader_every_book() -> void:
	LibPages._compile()
	var dice := RandomNumberGenerator.new()
	dice.seed = 29
	for id: String in LibBooks.all():
		var known: Dictionary = LibPages._known_of(id)
		equal(known.get("key", ""), LibPages.key_of(id), id + " is not counted. Run tools/library/pages.gd")
		var size := dice.randi() % LibPages.SIZES
		var from := Time.get_ticks_msec()
		var book := LibPages.new(id, size)
		book.runs(book.last_page())
		var took := Time.get_ticks_msec() - from
		if took > 400:
			print("%s took %d ms to open" % [id, took])
		var chosen := [0, book.chapters.size() - 1, dice.randi() % book.chapters.size(), dice.randi() % book.chapters.size()]
		for i: int in chosen.size():
			if chosen.find(chosen[i]) == i:
				check_chapter(book, chosen[i])
		LibPictures.let_go()
		await get_tree().process_frame


func check_chapter(book: LibPages, chapter: int) -> void:
	var where := "%s, chapter %d, size %d" % [book.id, chapter, book.size]
	var wanted := ""
	for text: String in book.paragraphs(chapter):
		equal(LibType.missing(text), "", "letters no face has in " + where)
		if LibPages.is_picture(text):
			check(ResourceLoader.exists(book.picture_path(text)), "no picture %s in %s" % [book.picture_path(text), where])
			wanted += bare(LibPages.caption(text))
		elif LibPages._ornament.search(text) != null:
			wanted += "***"
		else:
			wanted += bare(text)
	var laid := book.pages(chapter)
	equal(laid.size(), book.length(chapter), "pages of " + where)
	var letters := 0
	for page: Array in laid:
		var foot := 0.0
		for run: LibPages.Run in page:
			if not run.picture.is_empty():
				check(run.area.position.x >= -30.0 and run.area.end.x <= LibPages.WIDTH + 30.0 and run.area.end.y <= LibPages.BOTTOM + 60.0 and run.area.size.y > 20.0, "a picture off the page in %s: %s" % [where, run.area])
				check(run.area.position.y > foot - 2.0, "a picture on top of words in " + where)
				foot = run.area.end.y
				continue
			for line: int in range(run.from, run.to):
				check(run.at.x + run.words.get_line_width(line) <= LibPages.WIDTH + 40.0, "too wide in %s: %s" % [where, LibPages.set_text(run).left(60)])
			if run.lines == 0:
				check(run.at.y >= foot - 40.0, "words on top of others in %s: %s" % [where, LibPages.set_text(run).left(60)])
				foot = run.at.y + run.step * (run.to - run.from)
			check(run.at.y + run.step * (run.to - run.from) <= LibPages.BOTTOM + 70.0, "words off the foot of the page in %s: %s" % [where, LibPages.set_text(run).left(60)])
			if run.block >= 0:
				letters += bare(LibType.plain(LibPages.set_text(run))).length() if run.from == 0 else 0
				letters += run.initial.length() if run.from == 0 else 0
	check(absi(letters - wanted.length()) <= 2, "%s has %d letters, not %d" % [where, letters, wanted.length()])
