extends MobySuite
## The Sub-Sub-Librarian's library and stacks.


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


func pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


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


func prompted(prop: Node, words: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(words):
			return thing as Interactable
	check(false, "nothing to use called " + words)
	return null


func bare(text: String) -> String:
	for mark: String in ["_", " ", "\n", "\t"]:
		text = text.replace(mark, "")
	return text


func test_moby_library_every_word_is_set() -> void:
	for size: int in MobyLibraryPages.SIZES.size():
		var book := MobyLibraryPages.new(size)
		var words := 0
		for chapter: int in MobyLibraryPages.chapter_count():
			var found := ""
			equal(book.pages(chapter).size(), book.length(chapter), "pages of chapter %d at size %d. Run tools/moby/pages.gd" % [chapter, size])
			for page: int in book.pages(chapter).size():
				found += bare(book.text_on(book.start(chapter) + page))
			var wanted := bare("".join(PackedStringArray(MobyLibraryPages.paragraphs(chapter))))
			words += wanted.length()
			if found != wanted:
				var i := 0
				while i < mini(found.length(), wanted.length()) and found[i] == wanted[i]:
					i += 1
				check(false, "size %d, %s: set %d letters of %d, from “%s” not “%s”" % [size, MobyLibraryPages.title(chapter), found.length(), wanted.length(), found.substr(i, 30), wanted.substr(i, 30)])
			if chapter % 20 == 0:
				await get_tree().process_frame
		check(words > 900000, "only %d letters in the whole book" % words)


func test_moby_library_places_survive_a_change_of_type() -> void:
	var small := MobyLibraryPages.new(0)
	var large := MobyLibraryPages.new(2)
	for page: int in range(small.first_page(), small.page_count() - 1, 61):
		var there := large.page_of(small.place_of(page))
		check(absi(small.page_of(large.place_of(there)) - page) <= 1, "page %d comes back as another" % page)
	equal(large.chapter_at(large.start(42)), 42, "the chapter that starts on its first page")


func test_moby_library_reading() -> void:
	var lectern := await enter("LibraryLectern", 1) as MobyLibraryBook
	var station := lectern.find_children("*", "PropStation", true, false)[0] as PropStation
	await stand(lectern, Vector3(0, 0, 0.85))
	await use(station, "the novel")
	await wait_until(func() -> bool: return lectern.reader != null, 3.0, "the book to open")
	var reader := lectern.reader
	equal(reader.spread, 0, "the page a new ribbon marks")
	await key(KEY_D)
	await wait_until(func() -> bool: return not reader.is_turning(), 2.0, "the page to turn")
	equal(reader.spread, 2, "pages after turning one with the keyboard")
	await key(KEY_Q)
	await wait_until(func() -> bool: return not reader.is_turning(), 2.0, "the contents")
	check(reader.shows_contents(), "no contents")
	reader._choose(33)
	await key(KEY_E)
	await wait_until(func() -> bool: return not reader.is_turning(), 2.0, "the chapter")
	equal(reader.book.chapter_at(reader.book.start(33)), 33, "chapter")
	equal(reader.spread, reader.book.start(33) / 2 * 2, "the page of the chosen chapter")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await wait_until(func() -> bool: return not reader.is_turning(), 2.0, "the pad")
	equal(reader.spread, reader.book.start(33) / 2 * 2 + 2, "pages after turning one with the pad")
	var room := get_viewport().get_visible_rect().size
	await click(room * Vector2(0.75, 0.5))
	await wait_until(func() -> bool: return not reader.is_turning(), 2.0, "the mouse")
	equal(reader.spread, reader.book.start(33) / 2 * 2 + 4, "pages after turning one with the mouse")
	var words := reader.book.text_on(reader.spread).left(40)
	await key(KEY_F)
	equal(reader.book.size, 2, "the larger type")
	check(words.left(12) in reader.book.text_on(reader.spread) + reader.book.text_on(reader.spread + 1), "the place was lost as the type grew")
	await press(&"leave")
	check(game.player.station == null, "the book would not close")
	check(not get_viewport().disable_3d, "the room is still dark")
	var kept := lectern.ribbon().duplicate()
	equal(int(kept.chapter), 33, "the chapter the ribbon keeps")
	# The other copy opens at the same page, and so does this one after a ride.
	var novel := await enter("LibraryNovel", 1) as MobyLibraryBook
	equal(novel.ribbon(), kept, "the ribbon of the copy by the armchair")
	await game.floors.load_floor(1)
	await game.floors.load_floor(54)
	await physics_frames(3)
	lectern = game.floors.floor_root.get_node("Generated/Props/LibraryLectern") as MobyLibraryBook
	equal(int(lectern.ribbon().chapter), 33, "the ribbon after a visit elsewhere")
	equal(int(lectern.ribbon().size), 2, "the size of type after a visit elsewhere")


func test_moby_library_book_by_the_armchair() -> void:
	var chair := await enter("LibraryArmchair", 1)
	var seat := chair.find_children("*", "Seat", true, false)[0] as Seat
	seat.use(game.player)
	check(game.player.seat == seat, "cannot sit in the armchair")
	await get_tree().create_timer(0.6).timeout
	var novel := await enter("LibraryNovel", 1) as MobyLibraryBook
	var station := novel.find_children("*", "PropStation", true, false)[0] as PropStation
	var way := station.global_position - seat.eye()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	for i: int in 4:
		await get_tree().process_frame
	await physics_frames(3)
	equal(game.player.target, station, "looking at the novel from the armchair")
	await press(&"interact")
	check(game.player.station == station, "the book is out of reach of the chair")
	await press(&"leave")
	game.player.stand()


func test_moby_library_titles_fit_their_spines() -> void:
	var shelf := await enter("LibraryCetology")
	var sizes: Array[Vector3] = shelf.VOLUMES
	for whale: int in shelf.LAST:
		for on: int in sizes.size():
			var book := shelf._loose(whale, on) as Node3D
			var words := book.find_children("*", "Label3D", false, false)[0] as Label3D
			var size := words.get_aabb().size
			# The box around a line of capitals is taller than the letters.
			check(size.y <= sizes[on].x * 1.15 and size.x <= sizes[on].y,
					"%s is %s on a spine of %s" % [words.text, size, sizes[on]])
			book.free()


func test_moby_library_cetology() -> void:
	var cabinet := await enter("LibraryCetology", 1) as MobyLibraryCetology
	var station := cabinet.find_children("*", "PropStation", true, false)[0] as PropStation
	await stand(cabinet, Vector3(0, 0, 1.3))
	await use(station, "the cabinet")
	await key(KEY_W)
	equal(cabinet.shelf, 1, "shelf after moving up one")
	await key(KEY_SPACE)
	equal(cabinet.placed.size(), 0, "sperm whales among the octavos")
	# The cabinet counts real time while the book comes back out.
	await wait_until(func() -> bool: return Time.get_ticks_msec() / 1000.0 >= cabinet._busy, 90.0, "the cabinet to be ready again")
	await key(KEY_S)
	await key(KEY_SPACE)
	equal(cabinet.placed, [0] as Array[int], "whales after shelving the first")
	var kept: Variant = JSON.parse_string(JSON.stringify(cabinet.capture()))
	cabinet.restore(kept)
	equal(cabinet.placed, [0] as Array[int], "whales after a save")
	for i: int in range(1, 14):
		cabinet.current = i
		check(cabinet.put(int(MobyLibraryShapes.words().whales[i].book)), "whale %d has no place" % i)
	equal(cabinet.current, MobyLibraryCetology.LAST, "the volume left over")
	check(not cabinet.is_done, "done without the last volume")
	for on: int in 3:
		check(not cabinet.put(on), "the last volume stayed on a shelf")
	check(cabinet.is_done, "not done")
	await wait_until(func() -> bool: return ship().has_logged("cetology"), 5.0, "the log")
	await press(&"leave")


func test_moby_library_words_are_the_novels() -> void:
	var all := ""
	for chapter: int in MobyLibraryPages.chapter_count():
		all += " ".join(PackedStringArray(MobyLibraryPages.paragraphs(chapter))) + " "
	all = all.replace("_", "").replace("\n", " ").replace("  ", " ")
	var words := MobyLibraryShapes.words()
	var quoted: Array[String] = [words.unfinished, words.copestone, words.globe, words.unpainted, words.usher, words.scale_verdict]
	for whale: Dictionary in words.whales:
		quoted.append_array(Array(String(whale.clue).split(" … ", false)).filter(func(part: String) -> bool: return "———" not in part))
	for head: Array in (words.heads.sperm as Array) + (words.heads.right as Array):
		quoted.append(head[1])
	for theory: Array in words.jonah:
		quoted.append(theory[1])
	for more: String in (words.chart as Array) + (words.sherry as Array):
		quoted.append(more)
	for quote: String in quoted:
		check(quote.trim_prefix("… ").trim_suffix(".") in all, "not in the novel: " + quote)
	equal(MobyLibraryExtracts.cards().size(), 79, "extracts")
	for card: String in MobyLibraryExtracts.cards():
		check(card.replace("_", "").replace("\n", " ").replace("  ", " ") in all, "not in the novel: " + card.left(60))
	equal((words.lexicons as Array).size(), 13, "tongues")


func test_moby_library_extracts() -> void:
	var catalog := await enter("LibraryExtracts", 1) as MobyLibraryExtracts
	await stand(catalog, Vector3(0, 0, 1.0))
	var station := catalog.find_children("*", "PropStation", true, false)[0] as PropStation
	await use(prompted(catalog, "Open HAMLET"), "a drawer")
	check(game.player.station == station, "the drawer did not open")
	equal(catalog.card, 15, "the first card of the fourth drawer")
	await key(KEY_D)
	equal(catalog.card, 16, "the next card")
	await key(KEY_S)
	equal(catalog.card, 20, "the next drawer")
	await press(&"leave")
	for card: int in MobyLibraryExtracts.COLUMNS * MobyLibraryExtracts.ROWS * MobyLibraryExtracts.EACH:
		catalog.card = card
		catalog._show_card()
		if card % 8 == 0 or card in [10, 30, 45, 60]:
			await get_tree().process_frame
			check(catalog._words.get_content_height() <= catalog._words.size.y + 4.0, "card %d overflows" % card)


func test_moby_library_listening() -> void:
	var horn := await enter("LibraryHorn", 1) as MobyLibraryHorn
	await stand(horn, Vector3(0, 0, 1.0))
	var station := horn.find_children("*", "PropStation", true, false)[0] as PropStation
	await use(station, "the horn")
	check(horn.is_playing(1), "nothing to hear")
	await key(KEY_D)
	equal(horn.heard, 2, "whale after one turn")
	await press(&"leave")
	await wait_until(func() -> bool: return not horn.is_playing(2), 3.0, "quiet")


func test_moby_library_lexicons() -> void:
	var shelf := await enter("LibraryLexicons", 1) as MobyLibraryLexicons
	await stand(shelf, Vector3(0.6, 0, 0.9))
	var book := prompted(shelf, "Dust the lexicon")
	book.use(game.player)
	equal(shelf.dusted.size(), 0, "lexicons dusted by hand")
	await use(prompted(shelf, "Take the handkerchief"), "the handkerchief")
	check(Hands.has(shelf, MobyLibraryLexicons.CLOTH), "no handkerchief")
	for i: int in 13:
		shelf._touch(i, game.player)
	equal(shelf.dusted.size(), 13, "lexicons dusted")
	prompted(shelf, "Hang up").use(game.player)
	check(Hands.carried(shelf) == null, "still holding the handkerchief")
	for i: int in 13:
		check(not MobyLibraryLexicons.word(i).is_empty() and not MobyLibraryLexicons.tongue(i).contains("_"), "no word for the whale in %d" % i)


func test_moby_library_ladder_and_sherry() -> void:
	var bottle := await enter("LibrarySherry", 1)
	var glasses := await enter("LibraryGlasses", 1)
	var ladder := await enter("LibraryLadder", 1)
	await stand(ladder, Vector3(1.2, 0, 1.0))
	prompted(bottle, "Take the bottle").use(game.player)
	check(not Hands.has(bottle, "pale_sherry"), "the bottle is in reach of the floor")
	var climb := prompted(ladder, "Climb the ladder") as PropStation
	climb.use(game.player)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return ladder.get(&"_climbed") > 1.3, 5.0, "climbing")
	Input.action_release(&"forward")
	await physics_frames(3)
	prompted(bottle, "Take the bottle").use(game.player)
	await press(&"leave")
	await physics_frames(3)
	check(Hands.has(bottle, "pale_sherry"), "the bottle is out of reach of the ladder")
	prompted(glasses, "Look at").use(game.player)
	check(glasses.get(&"is_theirs_full"), "no sherry for the Sub-Sub")
	prompted(glasses, "Drink").use(game.player)
	check(not glasses.get(&"is_yours_full") and glasses.get(&"is_theirs_full"), "drank the wrong glass")
	await stand_on(1, 0.0, -7.0)
	glasses.call(&"_look_away")
	check(not glasses.get(&"is_theirs_full"), "nobody drank the other")


func test_moby_library_white_book_moves_unseen() -> void:
	var white := await enter("LibraryWhite", 1) as MobyLibraryWhite
	var row := await enter("LibraryRow5", 1)
	await stand_on(1, 0.0, -7.0) # In the other room.
	var before := white.space
	check(white.wander(), "it stays though nobody looks")
	check(white.space != before, "it did not move")
	white.space = 9
	white._place()
	await stand_on(1, -13.72, -3.85)
	await look_at_point(white.to_global(MobyLibraryWhite.place_of(9).origin + Vector3(0, 0.15, 0)))
	check(absf(white.to_global(MobyLibraryWhite.place_of(9).origin).z - row.global_position.z) < 0.5, "its place is not on the shelf")
	check(not white.wander(), "it moved while watched")
	await use(prompted(white, "Take it down"), "the white book")
	check(white._opened.visible, "it did not open")
	await wait_until(func() -> bool: return not white._opened.visible, 5.0, "it to close")


func test_moby_library_things_to_handle() -> void:
	var tray := await enter("LibraryHandling", 1)
	prompted(tray, "Work the jaw").use(game.player)
	prompted(tray, "Run a thumb").use(game.player)
	prompted(tray, "Pick up the tooth").use(game.player)
	check(Hands.has(tray, "whale_tooth"), "no tooth")
	prompted(tray, "Put the tooth back").use(game.player)
	check(Hands.carried(tray) == null, "the tooth stuck")
	var jonah := await enter("LibraryJonah", 1) as MobyLibraryJonah
	for i: int in 7:
		jonah.turn()
		await get_tree().create_timer(1.2).timeout
	equal(jonah.shown, 0, "account after seven turns")
	prompted(jonah, "Put in a penny").use(game.player)
	await wait_until(func() -> bool: return jonah.shown == 2, 12.0, "the penny to work it twice")
	prompted(jonah, "Turn the crank").use(game.player)
	var clock := await enter("LibraryClock", 1)
	prompted(clock, "Wind").use(game.player)
	check(clock.call(&"is_going"), "the clock does not go")
	var shelf := await enter("LibraryCase", 1) as MobyLibraryShelf
	check(shelf.book_count() > 1000, "only %d books" % shelf.book_count())
	prompted(shelf, "Look along").use(game.player)
	check(not Captions.showing(shelf).is_empty(), "the shelf says nothing")
	for lamp: String in ["LibraryLamp", "LibraryDeskLamp"]:
		var light := await enter(lamp, 1)
		prompted(light, "Turn the lamp").use(game.player)
		check(not light.get(&"is_lit"), lamp + " stays lit")
	for name: String in ["LibraryGlobe", "LibraryChart", "LibraryPrintTurner"]:
		var station := (await enter(name, 1)).find_children("*", "PropStation", true, false)[0] as PropStation
		station.use(game.player)
		check(game.player.station == station, name + " can't be used")
		await press(&"leave")
