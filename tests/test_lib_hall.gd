extends LibSuite
## The Reading Room and its gallery.

const NIGHT_BOOK := "test_night"
const LOW_FLOOR := 0
const HIGH_FLOOR := 1


## A book of our own, so that the night reader's test doesn't depend on the catalog.
func add_test_book(id := NIGHT_BOOK) -> void:
	var chapters: Array = []
	for i: int in 8:
		chapters.append({"title": "Chapter %d" % (i + 1), "paragraphs": Array(range(14)).map(func(k: int) -> String: return "The lamp at the end of the table was lit, and it was the only one. ".repeat(5) + "%d." % k)})
	LibBooks.all()[id] = {"id": id, "title": "The Lamp", "author": "Pym, A.", "year": 1911, "mark": "A 999", "case": "", "kind": "words", "cloth": "#22355c", "size": [0.14, 0.21, 0.04], "subjects": [], "note": "", "source": ""}
	LibPages._texts[id] = {"entry": LibBooks.all()[id], "front": ["THE LAMP", "by A. Pym"], "chapters": chapters}


func clean_up() -> void:
	LibBooks.all().erase(NIGHT_BOOK)
	LibPages._texts.erase(NIGHT_BOOK)
	await super()


func through_json(state: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(state))


func test_lib_hall_lamps() -> void:
	var lamps := await enter("HallLamps") as LibHallLamps
	equal(lamps.lit.size(), 24, "lamps")
	await stand_on(LOW_FLOOR, -14.0, 9.1)
	var chains := lamps.find_children("*", "Interactable", true, false)
	var before := lamps.lit[5]
	await use(chains[5] as Interactable, "a chain")
	equal(lamps.lit[5], not before, "the lamp after one pull")
	lamps.pull(3)
	lamps.set_lit(4, true)
	check(lamps._light.visible and lamps._light.position.distance_to(lamps.place_of(4)) < 0.4, "the real light is not at the last lamp")
	lamps.pull(4)
	check(not lamps._light.visible, "a light without a lamp")
	var kept: Variant = through_json(lamps.capture())
	var was := lamps.lit.duplicate()
	lamps.pull(9)
	lamps.restore(kept)
	equal(lamps.lit, was, "lamps after a save")


func test_lib_hall_every_chair_is_at_its_number() -> void:
	var night := await enter("HallNight") as Node3D
	for i: int in 48:
		var chair := night.get_parent().get_node_or_null("HallChair%02d" % (i + 1)) as Node3D
		check(chair != null, "no chair %d" % (i + 1))
		if chair == null:
			continue
		var table := night.get_parent().get_node("HallTable%d" % (i / 8 + 1)) as Node3D
		var label := table.find_children("*", "Label3D", true, false)[i % 8] as Label3D
		equal(label.text, str(i + 1), "the number at a place")
		check(label.global_position.distance_to(chair.global_position + Vector3.UP * 0.76) < 0.5, "chair %d is far from its number" % (i + 1))


func test_lib_hall_a_book_on_the_table() -> void:
	var chair := await enter("HallChair06") as Node3D
	add_test_book()
	await stand(chair, Vector3(0.7, 0, 0))
	var seat := chair.find_children("*", "Seat", true, false)[0] as Seat
	game.player.sit(seat)
	await physics_frames(3)
	Hands.of(game.player).take(LibVolume.make(NIGHT_BOOK, chair))
	game.player.pitch = deg_to_rad(-50)
	await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(seat.eye()) < 0.1, 2.0, "sitting down")
	await physics_frames(3)
	var dropped := Hands.of(game.player).put_down()
	await get_tree().create_timer(0.8).timeout
	check(absf(dropped.global_position.y - (chair.global_position.y + 0.77)) < 0.06, "the book is not on the table but at %.2f" % (dropped.global_position.y - chair.global_position.y))
	dropped.queue_free()
	game.player.stand()


func test_lib_hall_book_rest() -> void:
	var rest := await enter("HallRest1") as LibHallRest
	add_test_book()
	Hands.of(game.player).take(LibVolume.make(NIGHT_BOOK, rest))
	var put := rest.find_children("*", "Interactable", true, false)[0] as Interactable
	put.use(game.player)
	check(rest.volume != null and Hands.of(game.player).item == null, "the book is not on the rest")
	put.use(game.player)
	check(rest.volume == null and Hands.has(rest, "book"), "the book did not come back")
	Hands.of(game.player).discard()


func test_lib_hall_fires() -> void:
	for id: String in ["HallFireWest", "HallFireEast"]:
		var fire := await enter(id) as LibHallFire
		await stand(fire, Vector3(0, 0, 2.0))
		if fire.lit:
			fire.set_lit(false)
		await use(prompted(fire, "Light the fire"), "the match")
		check(fire.lit, "it did not light")
		await wait_until(func() -> bool: return fire.heat > 0.9, 5.0, "the fire to catch")
		check(fire._glow.visible and fire._sheets.visible, "a fire that can't be seen")
		await use(prompted(fire, "Put a log"), "the basket")
		fire.restore(through_json(fire.capture()))
		check(fire.lit, "lost by a save")
		await use(prompted(fire, "Bank the fire"), "banking it")
		await wait_until(func() -> bool: return fire.heat <= 0.01, 5.0, "the fire to go out")


func test_lib_hall_chandeliers() -> void:
	var board := await enter("HallSwitch") as Node3D
	await stand(board, Vector3(0, -1.3, 0.8))
	await use(prompted(board, "Put out"), "the switch")
	await get_tree().create_timer(0.6).timeout
	for lamp: Node in get_tree().get_nodes_in_group(LibHallChandelier.GROUP):
		check(not (lamp as LibHallChandelier).is_lit(), "a chandelier is still lit")
	equal(get_tree().get_nodes_in_group(LibHallChandelier.GROUP).size(), 2, "chandeliers")
	var kept: Variant = through_json(board.call("capture"))
	board.call("_show", true)
	board.call("restore", kept)
	equal(board.get("on"), false, "the switch after a save")
	board.call("_show", true)


func test_lib_hall_clock_never_strikes() -> void:
	var clock := await enter("HallClock") as LibHallClock
	await stand_on(HIGH_FLOOR, 0.0, 3.0)
	await use(prompted(clock, "Wind the clock"), "the crank")
	check(clock.going, "it does not go")
	var hands := clock._hands[1].rotation.z
	await wait_until(func() -> bool: return clock._hands[1].rotation.z != hands, 4.0, "the hands to move")
	clock.minute = LibHallClock.LAST - 0.01
	await wait_until(func() -> bool: return clock.minute == LibHallClock.LAST, 4.0, "half a minute to midnight")
	clock.restore(through_json(clock.capture()))
	equal(clock.minute, LibHallClock.LAST, "the time after a save")
	await stand_on(LOW_FLOOR, -15.0, 2.6) # Under the gallery, where it can't be seen.
	game.player.yaw = PI / 2.0
	await wait_until(func() -> bool: return not clock.going, 14.0, "it to fall back unseen")
	equal(clock.minute, LibHallClock.FIRST, "minutes to midnight")


func test_lib_hall_newspapers() -> void:
	var rack := await enter("HallNewspapers") as LibHallNewspapers
	check(rack.papers.size() >= 6, "only %d newspapers" % rack.papers.size())
	for paper: Dictionary in rack.papers:
		var picture := load(LibHallNewspapers.FOLDER % paper.id) as Texture2D
		check(picture != null, "no picture of " + String(paper.id))
		if picture != null:
			check(picture.get_height() >= 1600, "%s is too small to read" % paper.id)
		check(String(paper.date).right(4).to_int() < 1931, "too new: " + String(paper.date))
	await stand(rack, Vector3(-0.9, 0, 1.0))
	await use(rack._handles[1], "a newspaper")
	check(rack._station.in_use() and rack._sheet.visible and rack.showing == 1, "it is not on the slope")
	var far := rack._away
	rack.lean(-0.5)
	check(rack._away < far, "it did not come nearer")
	await key(KEY_ESCAPE)
	await get_tree().process_frame
	check(not rack._station.in_use() and rack._hung[1].visible, "it was not hung up")


func test_lib_hall_dictionary() -> void:
	var stand_ := await enter("HallDictionary") as LibHallDictionary
	await stand(stand_, Vector3(0, 0, 0.9))
	await use(prompted(stand_, "Look up a word"), "the dictionary")
	check(LibHallWords.count() > 17000, "only %d words" % LibHallWords.count())
	equal(stand_.word, LibHallWords.of_today(), "the word it lies open at")
	for letter: Key in [KEY_L, KEY_A, KEY_N, KEY_T, KEY_E, KEY_R, KEY_N]:
		await key(letter)
	equal(stand_.word, "lantern", "the word that was typed")
	await key(KEY_ENTER)
	for letter: Key in [KEY_R, KEY_E, KEY_A, KEY_D]:
		await key(letter)
	check(stand_._leaf.also.size() > 0, "reading leads nowhere")
	await key(KEY_1)
	equal(stand_.word, LibHallWords.see_also("read")[0], "where the first number leads")
	await key(KEY_DOWN)
	equal(LibHallWords.place_of(stand_.word), LibHallWords.place_of(LibHallWords.see_also("read")[0]) + 1, "the next word")
	for letter: Key in [KEY_Z, KEY_Z, KEY_Q]:
		await key(letter)
	check("not in it" in stand_._strip.text, "it says it has zzq")
	await key(KEY_ESCAPE)
	await get_tree().process_frame
	check(not stand_._station.in_use(), "still at the dictionary")


func test_lib_hall_dictionary_is_in_order() -> void:
	LibHallWords.finish()
	for i: int in range(1, LibHallWords.count()):
		if LibHallWords.at(i - 1) >= LibHallWords.at(i):
			check(false, "%s stands before %s" % [LibHallWords.at(i - 1), LibHallWords.at(i)])
			break
	for day: String in LibHallWords._days:
		check(LibHallWords.has(day), "no entry for a word of the day, " + day)


func test_lib_hall_night_reader() -> void:
	var night := await enter("HallNight") as LibHallNight
	add_test_book()
	var library_ := library()
	library_.memory["last_read"] = {"id": NIGHT_BOOK, "place": {"chapter": 1, "block": 3, "at": 0, "size": 1}}
	# Watched, nothing changes.
	await stand_on(LOW_FLOOR, 13.8, 7.1)
	game.player.yaw = PI / 2.0
	game.player.pitch = deg_to_rad(-8)
	await get_tree().create_timer(1.5).timeout
	check(night.book != NIGHT_BOOK, "it changed under the player's eyes")
	game.player.yaw = -PI / 2.0
	await wait_until(func() -> bool: return night.book == NIGHT_BOOK, 4.0, "the reader to take up the book")
	var pages := LibPages.new(NIGHT_BOOK, 1, night)
	check(pages.page_of(night.place) > pages.page_of(library_.memory.last_read.place) + 3, "the reader is not ahead")
	check(not night._slip.text.is_empty(), "no note")
	var place := night.place
	night.restore(through_json(night.capture()))
	equal(pages.page_of(night.place), pages.page_of(place), "the page after a save")
	# Sitting across from it
	library_.memory.erase("stamps")
	var seat := night._seat_of("HallChair25")
	game.player.sit(seat)
	await wait_until(func() -> bool: return library_.has_stamp("night"), 9.0, "the stamp")
	game.player.stand()
	library_.memory.erase("last_read")


func test_lib_hall_shh() -> void:
	var quiet := await enter("HallShh") as LibHallShh
	var heard: Array[int] = [0]
	quiet.hushed.connect(func() -> void: heard[0] += 1)
	quiet._wait = 0.0
	await stand_on(LOW_FLOOR, -7.0, 5.0)
	game.player.yaw = -PI / 2.0
	Input.action_press(&"forward")
	await get_tree().create_timer(3.0).timeout
	equal(heard[0], 0, "hushed for walking")
	await stand_on(LOW_FLOOR, -7.0, 5.0)
	game.player.yaw = -PI / 2.0
	Input.action_press(&"sprint")
	await wait_until(func() -> bool: return heard[0] == 1, 4.0, "the shh")
	Input.action_release(&"sprint")
	Input.action_release(&"forward")
	check(quiet._wait > 30.0, "it comes too often")


func test_lib_hall_echo() -> void:
	var star := await enter("HallEcho", 1) as LibHallEcho
	await stand(star, Vector3(0, 0, -0.4))
	star.tries = 0
	await use(prompted(star, "Try the echo"), "the star")
	check(Captions.is_asking(star), "nothing to say")
	await key(KEY_1)
	check(not Captions.is_asking(star) and star.tries == 1, "no clap")
	await wait_until(func() -> bool: return not star._busy, 6.0, "the echo to end")
	await use(prompted(star, "Try the echo"), "the star again")
	await stand(star, Vector3(0, 0, -4.0))
	await get_tree().process_frame
	check(not Captions.is_asking(star), "it still asks after the player left")


func test_lib_hall_ladders() -> void:
	for storey: int in 2:
		for side: String in ["HallLadderWest", "HallLadderEast"]:
			var ladder := await enter(side + ("High" if storey == 1 else ""), storey) as LibLadder
			if ladder != null:
				for end: float in [-ladder.reach, ladder.reach]:
					ladder._car.position.x = end
					var foot := ladder._car.to_global(Vector3(0, 0, 0.98))
					await stand_on(storey, foot.x, foot.z)
					await physics_frames(8)
					check(Vector2(game.player.global_position.x - foot.x, game.player.global_position.z - foot.z).length() < 0.35, "no room at the foot of %s" % ladder.name)
