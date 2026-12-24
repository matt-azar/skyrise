extends TestSuite
## The Merrow House's library and the study behind its bookcase.


func test_haunted_study_busts_open_the_bookcase() -> void:
	var door := await _go_to("StudyBookcase", Vector3(0, 0, 1.6)) as HauntedStudyBookcase
	if door == null:
		return
	var busts := get_tree().get_nodes_in_group(HauntedStudyBust.GROUP)
	equal(busts.size(), 4, "busts")
	for bust: HauntedStudyBust in busts:
		check(not bust.is_suited(), bust.who + " starts out suited")
	for bust: HauntedStudyBust in busts:
		check(not door.is_open, "the bookcase opened early")
		var turns := 0
		while not bust.is_suited() and turns < HauntedStudyBust.STEPS:
			bust.turn()
			turns += 1
			await get_tree().create_timer(0.7).timeout
		check(bust.is_suited(), bust.who + " never got suited")
	await wait_until(func() -> bool: return door.is_open, 3.0, "the bookcase to open")
	door.close(true)
	check(not door.is_open, "the bookcase did not close")
	door._handle.use(game.player)
	check(door.is_open, "the easy book did not open it")


func test_haunted_study_books_can_be_read() -> void:
	if await _go_to("StudyBookcase", Vector3(0, 0, 1.6)) == null:
		return
	var readers := game.floors.floor_root.find_children("*", "HauntedStudyReader", true, false)
	check(readers.size() >= 13, "only %d books to read" % readers.size())
	for found: Node in readers:
		var reader := found as HauntedStudyReader
		if reader is HauntedStudyDaybook.Book:
			continue
		reader.use(game.player)
		check(reader.player != null, "could not open " + reader.text)
		var pages := (reader.data.pages as Array).size()
		equal(pages % 2, 0, "pages left over in " + reader.text)
		while (reader.spread + 1) * 2 < pages:
			if not reader._is_moving():
				check(reader.turn(1), "a page of %s did not turn" % reader.text)
			await get_tree().process_frame
		for page: int in reader._sheets:
			var words := reader._sheets[page].get_child(0) as DocumentPage
			await get_tree().process_frame
			check(words.column.size.y <= words.size.y - DocumentPage.MARGIN * 1.2, "page %d of %s runs over" % [page, reader.text])
		reader.leave()
		await get_tree().create_timer(0.05).timeout


func test_haunted_study_papers_fit() -> void:
	if await _go_to("StudyBookcase", Vector3(0, 0, 1.6)) == null:
		return
	for found: Node in game.floors.floor_root.find_children("*", "Document", true, false):
		var paper := found as Document
		if not paper.text.begins_with("haunted_study/"):
			continue
		for page: int in (paper.data.pages as Array).size():
			var sheet := DocumentPage.new(paper.data, page)
			add_child(sheet)
			await get_tree().process_frame
			await get_tree().process_frame
			check(sheet.column.size.y <= sheet.size.y - DocumentPage.MARGIN * 1.2, "page %d of %s runs over: %d of %d" % [page, paper.text, sheet.column.size.y, sheet.size.y])
			sheet.queue_free()


func test_haunted_study_day_book_knows() -> void:
	var desk := await _go_to("StudyDaybook", Vector3(0, -0.79, 1.4)) as HauntedStudyDaybook
	if desk == null:
		return
	await wait_until(func() -> bool: return desk.lines().size() > 0, 5.0, "a first line")
	check(String(desk.lines()[0]).contains("library"), "it does not know where the player is")
	HauntedHouse.of(desk).tell(&"rested", {"spirit": "pip"})
	check(String(desk.lines()[-1]).contains("Pip"), "it missed Pip")
	equal(HauntedStudyDaybook.name_of("65/Generated/Props/MusicPlayerPiano2/Station"), "player piano", "a thing's name")
	desk.book.use(game.player)
	equal(desk.book.data.pages.size() % 2, 0, "pages left over")
	desk.book._live = 0.0
	await physics_frames(4)
	check(desk.book._said > 1, "nothing more was written while reading")
	desk.book.leave()


func test_haunted_study_strongbox() -> void:
	var safe := await _go_to("StudySafe", Vector3(0, 0, 1.0)) as HauntedStudySafe
	if safe == null:
		return
	safe._station.use(game.player)
	for number: int in [1, 2, 3]:
		safe.mark = number
		safe.set_number()
	await get_tree().create_timer(0.8).timeout
	check(not safe.is_open, "any numbers open it")
	for number: int in HauntedStudySafe.NUMBERS:
		while safe.mark != number:
			safe.turn(1)
		safe.set_number()
	check(safe.is_open, "the right numbers did not open it")
	await get_tree().create_timer(1.2).timeout
	safe._take.use(game.player)
	check(Hands.has(safe, "haunted_deed"), "the deed is not in hand")
	var news: Array = []
	HauntedHouse.of(safe).news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	var fire := _props().get_node(^"StudyFireplace") as HauntedStudyFire
	fire._feed(game.player)
	check(&"deed_burned" in news and not Hands.has(safe, "haunted_deed"), "the deed did not burn")
	var saved: Variant = safe.capture()
	safe.restore([false, true])
	safe.restore(saved)
	check(safe.is_open and not safe.has_deed, "the strongbox forgot")


func test_haunted_study_things_work() -> void:
	var tower := await _go_to("StudyTower", Vector3(0, 0, 1.0)) as HauntedStudyTower
	if tower == null:
		return
	for i: int in 3:
		tower.crank()
		await wait_until(func() -> bool: return not tower._moving, 4.0, "the crank")
	equal(tower.stage, 3, "blocks of floors")
	tower.restore(12)
	tower.crank()
	await wait_until(func() -> bool: return not tower._moving, 6.0, "the top")
	check(tower._cap.visible, "the tower has no top")
	tower.crank()
	await wait_until(func() -> bool: return not tower._moving, 6.0, "the way down")
	equal(tower.stage, 0, "floors after letting it down")
	var offers := _props().get_node(^"StudyOffers") as HauntedStudyOffers
	offers.answer()
	await wait_until(func() -> bool: return offers.answered == 1, 4.0, "the stamp")
	var slate := _props().get_node(^"StudySlate") as HauntedStudySlate
	equal(slate.answer(1), ["ADELAIDE", "SIT WITH HER"], "the slate's first hint")
	var globe := _props().get_node(^"StudyGlobe") as HauntedStudyGlobe
	globe.spin()
	await wait_until(func() -> bool: return not globe.is_processing(), 14.0, "the globe to stop")
	check(Captions.showing(self).contains("Merrow"), "the globe stopped somewhere else")
	var periscope := _props().get_node(^"StudyPeriscope") as HauntedStudyPeriscope
	periscope._station.use(game.player)
	await physics_frames(3)
	equal(HauntedHouse.of(periscope).place_of(periscope._station.view.global_position - Vector3.UP * 2.0), "yard", "where the periscope looks from")
	periscope._station.leave()
	var cabinet := _props().get_node(^"StudyCabinet") as HauntedStudyDrawers
	for i: int in cabinet.drawers.size():
		cabinet.slide(i, true)
	equal(cabinet.capture(), 511, "drawers open")
	var flier := _props().get_node(^"StudyFlier") as HauntedStudyFlier
	var was := flier.position
	flier.fly()
	await wait_until(func() -> bool: return not flier.is_flying, 9.0, "the book to land")
	check(flier.position.distance_to(was) > 0.4, "the book went nowhere")
	var tubes := _props().get_node(^"StudyTubes") as HauntedStudySpeaking
	equal(tubes.line(0), "haunted_study/upstairs_1", "who answers")
	HauntedHouse.of(tubes).rest("adelaide")
	equal(tubes.line(0), "haunted_study/upstairs_3", "who answers when she is at rest")


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")


## Loads the house and stands the player in front of a prop of this area.
func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(66)
	var prop := _props().get_node_or_null(NodePath(id)) as Node3D
	check(prop != null, "no " + id + " on level 66")
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(66) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(3)
	return prop
