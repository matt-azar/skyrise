extends RomeSuite
## The Capitol: Caesar's chair, the storm over it, the vote, the daggers and the portents.

const LEVEL := 32


func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


## Stands the player at a place in the room's own coordinates.
func _at(x: float, z: float, up := 0.0) -> void:
	game.player.place(Vector3(x, Building.elevation(LEVEL) + up + 0.03, z))
	await physics_frames(4)


## Esc, and time for the eyes to come back to where the player stands.
func _leave() -> void:
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _listen(news: Array[StringName]) -> void:
	rome().news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))


func test_rome_capitol_ides() -> void:
	var chair := await enter("CapitolChair", LEVEL) as RomeCapitolChair
	var news: Array[StringName] = []
	_listen(news)
	await _at(0, -10.4, 0.1)
	var seat := chair.get_node(^"Station") as PropStation
	await use(seat, "Caesar's chair")
	equal(game.player.station, seat, "sitting in Caesar's chair")
	await wait_until(func() -> bool: return chair._asking, 15.0, "the first petition")
	await press(&"fire")
	check(chair.reading, "not reading the paper")
	await _key(KEY_1)
	check(not chair.reading, "still reading")
	var first := chair._cloaks[0].position
	await _key(KEY_2)
	await wait_until(func() -> bool: return chair.at == 1, 5.0, "an answer")
	equal(chair.answers[0], "grant", "the first answer")
	await wait_until(func() -> bool: return chair._stage.min() == 1, 5.0, "every cloak to sit up")
	check(chair._cloaks[0].position != first, "Brutus's cloak has not moved")
	await wait_until(func() -> bool: return chair._asking, 15.0, "the second petition")
	await _leave()
	equal(game.player.station, null, "standing up")
	check(not (chair._gloom.visible or chair._lap.visible), "something is left over from the session")
	var saved: Variant = JSON.parse_string(JSON.stringify(chair.capture()))
	chair.restore({"at": 0, "answers": []})
	chair.restore(saved)
	equal(chair.at, 1, "petitions answered after coming back")
	await use(seat, "the chair again")
	for i: int in range(1, 6):
		await wait_until(func() -> bool: return chair._asking and chair.at == i, 20.0, "petition %d" % (i + 1))
		await _key(KEY_1 if i == 5 else (KEY_2 if i == 3 else KEY_3))
	await wait_until(func() -> bool: return rome().has_played("3.1"), 60.0, "the session to end")
	equal(game.player.station, null, "out of the chair")
	check(not game.player.frozen, "the player cannot move")
	check(&"ides" in news, "no news of the Ides")
	var mantle := await enter("CapitolMantle") as RomeCapitolMantle
	equal(mantle.where, int(RomeCapitolMantle.FALLEN), "where the mantle is")
	check((await enter("CapitolBlades") as RomeCapitolBlades).here, "no daggers on the step")
	equal((rome().memory[RomeCapitol.NIGHTS] as Array).size(), 1, "performances entered")
	var kept: Variant = mantle.capture()
	await _at(1.3, -10.6, 0.36)
	await use(_find(mantle, "Take up"), "the mantle")
	equal(mantle.where, int(RomeCapitolMantle.FOLDED), "the mantle, taken up")
	mantle.restore(kept)
	equal(mantle.where, int(RomeCapitolMantle.FALLEN), "the mantle, restored")


func test_rome_capitol_papers_follow_the_session() -> void:
	var chair := await enter("CapitolChair", LEVEL) as RomeCapitolChair
	var record := await enter("CapitolRecord") as RomeCapitolRecord
	chair.answers.assign(["grant", "refuse", "wave", "grant", "refuse", "refuse"])
	chair._keep_record(true)
	rome().tell(&"ides", {})
	check(JSON.stringify(record.data.pages).contains("Constant."), "the clerk missed the last answer")
	var register := await enter("CapitolRegister") as RomeCapitolRegister
	check(JSON.stringify(register.data.pages[-1]).contains("Caesar was constant"), "tonight is not in the register")
	await _at(3.55, -13.55)
	await use(register, "the register")
	register.page = 1
	await _key(KEY_SPACE)
	equal(register.heard, 1, "accents heard")
	await _leave()
	await _at(3.98, -7.1)
	await use(record, "the record")
	await _leave()
	# The pages made here are not in the test of all documents.
	var portents := await enter("CapitolPortents") as RomeCapitolPortents
	for round_: int in 2:
		for number: int in (register.data.pages as Array).size():
			await _fits(register.data, number)
		for number: int in (portents.data.pages as Array).size():
			await _fits(portents.data, number)
		await _fits(record.data, 0)
		for i: int in 5:
			chair._keep_record(true)
		rome().tell(&"ides", {})
		for id: String in ["thunder", "lion", "hand", "men", "owl"]:
			RomeCapitol.saw(portents, id)


func _fits(data: Dictionary, number: int) -> void:
	var page := DocumentPage.new(data, number)
	add_child(page)
	await get_tree().process_frame
	await get_tree().process_frame
	var used := page.column.get_combined_minimum_size().y + DocumentPage.MARGIN
	check(used <= page.size.y - DocumentPage.MARGIN * 1.4, "%s page %d needs %d of %d" % [data.name, number + 1, used, page.size.y])
	page.queue_free()


func test_rome_capitol_thunder() -> void:
	var star := await enter("CapitolStar", LEVEL) as RomeCapitolStar
	var oculus := await enter("CapitolOculus") as RomeCapitolOculus
	var here := star.get_node(^"Station") as PropStation
	await _at(0, -7.6)
	await use(here, "the star")
	await wait_until(func() -> bool: return star._wait <= 0.0, 3.0, "the first moment")
	await press(&"fire")
	equal(star.bared, 0, "lightning through closed shutters")
	await _leave()
	await _at(-2.45, -6.95)
	await use(_find(oculus, "Haul"), "the chain")
	check(oculus.is_open and oculus._rain.emitting, "the shutters did not open")
	oculus.restore({"open": false})
	oculus.restore(JSON.parse_string(JSON.stringify({"open": true})))
	check(oculus.is_open, "the shutters forgot")
	await _at(0, -7.6)
	await use(here, "the star again")
	for i: int in 3:
		await wait_until(func() -> bool: return star._wait <= 0.0, 5.0, "a lull")
		await press(&"fire")
	equal(star.struck, 1, "times struck")
	await wait_until(func() -> bool: return rome().has_played("1.3"), 6.0, "scene 1.3")
	check(RomeCapitol.seen(star).has("thunder"), "the tempest is not in the book")


func test_rome_capitol_vote() -> void:
	var table := await enter("CapitolVote", LEVEL) as RomeCapitolVote
	await _at(-3.98, -6.75)
	table.motion = 1
	table._show()
	await use(_find(table, "Take a white"), "the white pebbles")
	check(Hands.has(table, "rome_pebble"), "no pebble in hand")
	await use(table._drop, "the urn")
	await wait_until(func() -> bool: return table.ayes >= 0, 15.0, "the count")
	equal(table.ayes, 12, "ayes")
	check(table._verdict.text.contains("by one pebble"), "the wrong verdict: " + table._verdict.text)
	equal(table._whites.multimesh.instance_count + table._blacks.multimesh.instance_count, 23, "pebbles on the tray")
	var saved: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.restore({})
	table.restore(saved)
	equal(table.ayes, 12, "ayes after coming back")
	await wait_until(func() -> bool: return _find(table, "Turn up") != null, 2.0, "the board")
	await use(table._next, "the board")
	equal(table.motion, 2, "the next motion")
	equal(table.ayes, -1, "a fresh motion")


func test_rome_capitol_stain() -> void:
	var stain := await enter("CapitolStain", LEVEL) as RomeCapitolStain
	var basin := await enter("CapitolBasin") as RomeCapitolBasin
	await _at(-1.55, -11.3, 0.36)
	await use(_find(stain, "Scrub"), "the stain, with bare hands")
	equal(stain.amount, 1.0, "the stain")
	await use(_find(basin, "Use"), "the basin")
	check(Hands.has(basin, "rome_sponge"), "no sponge")
	for i: int in 3:
		await use(_find(stain, "Scrub"), "the stain")
	await use(_find(basin, "Use"), "the basin again")
	equal(basin.dirt, 3, "what came out of the sponge")
	for i: int in 3:
		await use(_find(stain, "Scrub"), "the stain")
	equal(stain.amount, 0.0, "a clean floor")
	equal(stain.washed, 1, "times washed")
	stain.restore(stain.capture())
	equal(stain.amount, 1.0, "the stain on the next visit")
	equal(stain.washed, 1, "times washed, restored")
	var saved: Variant = basin.capture()
	basin.restore({})
	basin.restore(saved)
	equal(basin.dirt, 3, "the water, restored")


func test_rome_capitol_daggers() -> void:
	var case := await enter("CapitolCapsaBrutus", LEVEL) as RomeCapitolCapsa
	var board := await enter("CapitolRest") as RomeCapitolRest
	await _at(-3.75, -10.2)
	await use(_find(case, "Open"), "the scroll case")
	await get_tree().create_timer(0.7).timeout
	await use(_find(case, "Take the dagger"), "the dagger")
	check(Hands.has(case, "rome_dagger"), "no dagger")
	await _at(6.75, -6.5)
	await use(_find(board, "Look"), "the board")
	check(board.full, "the board is not full")
	board.restore({"full": false})
	board.restore(JSON.parse_string("{\"full\": true}"))
	check(board.full, "the board forgot")
	case.restore({"open": true, "taken": true})
	await get_tree().process_frame
	check(case.taken, "two of the same dagger")
	board.restore({"full": false})
	case.restore({"open": true, "taken": true})
	await get_tree().process_frame
	await get_tree().process_frame
	check(not case.taken, "the dagger is lost for good")
	var other := await enter("CapitolCapsaClerk") as RomeCapitolCapsa
	await _at(5.1, -6.5)
	await use(_find(other, "Open"), "the clerk's case")
	await get_tree().create_timer(0.7).timeout
	await use(_find(other, "Read"), "the scroll")
	check(game.player.station != null, "not reading")
	await _leave()


func test_rome_capitol_portents() -> void:
	var lion := await enter("CapitolLion", LEVEL) as RomeCapitolLion
	await _at(-6.6, -8.4)
	await use(lion._gaze, "the lion")
	check(RomeCapitol.seen(lion).has("lion"), "the lion was not noticed")
	await _at(5, 5)
	await wait_until(func() -> bool: return lion.place == 1, 8.0, "the lion to go by")
	lion.restore({"place": 0})
	equal(lion.place, 0, "the lion, restored")
	var hand := await enter("CapitolHand") as RomeCapitolHand
	await _at(1.95, -12.0, 0.36)
	await use(_find(hand, "Light"), "the hand")
	check(hand.burning, "the hand is out")
	await use(_find(hand, "Take"), "the burning hand")
	check(RomeCapitol.seen(lion).has("hand"), "the hand was not noticed")
	hand.restore(JSON.parse_string(JSON.stringify(hand.capture())))
	check(hand.burning, "the hand forgot")
	await use(_find(hand, "Let go"), "letting go")
	check(not hand.burning, "the hand still burns")
	var lantern := await enter("CapitolLantern") as RomeCapitolLantern
	await _at(-1.95, -12.0, 0.36)
	await use(_find(lantern, "Light"), "the lantern")
	await wait_until(func() -> bool: return RomeCapitol.seen(lion).has("men"), 8.0, "the men in fire")
	lantern.restore(JSON.parse_string(JSON.stringify(lantern.capture())))
	check(lantern.lit, "the lantern forgot")
	await use(_find(lantern, "Put out"), "putting it out")
	var clock := await enter("CapitolClock") as RomeCapitolClock
	clock.restore({"hour": 11})
	await _at(-6.35, -6.6)
	await use(_find(clock, "Turn"), "the clock")
	equal(clock.hour, 12, "the hour")
	game.player.yaw = -PI / 2.0
	await wait_until(func() -> bool: return clock.has_owl, 8.0, "the owl")
	await _at(-4.9, -7.6)
	await look_at_point(clock.to_global(RomeCapitolClock.PERCH + Vector3(0, 0.25, 0.05)))
	await wait_until(func() -> bool: return RomeCapitol.seen(lion).has("owl"), 4.0, "the owl to be noticed")
	clock.restore(JSON.parse_string(JSON.stringify(clock.capture())))
	check(clock.has_owl, "the owl was forgotten")
	var book := await enter("CapitolPortents") as RomeCapitolPortents
	check(JSON.stringify(book.data.pages[-1]).contains("4 of 5"), "the count is off")
	await _at(-3.55, -13.55)
	await use(book, "the book of portents")
	await _leave()


func test_rome_capitol_door() -> void:
	var door := await enter("CapitolDoor", LEVEL) as RomeCapitolDoor
	await _at(0.1, -6.9)
	await use(_find(door, "Push"), "the bronze door")
	check(door.is_open, "the door is shut")
	await get_tree().create_timer(1.6).timeout
	await _at(0.0, -6.2)
	await use(_find(door, "Pull"), "a petition")
	equal(door.pulled, 1, "petitions pulled")
	door.restore({})
	check(not door.is_open, "still open")
	door.restore({"open": true, "pulled": 3.0})
	check(door.is_open and door.pulled == 3, "the door forgot")
	await _at(-0.2, -6.7)
	await use(_find(door, "Close"), "closing it")
	check(not door.is_open, "the door is open")
