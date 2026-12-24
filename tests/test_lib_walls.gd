extends LibSuite
## What is between the library's walls.

const DOORS: Dictionary[String, int] = {"WallsPanelDoor": 0, "WallsShelfDoor": 0, "WallsPortraitDoor": 1}


func _between(storey := 0) -> void: # In the passage, with the gas about to notice.
	if storey == 0:
		await stand_on(0, 4.6, 0.65)
	else:
		await stand_on(1, 4.0, -2.65)


func _saved(prop: Node) -> void: # Through JSON, as a real save goes.
	prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))


func _shut(reading: LibWallsReading) -> void:
	reading.leave()
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the book to shut")
	await physics_frames(2)


func test_lib_walls_doors_open_from_both_sides_and_shut_unseen() -> void:
	for id: String in DOORS:
		var door := await enter(id) as LibWallsDoor
		await stand(door, Vector3(0, 0, -0.75))
		var inside := prompted(door, {"WallsPanelDoor": "Push the wall", "WallsShelfDoor": "Roll the press aside", "WallsPortraitDoor": "Push the picture"}[id])
		check(inside.enabled, id + " has nothing to push from inside")
		inside.use(game.player)
		check(door.is_open, id + " did not open from inside")
		await wait_until(func() -> bool: return door.part > 0.99, 6.0, id + " to be wide open")
		check(library().memory.size() >= 0, "no memory")
		_saved(door)
		check(door.is_open, id + " forgot that it was open")
		await stand_on(1 - DOORS[id], 0, 5.0)
		await wait_until(func() -> bool: return not door.is_open, LibWallsDoor.SHUT_AFTER + 6.0, id + " to shut by itself")
		await wait_until(func() -> bool: return door.part < 0.01, 6.0, id + " to be shut")


func test_lib_walls_doors_stay_open_while_somebody_is_there() -> void:
	var door := await enter("WallsPanelDoor") as LibWallsDoor
	door.open(null, true)
	await stand(door, Vector3(0, 0, -0.75))
	await get_tree().create_timer(LibWallsDoor.SHUT_AFTER + 4.0).timeout
	check(door.is_open, "it shut beside the player")
	door.close(true)


func test_lib_walls_panel_sounds_hollow() -> void:
	var door := await enter("WallsPanelDoor") as LibWallsPanelDoor
	await stand(door, Vector3(0, 0, 1.4))
	var dull := prompted(door, "Tilt \"Drainage")
	dull.use(game.player)
	await physics_frames(3)
	check(not door.is_open, "any book opens it")
	var hollow := door.get_node(^"Moving").get_children().filter(func(node: Node) -> bool: return node is Interactable and (node as Interactable).prompt == "Rap on the panel")
	equal(hollow.size(), 1, "hollow panels")
	(hollow[0] as Interactable).use(game.player)
	check(door.has_rapped and not door.is_open, "rapping did not find it")
	(hollow[0] as Interactable).use(game.player)
	check(door.is_open, "the hollow panel does not open")
	door.close(true)
	prompted(door, "Tilt \"Proceedings").use(game.player)
	check(door.is_open, "the worn book does not open it")
	_saved(door)
	check(door.has_rapped, "it forgot the rapping")
	door.close(true)


func test_lib_walls_player_walks_in() -> void:
	var door := await enter("WallsPanelDoor") as LibWallsDoor
	await stand(door, Vector3(0, 0, 1.2))
	door.open(null, true)
	await physics_frames(3)
	look_at_point(door.to_global(Vector3(0, 1.6, -4)))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z < 0.75, 4.0, "a way through the paneling")
	Input.action_release(&"forward")
	await physics_frames(20)
	check(library().has_stamp("passage"), "no stamp for the passage")
	door.close(true)


func test_lib_walls_chalk_and_the_longer_way() -> void:
	var passage := await enter("WallsPassage") as LibWallsPassage
	var turning := await enter("WallsTurning") as LibWallsTurning
	await stand_on(1, 0, 5.0)
	library().memory[LibWallsPassage.VISITS] = 0
	passage._out = 100.0
	passage._was_inside = false
	turning._show(false)
	await _between()
	await wait_until(func() -> bool: return passage.visits() == 1, 2.0, "the first visit")
	await wait_until(func() -> bool: return passage.strokes() == 2, 2.0, "the chalk")
	check(not turning.is_open, "the longer way is open at once")
	await stand_on(1, 0, 5.0)
	await get_tree().create_timer(LibWallsPassage.AWAY + 1.0).timeout
	await _between()
	await wait_until(func() -> bool: return passage.strokes() == 3, 3.0, "one more stroke")
	await wait_until(func() -> bool: return turning.is_open, 3.0, "the longer way")
	# Through the arch to the books that are not yet written.
	await stand_on(0, -5.0, -1.0)
	look_at_point(turning.to_global(Vector3(0, 1.6, -3)))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z > 0.35, 4.0, "a way through the arch")
	Input.action_release(&"forward")


func test_lib_walls_gas_lights_ahead() -> void:
	await enter("WallsGas")
	await _between()
	var near := await enter("WallsGasEntry") as LibWallsBracket
	var far := await enter("WallsGasBack") as LibWallsBracket
	await wait_until(func() -> bool: return near.lit, 2.0, "the nearest flame")
	check(not far.lit, "all of them are lit")
	prompted(near, "Turn down").use(game.player)
	await get_tree().create_timer(1.0).timeout
	check(not near.lit, "it came back on by itself")
	await stand_on(1, 0, 5.0)
	await wait_until(func() -> bool: return not near.is_refused, 2.0, "it to forget")


func test_lib_walls_spy_holes() -> void:
	await enter("WallsGas")
	library().memory[LibWallsSpy.SEEN] = []
	for id: String in ["WallsSpyHall", "WallsSpyStairs", "WallsSpyBindery", "WallsSpyGallery", "WallsSpyLanding", "WallsSpyMaps", "WallsSpyStacks"]:
		var spy := await enter(id) as LibWallsSpy
		await stand(spy, Vector3(0, 0, 0.55))
		var station := spy.get_node(^"Station") as PropStation
		station.use(game.player)
		check(game.player.station == station, id + " does not work")
		await get_tree().create_timer(2.6).timeout
		check(spy.to_local(station.view.global_position).z < -0.2, id + " looks at the wall")
		check((spy._there != null) == (not spy.trick.is_empty()), id + " has the wrong thing in it")
		await press(&"leave")
		await wait_until(func() -> bool: return game.player.station == null, 3.0, "the eye to come back")
		if not spy.trick.is_empty():
			check(spy.trick in (library().memory[LibWallsSpy.SEEN] as Array), id + " would show it twice")
			station.use(game.player)
			check(spy._there == null, id + " shows it twice")
			await press(&"leave")
			await wait_until(func() -> bool: return game.player.station == null, 3.0, "the eye to come back")


func test_lib_walls_whisper_comes_back() -> void:
	var tube := await enter("WallsTube") as LibWallsTube
	await stand(tube, Vector3(0.1, 0, 0.6))
	(tube.get_node(^"Station") as PropStation).use(game.player)
	await physics_frames(3)
	await key(KEY_3)
	equal(library().memory.get(LibWallsTube.KEPT), "reading", "what the hall keeps")
	await press(&"leave")
	await get_tree().create_timer(7.5).timeout
	check(not tube._busy, "the tube never rests")
	await stand_on(0, 4.0, 5.0)
	await wait_until(func() -> bool: return library().memory.get(LibWallsTube.KEPT) == "", 3.0, "the hall to say it again")


func test_lib_walls_counterweight_goes_with_the_cab() -> void:
	var weight := await enter("WallsCounterweight") as LibWallsCounterweight
	await stand(weight, Vector3(0.3, 0, 1.1))
	await wait_until(func() -> bool: return weight.is_processing(), 2.0, "it to notice")
	var before := weight._weight.position.y
	var from: int = game.elevator.level
	prompted(weight, "Send the elevator").use(game.player)
	await wait_until(func() -> bool: return game.elevator.level != from and weight.is_moving(), 30.0, "the cab to go")
	check(weight._hum.playing, "it is silent")
	await wait_until(func() -> bool: return not weight.is_moving(), 12.0, "the weight to stop")
	check(absf(weight._weight.position.y - before) > 2.0, "the weight did not move")


func test_lib_walls_lost_books_are_all_there() -> void:
	var room := await enter("WallsLost") as LibWallsLost
	equal(room.books.size(), 24, "lost books")
	await stand(room, Vector3(0, 0, 1.0))
	library().memory[LibWallsLost.READ] = []
	for book: Dictionary in room.books:
		var hold := room.handle_of(book.id)
		check(hold != null, "%s is on no shelf" % book.id)
		if hold == null:
			continue
		hold.use(game.player)
		var reading := room.reading()
		check(reading != null and game.player.station == reading, "%s does not open" % book.id)
		await get_tree().process_frame
		check(reading.fits(), "%s runs off its page" % book.id)
		check(not String(book.story).is_empty() and not String(book.lives).is_empty(), "%s has no story" % book.id)
		await _shut(reading)
	equal((library().memory[LibWallsLost.READ] as Array).size(), 24, "books read")


func test_lib_walls_the_last_book_has_the_players_name() -> void:
	var room := await enter("WallsLost") as LibWallsLost
	library().memory.erase("reader")
	room._show_own()
	check(not room._own.enabled, "it is there before the ticket")
	library().memory["reader"] = "A. Reader"
	library().changed.emit()
	check(room._own.enabled, "it is not there after the ticket")
	await stand(room, Vector3(0, 0, 1.0))
	room._own.use(game.player)
	check(room.reading().words_on(0).contains("A. READER"), "it is somebody else's")
	await _shut(room.reading())
	library().memory.erase("reader")


func test_lib_walls_books_not_written_yet() -> void:
	var shelf := await enter("WallsNotYet") as LibWallsNotYet
	await stand(shelf, Vector3(0, 0, 0.7))
	var books := shelf.find_children("*", "Interactable", true, false)
	check(books.size() >= 3, "the shelf is empty")
	for hold: Node in books:
		(hold as Interactable).use(game.player)
		check(shelf.reading() != null, "it does not open")
		await get_tree().process_frame
		check(shelf.reading().fits(), "%s runs off its page" % (hold as Interactable).prompt)
		await _shut(shelf.reading())


func test_lib_walls_the_lanthorn_book_goes_home() -> void:
	var book := await enter("WallsBook") as LibWallsBook
	library().memory.erase("overdue_back")
	library().memory.erase(LibWallsBook.KEY)
	book._show()
	await stand(book, Vector3(0.75, -0.772, 0.0))
	prompted(book, "Open The Lanthorn Book").use(game.player)
	var reading := book.reading()
	check(reading.words_on(1).contains(LibWallsBook.FIRST) and reading.words_on(1).contains(LibWallsKit.date(1)), "the lines are wrong")
	await wait_until(func() -> bool: return game.player.station == reading, 2.0, "the book to open")
	await press(&"interact")
	check(reading.typing, "there is no writing in it")
	for code: Key in [KEY_H, KEY_I, KEY_E, KEY_F]: # E and F are letters while one writes.
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.unicode = String.chr(code).to_lower().unicode_at(0)
		event.pressed = true
		reading.pressed.emit(event)
	equal(reading.typed, "hief", "what was typed")
	await key(KEY_ENTER)
	equal(book._state().line, "hief", "the line")
	check(reading.words_on(1).contains("hief") and reading.fits(), "the line is not on the page")
	await press(Hands.USE)
	await wait_until(func() -> bool: return Hands.has(book, LibWallsBook.KEY), 2.0, "the book in the hand")
	check(library().has_stamp("overdue"), "no stamp for the overdue book")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the book to shut")
	check(book._take.enabled and not book._open.enabled, "it is still on the desk")
	Hands.of(game.player).discard()
	await stand_on(0, 0, 8.0)
	library().tell(&"returned", {"id": LibWallsBook.KEY})
	await wait_until(book.is_replaced, 3.0, "something in its place")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(library().memory))
	equal(kept[LibWallsBook.KEY].line, "hief", "the kept line")


func test_lib_walls_longest_line_fits() -> void:
	var book := await enter("WallsBook") as LibWallsBook
	await stand(book, Vector3(0.75, -0.772, 0.0))
	var made := LibWallsLanthornReading.new()
	book.add_child(made)
	made.read(game.player, {"line": "W".repeat(LibWallsBook.LONGEST), "date": LibWallsKit.date()}, false)
	await get_tree().process_frame
	check(made.fits(), "a long line runs off the page")
	await _shut(made)


func test_lib_walls_study_works() -> void:
	var bells := await enter("WallsBells") as LibWallsBells
	library().memory.erase(LibWallsBells.ANSWERED)
	var rung: Array = []
	library().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"bell":
			rung.append(about.room))
	for i: int in LibWallsBells.ROOMS.size():
		bells.ring(i)
	equal(rung.size(), LibWallsBells.ROOMS.size(), "rooms rung")
	check(bells.is_lit(4), "no lamp comes on")
	await wait_until(func() -> bool: return library().memory.get(LibWallsBells.ANSWERED, false), 8.0, "somebody to ring back")
	var machine := await enter("WallsCylinders") as LibWallsCylinders
	await stand(machine, Vector3(0, 0, 0.8))
	prompted(machine, "Play the cylinder marked \"1911\"").use(game.player)
	await wait_until(func() -> bool: return 0 in machine.heard, 3.0, "her voice")
	prompted(machine, "Stop the machine").use(game.player)
	_saved(machine)
	equal(machine.heard, [0], "cylinders heard")
	var window := await enter("WallsWindow") as LibWallsWindow
	prompted(window, "Open the window").use(game.player)
	_saved(window)
	check(window.is_open, "the window forgot")
	window.turn(false, true)
	var desk := await enter("WallsDesk") as LibWallsDesk
	prompted(desk, "Open the drawer").use(game.player)
	_saved(desk)
	check(desk.open_drawers[0], "the drawer forgot")
	var lamp_prop := await enter("WallsLamp") as LibWallsLamp
	prompted(lamp_prop, "Pull the chain").use(game.player)
	check(not lamp_prop.on, "the lamp stays on")
	prompted(lamp_prop, "Pull the chain").use(game.player)
	prompted(await enter("WallsFire"), "Put a log").use(game.player)
	var bed := await enter("WallsDaybed")
	await stand(bed, Vector3(0.6, 0, 0.9))
	var rest := bed.get_node(^"Station") as PropStation
	rest.use(game.player)
	check(game.player.station == rest, "no lying down")
	await get_tree().create_timer(1.5).timeout
	await press(&"leave")
	var night := await enter("WallsNight") as LibWallsNight
	prompted(night, "Stamp a slip").use(game.player)
	await wait_until(func() -> bool: return night._count == 1, 2.0, "the stamp")
	prompted(night, "Drink").use(game.player)
