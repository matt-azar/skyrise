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


func test_lib_walls_doors_open_from_inside() -> void:
	for id: String in DOORS:
		var door := await enter(id) as LibWallsDoor
		await stand(door, Vector3(0, 0, -0.75))
		var inside := prompted(door, {"WallsPanelDoor": "Open the panel", "WallsShelfDoor": "Open the shelf", "WallsPortraitDoor": "Open the picture"}[id])
		check(inside.enabled, id + " has nothing to push from inside")
		inside.use(game.player)
		check(door.is_open, id + " did not open from inside")
		await wait_until(func() -> bool: return door.part > 0.99, 6.0, id + " to be wide open")
		_saved(door)
		check(door.is_open, id + " forgot that it was open")
		door.close()
		await wait_until(func() -> bool: return door.part < 0.01, 6.0, id + " to be shut")


func test_lib_walls_panel_sounds_hollow() -> void:
	var door := await enter("WallsPanelDoor") as LibWallsPanelDoor
	await stand(door, Vector3(0, 0, 1.4))
	var dull := prompted(door, "Tilt \"Report on Drainage")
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
	prompted(door, "Tilt \"Minutes").use(game.player)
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


func test_lib_walls_player_walks_through_every_door() -> void:
	for id: String in DOORS:
		var door := await enter(id) as LibWallsDoor
		door.open(null, true)
		for way: float in [1.0, -1.0]: # Out, then in.
			await stand(door, Vector3(0, 0, -0.9 * way))
			look_at_point(door.to_global(Vector3(0, 1.6, 4.0 * way)))
			Input.action_press(&"forward")
			await wait_until(func() -> bool: return door.to_local(game.player.global_position).z * way > 0.6, 4.0, "a way through " + id)
			Input.action_release(&"forward")
		door.close(true)


func test_lib_walls_chalk_counts_the_visits() -> void:
	var passage := await enter("WallsPassage") as LibWallsPassage
	await stand_on(1, 0, 5.0)
	library().memory[LibWallsPassage.VISITS] = 0
	passage._out = 100.0
	passage._was_inside = false
	await _between()
	await wait_until(func() -> bool: return passage.visits() == 1, 2.0, "the first visit")
	await wait_until(func() -> bool: return passage.strokes() == 2, 2.0, "the chalk")
	await stand_on(1, 0, 5.0)
	await get_tree().create_timer(LibWallsPassage.AWAY + 1.0).timeout
	await _between()
	await wait_until(func() -> bool: return passage.strokes() == 3, 3.0, "one more stroke")
	# Through the arch at the back of the room of lost books.
	await stand_on(0, -5.0, -1.0)
	look_at_point(Vector3(-5.0, game.player.global_position.y + 1.6, 3.0))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z > 0.35, 4.0, "a way through the arch")
	Input.action_release(&"forward")


func test_lib_walls_gas() -> void:
	var gas := await enter("WallsGas") as LibWallsGas
	await _between()
	var near := await enter("WallsGasEntry") as LibWallsBracket
	await wait_until(func() -> bool: return near in gas._on, 2.0, "light from the nearest flame")
	prompted(near, "Turn down").use(game.player)
	await get_tree().create_timer(1.0).timeout
	check(not near.lit and near not in gas._on, "it still gives light")
	_saved(near)
	check(not near.lit, "it forgot")
	prompted(near, "Turn up").use(game.player)
	check(near.lit, "it stays dark")


func test_lib_walls_spy_holes() -> void:
	for id: String in ["WallsSpyHall", "WallsSpyStairs", "WallsSpyBindery", "WallsSpyGallery", "WallsSpyLanding", "WallsSpyMaps", "WallsSpyStacks"]:
		var spy := await enter(id) as LibWallsSpy
		await stand(spy, Vector3(0, 0, 0.75))
		var station := spy.get_node(^"Station") as PropStation
		station.use(game.player)
		check(game.player.station == station, id + " does not work")
		await get_tree().create_timer(1.0).timeout
		check(spy.to_local(station.view.global_position).z < -0.2, id + " looks at the wall")
		await press(&"leave")
		await wait_until(func() -> bool: return game.player.station == null, 3.0, "the eye to come back")


func test_lib_walls_tube_whistles() -> void:
	var tube := await enter("WallsTube")
	prompted(tube, "Blow the whistle").use(game.player)
	await get_tree().create_timer(0.5).timeout
	check(tube.find_children("*", "AudioStreamPlayer3D", true, false).size() > 0, "the tube is silent")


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
	check(not book._open.enabled, "it is still on the desk")
	Hands.of(game.player).discard()
	await stand_on(0, 0, 8.0)
	library().tell(&"returned", {"id": LibWallsBook.KEY})
	equal(book._state().where, "returned", "where it is")
	check(book._clean.visible and not book._body.visible, "the desk is wrong")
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
	var rung: Array = []
	library().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"bell":
			rung.append(about.room))
	for i: int in LibWallsBells.ROOMS.size():
		bells.ring(i)
	equal(rung.size(), LibWallsBells.ROOMS.size(), "rooms rung")
	check(bells.is_lit(4), "no lamp comes on")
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
	prompted(night, "Drink the tea").use(game.player)
