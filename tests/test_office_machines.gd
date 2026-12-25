extends TestSuite
## The office's drawers, books, board, copier, phones, projector and bins.

const LEVEL := 30


# At real speed: a sound that ends leaves the desk on its own time.
func test_drawers_open_with_contents_and_are_remembered() -> void:
	await _enter()
	var desk := _prop("Cubicles_1_1") as DrawerUnit
	var before := desk.get_child_count(true)
	check(desk.find_children("*", "Document", true, false).is_empty(), "a shut desk already has its papers")
	var handles := desk.find_children("*", "Interactable", true, false)
	equal(handles.size(), 3, "handles on a shut cubicle desk")
	game.player.place(desk.to_global(Vector3(0.75, 0.02, 1.0)), 0.0, 0.0)
	await physics_frames(20)
	await use(handles[0] as Interactable, "the top drawer")
	check(desk.is_open(0), "the top drawer stayed shut")
	desk.slide(2, true)
	check(desk.is_open(2) and not desk.is_open(0), "two drawers of one pedestal are open together")
	game.floors.capture()
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	desk = _prop("Cubicles_1_1") as DrawerUnit
	check(desk.is_open(2), "the open drawer was forgotten")
	desk.slide(2, false)
	await get_tree().create_timer(DrawerUnit.SLIDE_SECONDS + 1.6).timeout
	check(desk.get_child_count(true) <= before, "a shut desk kept its contents")


func test_every_drawer_works_and_every_find_turns_up() -> void:
	await _enter()
	var seen: Array[String] = []
	var units := 0
	for node: Node in _props().get_children():
		var unit := node as DrawerUnit
		if unit == null:
			continue
		units += 1
		for i: int in unit._specs.size():
			unit.slide(i, true, true)
			check(unit.is_open(i), "%s drawer %d" % [unit.name, i])
			var id := unit._find_in(i)
			equal(unit._find_in(i), id, "a find that changes")
			if not id.is_empty():
				seen.append(id)
				check(OfficeItems.has_item(id) or not Document.find(id).is_empty(), "nothing is called " + id)
			unit.slide(i, false, true)
	equal(units, 24 + 5 + 4, "things with drawers")
	var finds: Dictionary = OfficeItems.data().finds
	for list: String in ["cubicle", "cabinet", "desk"]:
		for id: String in finds[list]:
			check(id in seen, "%s is in no drawer" % id)
	await game.floors.load_floor(1)
	for id: String in ["MailTable", "SecurityDesk", "Lockers_1_1", "Lockers_5_1"]:
		var unit := _prop(id) as DrawerUnit
		for i: int in unit._specs.size():
			unit.slide(i, true, true)
			check(unit.is_open(i), "%s drawer %d" % [id, i])


func test_finds_can_be_taken_and_used() -> void:
	await _enter()
	var hands := Hands.of(game.player)
	for id: String in OfficeItems.data().items:
		var held := OfficeItems.make(id)
		check(held.get_child_count() > 0, id + " has no shape")
		hands.take(held)
		if held.on_use.is_valid():
			for i: int in 3:
				held.on_use.call(game.player)
		hands.discard()
		await get_tree().process_frame
	var desk := _prop("Cubicles_1_1") as DrawerUnit
	desk.slide(0, true, true) # The first desk keeps the first find in its top drawer.
	var take: Interactable = null
	for node: Node in desk.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == "Take snow globe":
			take = node as Interactable
	check(take != null, "no snow globe in the first desk")
	take.use(game.player)
	check(Hands.has(self, "snow_globe"), "the snow globe was not taken")
	await get_tree().process_frame
	desk.slide(0, false, true)
	desk.slide(0, true, true)
	check(not _prompts(desk).has("Take snow globe"), "there are two snow globes")


func test_papers_can_be_read_or_taken_along() -> void:
	await _enter()
	var desk := _prop("Cubicles_1_8") as DrawerUnit
	for i: int in 3:
		if desk._find_in(i).begins_with("office_machines/"):
			desk.slide(i, true, true)
	var paper := desk.find_children("*", "Document", true, false)[0] as PrintedForm
	var text := paper.text
	paper.use(game.player)
	equal(game.player.station, paper, "station while reading")
	await press(Hands.USE)
	equal(game.player.station, null, "station after taking the page")
	check(Hands.has(self, "sheet:" + text), "the page is not in hand")


func test_lamp_credenza_and_books() -> void:
	await _enter()
	var lamp := _prop("CornerLamp")
	var light := lamp.get_node(^"Light") as SpotLight3D
	check(light.visible, "the corner lamp should start lit")
	_first(lamp).use(game.player)
	check(not light.visible, "the lamp stayed lit")
	check(not (_prop("OfficeLamps_1_1").get_node(^"Light") as Light3D).visible, "the other lamps should start off")
	var credenza := _prop("Credenza")
	for i: int in 4:
		credenza.call(&"_swing", i, true, true)
	equal(credenza.call(&"capture"), 15, "open doors")
	check(_prompts(credenza).has("Take heavy glass"), "no glass in the credenza")
	var titles: Array[String] = []
	for node: Node in _props().find_children("*", "Magazine", true, false):
		var book := node as ShelfBook
		if book == null:
			continue
		if book.issue in titles:
			continue # The same book in another office.
		titles.append(book.issue)
		check(book._sheets.is_empty(), "a shelved book is drawing pages")
		book.use(game.player)
		await get_tree().create_timer(Magazine.TURN_SECONDS + 0.1).timeout
		check(book.turn(1), book.issue + " does not turn")
		book.leave()
		await get_tree().create_timer(Magazine.TURN_SECONDS + 0.1).timeout
		check(book._sheets.is_empty() and book._closed.visible, "a book was not put back")
	equal(titles.size(), (OfficeItems.data().books as Array).size(), "books to read")
	for id: Dictionary in OfficeItems.data().books:
		check(id.id in titles, "%s is on no shelf" % id.id)
		equal((id.pages as Array).size() % 2, 0, id.id + " pages left without a partner")
		for page: Array in id.pages:
			var sheet := DocumentPage.new(ShelfBook.printed(page), 0)
			add_child(sheet)
			await get_tree().process_frame
			await get_tree().process_frame
			check(sheet.column.get_combined_minimum_size().y < sheet.size.y - DocumentPage.MARGIN * 1.4, "%s: a page is too long" % id.id)
			sheet.queue_free()


func test_whiteboard_keeps_a_drawing() -> void:
	await _enter()
	var board := _prop("Whiteboard") as OfficeWhiteboard
	equal(board.capture(), "", "an untouched board's save")
	game.player.place(board.to_global(Vector3(0, 0.02, 1.4)), 0.0, 0.0)
	await physics_frames(20)
	await use(_first(board), "the whiteboard")
	board._pick(2)
	board.stroke(Vector2(100, 100), Vector2(900, 400))
	var inked := board.inked()
	check(inked > 2000, "a long line left only %d dots" % inked)
	for i: int in 400: # A busy drawing.
		board.stroke(Vector2(randf() * 1460, randf() * 610), Vector2(randf() * 1460, randf() * 610)) if i % 20 == 0 else board.stroke(Vector2(i * 3, 200 + sin(i * 0.2) * 90), Vector2(i * 3 + 3, 200 + sin(i * 0.2 + 0.2) * 90))
	inked = board.inked()
	var saved := String(board.capture())
	check(saved.length() < 60000, "the drawing takes %d letters in the save" % saved.length())
	board._pick(OfficeWhiteboard.ERASER)
	board.stroke(Vector2(0, 100), Vector2(1460, 100))
	check(board.inked() < inked, "the eraser does nothing")
	board._station.leave()
	board.wipe()
	equal(board.capture(), "", "a wiped board's save")
	board.restore(saved)
	equal(board.inked(), inked, "dots after coming back")
	check(not board.is_processing(), "the board works while nobody draws")


func test_mouse_reaches_the_board() -> void:
	await _enter()
	var board := _prop("Whiteboard") as OfficeWhiteboard
	game.player.place(board.to_global(Vector3(0, 0.02, 1.4)), 0.0, 0.0)
	await physics_frames(2)
	_first(board).use(game.player)
	await get_tree().create_timer(Player.STATION_SECONDS + 0.2).timeout
	var middle := get_viewport().get_visible_rect().size / 2.0
	var found := board._board_at(middle)
	check(found.distance_to(Vector2(OfficeWhiteboard.DOTS) / 2.0) < 25.0, "the middle of the view is at %s" % found)


func test_copier_copies_warms_up_and_jams() -> void:
	await _enter()
	var copier := _prop("Copier") as OfficeCopier
	var hands := Hands.of(game.player)
	game.player.place(copier.to_global(Vector3(0, 0.02, 0.8)), copier.global_rotation.y, 0.0)
	hands.take(OfficeSheet.of_document("office_machines/seating_plan"))
	equal(copier._lid_handle.prompt, "Put the seating plan on the glass", "the lid's words")
	copier._lid_handle.use(game.player)
	equal(hands.item, null, "in hand after using the glass")
	check(copier.copy(), "the copier would not start")
	check(not copier.copy(), "the copier started twice")
	await wait_until(func() -> bool: return not copier.busy, 9.0, "the first copy")
	equal(copier.pages.size(), 1, "pages in the tray")
	copier._take.use(game.player)
	check(hands.item is OfficeSheet, "no page in hand")
	equal((hands.item as OfficeSheet).generation, 1, "how many times it was copied")
	hands.discard()
	copier._lid_handle.use(game.player)
	check(Hands.has(self, "sheet:office_machines/seating_plan"), "the original was lost")
	hands.discard()
	# Anything small can go on the glass.
	hands.take(OfficeItems.make("stapler"))
	copier._lid_handle.use(game.player)
	check(copier.copy(), "the copier refused a stapler")
	await wait_until(func() -> bool: return not copier.busy, 9.0, "the copy of a stapler")
	check(copier.print_queue(), "the queue would not print")
	await wait_until(func() -> bool: return not copier.busy, 9.0, "the page from the queue")
	equal(copier.pages.size(), 2, "pages in the tray later")
	copier.copies = OfficeCopier.JAM_EVERY - 1
	copier.copy()
	await wait_until(func() -> bool: return copier.jammed, 9.0, "a jam")
	check(not copier.copy(), "it copies while jammed")
	copier._door_handle.use(game.player)
	await wait_until(func() -> bool: return Hands.has(self, "paper_ball"), 2.0, "the jammed page")
	check(not copier.jammed, "still jammed")


func test_phones_dial_ring_and_keep_messages() -> void:
	await _enter()
	var phone := _prop("CornerPhone") as DeskPhone
	var other := _prop("OfficePhones_1_2") as DeskPhone
	equal(other.extension, 112, "extension of the second office")
	check(phone.has_message(), "no message is waiting")
	phone._station.use(game.player)
	await get_tree().create_timer(0.7).timeout
	check(phone._tone != null, "no dial tone")
	for key: String in ["1", "1", "2"]:
		phone.press_key(key)
	await wait_until(other.is_ringing, 2.0, "the other phone to ring")
	phone._station.leave()
	check(not other.is_ringing(), "it rings after hanging up")
	phone._station.use(game.player)
	phone.press_key("0")
	check(phone.dialed == "0", "0 was not dialed")
	await wait_until(func() -> bool: return phone._voice != null and phone._voice.is_speaking(), 5.0, "the mailbox")
	check(not phone.has_message(), "the lamp still blinks")
	phone._station.leave()
	check(not phone._voice.is_speaking(), "it talks after hanging up")
	equal(phone.capture(), true, "remembered as heard")
	for number: String in OfficeItems.data().phones:
		for id: String in OfficeItems.data().phones[number].lines:
			check(not Voice.text_of("office_machines/" + id).is_empty(), "%s says nothing" % number)


func test_projector_shows_slides_only_while_on() -> void:
	await _enter()
	var projector := _prop("Projector") as MeetingProjector
	var screen := _prop("MeetingScreen") as MeetingScreen
	var idle := screen.get_child_count(true)
	screen.pull(true, true)
	projector.switch(true)
	check(projector._sheet != null and screen._slide != null and screen._slide.visible, "nothing on the screen")
	for node: Node in projector.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == "Take the clicker":
			(node as Interactable).use(game.player)
	game.player.place(projector.to_global(Vector3(0.8, 0.0, 1.0)))
	var hands := Hands.of(game.player)
	check(Hands.has(self, "clicker"), "the clicker was not taken")
	hands.item.on_use.call(game.player)
	equal(projector.slide, 1, "slide after a click")
	var board := _prop("Whiteboard")
	game.player.place(board.to_global(Vector3(0, 0.02, 1.4)), 0.0, 0.0)
	await physics_frames(20)
	await look_at_point(board.to_global(Vector3(0, 1.5, 0)))
	check(game.player.target != null and game.player.target.prompt == "Raise the screen", "the board can be used through the screen")
	projector.switch(false)
	await get_tree().process_frame
	check(projector._sheet == null and projector.find_children("*", "SubViewport", true, false).is_empty(), "it draws while off")
	equal(screen.get_child_count(true), idle, "parts of the screen while off")


func test_paper_thrown_in_the_bin_counts() -> void:
	await _enter()
	var bin := _prop("CornerBin") as PaperBin
	var hands := Hands.of(game.player)
	hands.take(OfficeSheet.blank())
	hands.item.on_use.call(game.player)
	check(Hands.has(self, "paper_ball"), "the sheet did not crumple")
	hands.discard()
	# Let go above the rim, so that this does not depend on aim.
	var ball := Hands.Dropped.new(PaperBall.new())
	game.floors.floor_root.add_child(ball)
	ball.global_position = bin.to_global(Vector3(0.02, 0.8, 0))
	var flight := PaperBall.Flight.new()
	flight.from = bin.to_global(Vector3(3, 0, 0))
	ball.add_child(flight)
	await wait_until(func() -> bool: return bin.total == 1, 3.0, "the paper to go in")
	var balls := 0
	hands.take(PaperBall.new())
	game.player.place(bin.to_global(Vector3(-2.5, 0.02, 0.0)), 0.0, 0.0)
	await look_at_point(bin.global_position + Vector3.UP * 1.2)
	hands.item.on_use.call(game.player)
	balls = game.floors.floor_root.find_children("Dropped*", "RigidBody3D", true, false).size()
	check(balls >= 1 and hands.item == null, "nothing was thrown")
	bin.restore([4, 9])
	equal(bin.capture(), [4, 9], "the count")


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	game.player.place(game.elevator.global_position + Vector3(0, 0.02, 3.0), PI, 0.0)
	await physics_frames(2)


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")


func _prop(id: String) -> Node3D:
	return _props().get_node(id) as Node3D


func _first(prop: Node) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable


func _prompts(prop: Node) -> Array[String]:
	var found: Array[String] = []
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if not node.is_queued_for_deletion():
			found.append((node as Interactable).prompt)
	return found
