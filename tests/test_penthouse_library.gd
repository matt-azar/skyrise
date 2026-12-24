extends PenthouseSuite
## The penthouse's library, passage and study.


func key(code: Key, letter := "") -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var up := event.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await get_tree().process_frame


## The view follows the player once a frame, and a slow machine needs a few.
func look_at_point(point: Vector3) -> void:
	await super(point)
	for i: int in 3:
		await get_tree().process_frame
	await physics_frames(3)


func test_penthouse_library_hidden_door() -> void:
	var door := await enter("LibraryHiddenDoor") as Door
	check(door != null, "the hidden bookcase is not a Door")
	var book := door._handle
	await stand(door, Vector3(0.2, 0, 1.1))
	await use(book, "On Drafts")
	check(door.is_open, "tilting the right book did not open the case")
	await wait_until(func() -> bool: return door._hinge.collision_layer == 1, 6.0, "the case to swing open")
	# Walk through and close it from inside, then let ourselves out again.
	var player := game.player
	player.place(door.to_global(Vector3(0.15, 0.02, 1.2)), PI, 0.0)
	player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return door.to_local(player.global_position).z < -1.0, 5.0, "walking into the hidden room")
	Input.action_release(&"forward")
	door.close()
	await wait_until(func() -> bool: return door._hinge.collision_layer == 1, 6.0, "the case to close")
	await stand(door, Vector3(0.3, 0, -1.0))
	await use(door._back, "the back of the case")
	check(door.is_open, "the case does not open from behind")
	var state: Variant = door.capture()
	door.close(true)
	door.restore(state)
	check(door.is_open, "the case forgot that it was open")


func test_penthouse_library_wrong_books_and_reading() -> void:
	var shelf := await enter("LibraryCaseNorth3")
	var door := game.floors.floor_root.get_node(^"Generated/Props/LibraryHiddenDoor") as Door
	for thing: Node in door.find_children("*", "Interactable", true, false):
		var tilting := thing as Interactable
		if tilting.enabled and tilting.prompt.begins_with("Tilt") and tilting != door._handle:
			tilting.use(game.player)
	check(not door.is_open, "a wrong book opened the case")
	var book := shelf.find_children("*", "ActivityStation", true, false)[0] as ActivityStation
	await stand(shelf, Vector3(0.2, 0, 1.1))
	await use(book, "The Tenth Guest")
	check(game.player.station == book, "the book did not open")
	await get_tree().create_timer(0.6).timeout
	check(book.call(&"turn", 1), "the page did not turn")
	await get_tree().create_timer(0.6).timeout
	equal(book.get(&"spread"), 1, "pages after turning")
	await press(&"leave")
	check(game.player.station == null, "the book would not close")
	await get_tree().create_timer(0.7).timeout
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if &"reads" in prop:
			for read: Array in prop.get(&"reads"):
				check(not Document.find(read[0]).is_empty(), "no words for " + read[0])
				check((Document.find(read[0]).get("pages", []) as Array).size() % 2 == 0, "odd pages in " + read[0])


func test_penthouse_library_ladder_and_tin() -> void:
	var tin := await enter("LibraryTin")
	var rail := game.floors.floor_root.get_node(^"Generated/Props/LibraryLadder") as Node3D
	var lid := tin.get(&"_handle") as Interactable
	lid.use(game.player)
	check(game.player.station == null, "the tin opened from the floor")
	var car := rail.get(&"_car") as Node3D
	var ladder := rail.get(&"_station") as PropStation
	await stand(rail, car.position + Vector3(0, 0, 1.5))
	var before := car.position.x
	(rail.get(&"_pushers")[0] as Interactable).use(game.player)
	await get_tree().create_timer(1.2).timeout
	check(car.position.x > before + 1.0, "the ladder did not roll")
	await use(ladder, "the ladder")
	Input.action_press(&"forward")
	await get_tree().create_timer(1.8).timeout
	Input.action_release(&"forward")
	check(game.player.camera.global_position.y - rail.global_position.y > 2.6, "climbing did not raise the eyes")
	rail.call(&"_use", lid)
	check(game.player.station is Document, "the page in the tin did not open")
	await press(&"leave")
	await physics_frames(4)
	check(game.player.station == ladder, "reading a page did not lead back to the ladder")
	await press(&"leave")
	await physics_frames(4)
	check(game.player.station == null and game.player.is_on_floor(), "stepping off the ladder failed")


func test_penthouse_library_catalog_globe_and_lamps() -> void:
	var catalog := await enter("LibraryCatalog")
	var drawer := catalog.get_node(^"DrawerI") as PropStation
	await stand(catalog, Vector3(0, 0, 0.9))
	await use(drawer, "a drawer")
	catalog.call(&"flip", 1)
	equal(catalog.get(&"_card"), 1, "the card after flipping")
	await press(&"leave")
	var globe := game.floors.floor_root.get_node(^"Generated/Props/LibraryGlobe")
	(globe.get_node(^"Switch") as Interactable).use(game.player)
	equal((globe.call(&"capture") as Array)[0], true, "the globe is lit")
	(globe.get(&"_sphere") as Interactable).use(game.player)
	await physics_frames(20)
	(globe.get(&"_sphere") as Interactable).use(game.player)
	check(not Captions.showing(globe).is_empty(), "the finger found nothing")
	var lamp := game.floors.floor_root.get_node(^"Generated/Props/LibraryFloorLamp")
	(lamp.get(&"_switch") as Interactable).use(game.player)
	equal(lamp.get(&"is_on"), false, "the lamp after its switch")


func test_penthouse_study_typewriter() -> void:
	var machine := await enter("StudyTypewriter")
	var station := machine.get_node(^"Station") as PropStation
	machine.call(&"_on_pull", game.player) # Out with the old page.
	check(Hands.has(machine, "typed_page"), "no page in the hand")
	var board := game.floors.floor_root.get_node(^"Generated/Props/StudyPinboard")
	(board.get(&"_handle") as Interactable).use(game.player)
	check(Hands.carried(machine) == null and board.call(&"capture") != null, "the page was not pinned up")
	station.use(game.player)
	for letter: String in "who?":
		await key(OS.find_keycode_from_string(letter.to_upper()) if letter != "?" else KEY_SLASH, letter)
	equal(machine.get(&"_page").call(&"last_line"), "who?", "what was typed")
	await key(KEY_ENTER)
	equal(machine.get(&"_row"), 1, "the row after Enter")
	var state: Dictionary = JSON.parse_string(JSON.stringify(machine.call(&"capture")))
	machine.call(&"restore", state)
	equal(machine.get(&"_page").call(&"last_line"), "who?", "the page after a save")
	equal(machine.get_script().call(&"answer", "Who?"), "you are.", "the answer")
	await press(&"leave")
	machine.set(&"_waiting", 0.05)
	game.player.place(machine.to_global(Vector3(-5, -0.78, 2)))
	await wait_until(func() -> bool: return machine.get(&"_page").call(&"last_line") == "you are.", 12.0, "the typewriter to answer")


func test_penthouse_study_telephone() -> void:
	var phone := await enter("StudyPhone")
	var station := phone.get_node(^"Station") as PropStation
	station.use(game.player)
	for digit: Key in [KEY_9, KEY_3, KEY_2]:
		await key(digit)
	await wait_until(func() -> bool: return phone.get(&"dialed") == "932", 10.0, "the dial")
	var voice := phone.get(&"_voice") as Voice
	await wait_until(func() -> bool: return voice.line == "penthouse_library/weather", 12.0, "the weather to answer")
	for number: String in phone.get_script().get_script_constant_map()["NUMBERS"]:
		for line: String in phone.get_script().get_script_constant_map()["NUMBERS"][number]:
			check(line == "*" or not Voice.text_of("penthouse_library/" + line).is_empty(), "no line for " + number)
	await press(&"leave")
	check(not voice.is_speaking(), "the voice went on after hanging up")


func test_penthouse_study_safe() -> void:
	var safe := await enter("StudySafe")
	var station := safe.get_node(^"Station") as PropStation
	check(not station.enabled, "the dial can be used through the painting")
	await stand(safe, Vector3(0, 0, 1.3))
	await use(safe.get(&"_painting_handle") as Interactable, "the painting")
	await get_tree().create_timer(0.8).timeout
	await use(station, "the dial")
	for number: int in [9, 40, 2]:
		while int(safe.get(&"mark")) != number:
			safe.call(&"turn", 1)
		safe.call(&"set_number")
	await get_tree().create_timer(0.6).timeout
	equal(safe.get(&"is_open"), false, "the safe after a wrong number")
	for number: int in [9, 40, 1]:
		while int(safe.get(&"mark")) != number:
			safe.call(&"turn", -1)
		safe.call(&"set_number")
	await get_tree().create_timer(1.8).timeout
	equal(safe.get(&"is_open"), true, "the safe after 9 - 40 - 1")
	check(game.player.station == null, "still at the dial")
	await use(safe.get(&"_take") as Interactable, "the little city")
	check(Hands.has(safe, "kept_city"), "the little city was not taken")
	Hands.of(game.player).item.on_use.call(game.player)


func test_penthouse_study_small_things() -> void:
	var desk := await enter("StudyDesk")
	for i: int in 7:
		(desk.get(&"_handles")[i] as Interactable).use(game.player)
	await get_tree().create_timer(0.5).timeout
	equal(desk.call(&"capture"), [true, true, true, true, true, true, true], "the drawers")
	await stand(desk, Vector3(0.72, 0, 1.55))
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	props.get_node(^"StudyTicker").call(&"run")
	(props.get_node(^"StudyBarometer").find_children("*", "Interactable", false, false)[0] as Interactable).use(game.player)
	(props.get_node(^"StudyConsole").get(&"_handles")[1] as Interactable).use(game.player)
	(props.get_node(^"PassageBench").get(&"_lifter") as Interactable).use(game.player)
	(props.get_node(^"PassageBench").get(&"_take") as Interactable).use(game.player)
	check(Hands.has(desk, "umbrella"), "no umbrella")
	Hands.of(game.player).item.on_use.call(game.player)
	var recorder := props.get_node(^"StudyRecorder")
	(recorder.get(&"_handle") as Interactable).use(game.player)
	await wait_until(func() -> bool: return (recorder.get(&"_voice") as Voice).is_speaking(), 5.0, "a message")
	(recorder.get(&"_handle") as Interactable).use(game.player)
	check(not (recorder.get(&"_voice") as Voice).is_speaking(), "the recorder would not stop")
	(props.get_node(^"StudyChair").find_children("*", "Interactable", true, false).filter(func(n: Node) -> bool: return not n is Seat)[0] as Interactable).use(game.player)
	# Leaving in the middle of everything must not upset anything.
	(recorder.get(&"_handle") as Interactable).use(game.player)
	props.get_node(^"StudyTicker").call(&"run")
	await game.floors.load_floor(1)
	game.elevator.place_at(1)
	await get_tree().create_timer(2.0).timeout
