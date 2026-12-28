extends CathedralSuite
## The song school, the library, the north gallery and the high passages.


func key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func tap(code: Key) -> void:
	await key(code)
	await key(code, false)


func prompted(prop: Node, words: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(words):
			return thing as Interactable
	check(false, "nothing to use called " + words)
	return null


func held() -> Held:
	return Hands.of(game.player).item


func test_cathedral_school_handbells() -> void:
	var bells := await enter("SchoolBells", 77) as CathedralSchoolBells
	await stand(bells, Vector3(0, 0, 1.0))
	await use(prompted(bells, "Ring from"), "the card")
	for number: int in CathedralSchoolBells.TUNE[0].slice(0, 4):
		await tap((KEY_1 + number - 1) as Key)
	await tap(KEY_8) # A wrong bell loses nothing.
	equal(bells.place, 4, "the place on the card after a wrong bell")
	check(not cathedral().has_kept("handbells"), "the duty was done too early")
	for number: int in CathedralSchoolBells.TUNE[0].slice(4):
		await tap((KEY_1 + number - 1) as Key)
	check(cathedral().has_kept("handbells"), "a line rung right should be ticked")
	equal(bells.done, 1, "lines done")
	game.player.station.leave()
	await use(prompted(bells, "Take bell 5"), "bell 5")
	check(held() != null and held().id == &"handbell:5", "bell 5 should be in the hand")
	held().on_use.call(game.player)
	prompted(bells, "Put back bell 5").use(game.player)
	check(held() == null, "the bell should be back")
	for row: int in range(1, 4):
		for number: int in CathedralSchoolBells.TUNE[row]:
			bells.ring(number)
	equal(bells.done, 4, "all four lines")
	var kept := bells.capture()
	bells.restore({})
	bells.restore(JSON.parse_string(JSON.stringify(kept)))
	equal(bells.done, 4, "lines remembered")


func test_cathedral_school_board_sings() -> void:
	var board := await enter("SchoolBoard", 77) as CathedralSchoolBoard
	await stand(board, Vector3(-1.2, 0, 1.1))
	var before := board.notes.size()
	check(before > 8, "Dr. Hale left an exercise")
	board.wipe()
	board.write(Vector2i(0, 4))
	board.write(Vector2i(2, 6))
	board.write(Vector2i(2, 6))
	equal(board.notes.size(), 1, "a note written twice is rubbed out")
	equal(CathedralSchoolBoard.pitch(4), 67, "the second line is G")
	var kept := board.capture()
	board.wipe()
	board.restore(JSON.parse_string(JSON.stringify(kept)))
	equal(board.notes.size(), 1, "notes remembered")
	await use(prompted(board, "Write on"), "the board")
	await tap(KEY_SPACE)
	check(board.singing, "the choir should sing")
	await wait_until(func() -> bool: return not board.singing, 12.0, "the end of the exercise")
	game.player.station.leave()


func test_cathedral_school_scribe_finishes_the_page() -> void:
	var desk := await enter("SchoolScribe", 78) as CathedralSchoolScribe
	await stand(desk, Vector3(0, 0, 1.15))
	await use(prompted(desk, "Finish the page"), "the scribe's desk")
	var page := desk.page
	var steps := 0
	while not page.is_inked and steps < 400: # Following the dots, as a hand would.
		var next := page.nearest(desk._at)
		desk.touch(next, false)
		desk.touch(next + Vector2(6, 0), true)
		steps += 1
	check(page.is_inked, "the words should be written")
	check(not cathedral().has_kept("scribe"), "the gold is still missing")
	var half := desk.capture()
	check(not bool(half.done), "not finished yet")
	for y: int in range(100, 510, 20):
		desk.touch(Vector2(70, y), false)
		desk.touch(Vector2(70, y), true)
		desk.touch(Vector2(395, y), true)
	check(page.is_gilded and page.signed, "the letter's ground should be gold")
	check(cathedral().has_kept("scribe"), "the duty should be ticked")
	game.player.station.leave()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(desk.capture()))
	desk.restore(kept)
	check(page.signed, "the page stays finished")


func test_cathedral_school_books_open_and_turn() -> void:
	for id: String in ["Chant", "Bible", "Psalter", "Hours"]:
		var book := await enter("SchoolBook" + id, 78) as CathedralSchoolBook
		await stand(book, Vector3(0, -1.0, 0.75))
		var station := prompted(book, "Open the book")
		await use(station, "the book of " + id)
		await wait_until(func() -> bool: return book.is_open and not book._busy, 3.0, "the cover")
		await tap(KEY_D)
		equal(book.spread, 1, "the spread after a turn")
		await wait_until(func() -> bool: return not book._busy, 3.0, "the leaf")
		game.player.station.leave()
		await physics_frames(60) # The camera glides back.
		equal(book.capture().spread, 1, "the place kept")


func test_cathedral_school_secret_bay() -> void:
	var bay := await enter("SchoolSecret", 78) as CathedralSchoolSecret
	var ladder := await enter("SchoolLadder", 78) as CathedralSchoolLadder
	ladder.restore(ladder.to_local(bay.global_position).x)
	await stand(bay, Vector3(0.35, 0, 1.6))
	bay._pull()
	check(not bay.is_open, "the ladder is in the way")
	ladder.restore(4.0)
	await settle()
	await use(prompted(bay, "Pull out"), "the book that is a latch")
	check(bay.is_open, "the bookcase should open")
	bay.restore(bay.capture())
	check(bay.is_open, "it stays open")


func test_cathedral_school_ladder_and_shelves() -> void:
	var ladder := await enter("SchoolLadder", 78) as CathedralSchoolLadder
	ladder.restore(0.0)
	await stand(ladder, Vector3(0, 0, 1.5))
	var station := prompted(ladder, "Climb") as PropStation
	station.use(game.player)
	check(station.in_use(), "on the ladder")
	station.leave()
	await settle()
	check(game.player.station == null, "off the ladder")
	var cases := await enter("SchoolCases", 78) as CathedralSchoolShelf
	check(cases.book_count() > 800, "the shelves should be full")


func test_cathedral_school_shells_carry_sound() -> void:
	var west := await enter("SchoolEarWest", 78) as CathedralSchoolEar
	var east := west.other()
	check(east != null and east.global_position.distance_to(west.global_position) > 20.0, "the shells should be far apart")
	await stand(west, Vector3(0, 0, 0.9))
	await use(prompted(west, "Tap"), "the dish")
	await use(prompted(west, "Listen"), "the dish below")
	equal(west.heard, "the clock in the transept", "what the west shell carries")
	cathedral().tell(&"organ_note", {"note": 60, "down": true})
	east.listen()
	equal(east.heard, "the organ", "what the east shell carries while the organ plays")


func test_cathedral_school_first_pipes_and_pictures() -> void:
	var pipes := await enter("SchoolFirstPipes", 77) as CathedralPipesRack
	await stand(pipes, Vector3(-0.3, 0, 1.0))
	equal(pipes.find_children("*", "Interactable", true, false).size(), 8, "pipes to blow")
	await use(prompted(pipes, "Blow"), "the first pipe")
	for id: String in ["Cecilia", "Antwerp", "Vienna"]:
		var picture := await enter("SchoolPicture" + id, 77) as CathedralSchoolPicture
		check(prompted(picture, "Look at") != null, "a picture to look at")


func test_cathedral_school_instruments_and_model() -> void:
	var case := await enter("SchoolInstruments", 77) as CathedralSchoolInstruments
	await stand(case, Vector3(0, 0, 1.2))
	for name: String in ["serpent", "viol", "hurdy-gurdy"]:
		prompted(case, "Play the " + name).use(game.player)
		await key(KEY_3)
		await key(KEY_5)
		equal(case.sounding(), 2, "notes held on the " + name)
		await key(KEY_3, false)
		equal(case.sounding(), 1, "one let go")
		game.player.station.leave()
		equal(case.sounding(), 0, "quiet afterward")
		await key(KEY_5, false)
	var model := await enter("SchoolModel", 77) as CathedralSchoolModel
	await stand(model, Vector3(0, 0, 1.6))
	await use(prompted(model, "Look into"), "the model")
	await tap(KEY_W)
	equal(model.storey, 2, "one storey up")
	game.player.station.leave()


func test_cathedral_school_small_things() -> void:
	var desk := await enter("SchoolDesk", 77)
	await stand(desk, Vector3(0.5, 0, 0.95))
	await use(prompted(desk, "Take a peppermint"), "the tin")
	equal(int(desk.capture().mints), 8, "peppermints left")
	prompted(desk, "Open the drawer").use(game.player)
	prompted(desk, "Take a paper dart").use(game.player)
	check(held() != null, "a dart in the hand")
	held().on_use.call(game.player)
	await wait_until(func() -> bool: return get_tree().get_nodes_in_group(CathedralSchoolDart.GROUP).size() == 1, 2.0, "the dart in the air")
	check(held() == null, "the dart was thrown")
	var perch := await enter("SchoolPerch", 78) as CathedralSchoolPerch
	prompted(perch, "Pour").use(game.player)
	check(held() != null and held().id == &"tea", "a cup of tea")
	held().on_use.call(game.player)
	var slab := await enter("SchoolPigment", 78) as CathedralSchoolPigment
	slab.choose(2)
	for i: int in 60:
		slab.push(CathedralSchoolPigment.SLAB + Vector3(0.12 if i % 2 == 0 else -0.12, 0, 0), true)
	equal(slab.ground, 1.0, "ground fine")
	equal((await enter("SchoolScribe", 78) as CathedralSchoolScribe).page.field, 2, "the letter's color")
	var drawers := await enter("SchoolDrawers", 78) as CathedralSchoolDrawers
	drawers.pull(4)
	equal(drawers.out, 4, "a drawer out")


func test_cathedral_school_harmonium() -> void:
	var harmonium := await enter("SchoolHarmonium", 77) as CathedralSchoolHarmonium
	await stand(harmonium, Vector3(0, 0, 1.1))
	await use(prompted(harmonium, "Play the harmonium"), "the keys")
	await key(KEY_Z)
	equal(harmonium.sounding(), 1, "notes while a key is held")
	await key(KEY_Z, false)
	equal(harmonium.sounding(), 0, "notes once it is let go")
	game.player.station.leave()
	var hymn := prompted(harmonium, "Play Hymn")
	hymn.use(game.player)
	await wait_until(func() -> bool: return harmonium.sounding() > 1, 6.0, "the hymn")
	check(harmonium.sounding() > 1, "the hymn should sound in parts")
	hymn.use(game.player)
	check(not harmonium.is_playing and harmonium.sounding() == 0, "the hymn should stop")
