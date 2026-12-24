extends TestSuite
## The haunted house's parlor and music room, used the way a player would.

const LEVEL := 66


func test_haunted_parlor_board() -> void:
	var table := await _go_to("ParlorSeance", Vector3(0, 0, 1.15)) as HauntedSeanceTable
	if table == null:
		return
	var news := _listen(table)
	table._station.use(game.player)
	await settle()
	check(Captions._find(table)._choices.text.contains("anybody there"), "no questions are offered")
	await _key(KEY_4)
	equal(table.answer, "7", "how many are left")
	check(news.has(&"seance"), "no news of the séance")
	await wait_until(func() -> bool: return absf(table._planchette.position.x - float(table._places["7"][0])) < 0.002, 5.0, "the planchette to reach the 7")
	# Rested spirits aren't spoken for any more.
	var house := HauntedHouse.of(table)
	equal(table._answer_to(table._hear("Where is Tansy?")), "THIRTEEN PLACES", "a typed question about Tansy")
	equal(table._answer_to(table._hear("so where should i look")), "KITCHEN", "where, after asking about her")
	house.rest("tansy")
	equal(table._answer_to(table._hear("Tansy?")), "AT REST", "Tansy, once she is at rest")
	equal(table._answer_to({"topic": "count"}), "6", "how many are left then")
	for letter: Key in [KEY_C, KEY_A, KEY_T]:
		await _key(letter, letter + 32)
	equal(table.typed, "cat", "typed so far")
	await _key(KEY_ENTER)
	equal(table.answer, "WHICH ONE", "asked about the cat")
	await press(&"leave")
	check(not table._station.in_use(), "still at the board")
	# Every answer can be spelled on the board.
	var words := HauntedParlorArt.words()
	var said: Array = words.peace + words.heard.get("else")
	for question: Dictionary in words.questions:
		said += question.get("say", [])
	for id: String in words.wants:
		said += words.wants[id]
		check(HauntedHouse.data().spirits.has(id), "nobody is called " + id)
	for text: String in said:
		check(table._places.has(text) or Array(text.split("")).all(func(letter: String) -> bool: return letter == " " or table._places.has(letter)), "the board can't spell " + text)


func test_haunted_parlor_table_moves() -> void:
	var table := await _go_to("ParlorSeance", Vector3(0, 0, 1.15)) as HauntedSeanceTable
	if table == null:
		return
	table.tilt()
	await wait_until(func() -> bool: return absf(table._table.rotation.z) > 0.06, 5.0, "the table to lean")
	await wait_until(func() -> bool: return not table._tilting, 5.0, "the table to come down")
	check(table._table.transform.is_equal_approx(Transform3D.IDENTITY), "the table did not come back level")
	table.knock()
	table.knock()
	equal(table.knocks, 2, "knocks counted")
	await wait_until(func() -> bool: return table.knocks == 0, 3.0, "the table to answer")
	# Back turned, the trumpet goes up. Looked at, it falls.
	game.player.place(table.to_global(Vector3(0, 0.02, 2.2)), table.global_rotation.y + PI)
	table._alone = 4.9
	await wait_until(table.aloft, 4.0, "the trumpet to rise unseen")
	game.player.place(table.to_global(Vector3(0, 0.02, 2.2)), table.global_rotation.y)
	await wait_until(func() -> bool: return not table.aloft(), 6.0, "the trumpet to fall when seen")
	check(table._floaters[0].node.transform.is_equal_approx(table._floaters[0].rest), "the trumpet missed its place")


func test_haunted_parlor_cabinet() -> void:
	var cabinet := await _go_to("ParlorCabinet", Vector3(0, 0, 1.2)) as HauntedTrickCabinet
	if cabinet == null:
		return
	check(not cabinet._handles[0].enabled, "a lever can be pulled through the curtain")
	cabinet._curtain.use(game.player)
	await get_tree().create_timer(1.3).timeout
	cabinet._panel_handle.use(game.player)
	check(cabinet.revealed and cabinet._handles[0].enabled, "the levers are still hidden")
	var table := HauntedSeanceTable.near(cabinet)
	var news := _listen(cabinet)
	for lever: Interactable in cabinet._handles:
		lever.use(game.player)
	equal(cabinet.pulled.size(), 6, "levers pulled")
	check(table.aloft() or table._floaters[1].aloft, "the trumpet lever hoisted nothing")
	check(table._tilting, "the table lever did nothing")
	await wait_until(func() -> bool: return news.has(&"knock"), 6.0, "something to answer the sixth lever")
	var saved: Variant = cabinet.capture()
	cabinet.restore({"open": false, "revealed": false})
	cabinet.restore(saved)
	check(cabinet.open and cabinet.revealed, "the cabinet forgot")


func test_haunted_parlor_amusements() -> void:
	var tarot := await _go_to("ParlorTarot", Vector3(0, 0, 1.0)) as HauntedTarot
	if tarot == null:
		return
	tarot._station.use(game.player)
	for i: int in 3:
		await wait_until(func() -> bool: return not tarot._busy, 4.0, "the cards")
		equal(tarot.step, i + 1, "cards turned")
		if i < 2:
			await press(&"fire")
	var who := String(HauntedParlorArt.words().cards[tarot.drawn[2]][3])
	check(not who.is_empty(), "the last card is about nobody")
	await press(&"fire")
	equal(Captions.showing(tarot), HauntedParlorArt.words().asks[who], "what the reading asks")
	await press(&"leave")
	var ball := _prop("ParlorBall") as HauntedCrystalBall
	var news := _listen(ball)
	ball._station.use(game.player)
	await wait_until(func() -> bool: return news.has(&"crystal"), 3.0, "the ball to clear")
	equal(ball.place, 0, "the first place seen")
	await press(&"right")
	equal(ball.place, 1, "the next place seen")
	await press(&"leave")
	await settle()
	equal(ball._window, null, "the ball's camera after leaving")
	var lantern := _prop("ParlorLantern") as HauntedMagicLantern
	lantern.set_lit(true)
	lantern.show_slide(2)
	lantern.work()
	check(lantern.lit and lantern.slide == 2 and lantern.moved, "the lantern shows no moving slide")
	var fire := _prop("ParlorFire") as HauntedParlorFire
	fire._handle.use(game.player)
	check(not fire.lit, "the fire can't be put out")
	fire._handle.use(game.player)
	HauntedParlorFire.turn_blue(fire, 5.0)
	await wait_until(func() -> bool: return fire._cold > 0.9, 5.0, "the fire to turn blue")
	var case := _prop("ParlorJewels")
	(case.get_node(^"Station") as PropStation).use(game.player)
	await press(&"right")
	equal(case.get("item"), 1, "the piece looked at")
	await press(&"leave")


func test_haunted_parlor_waltz() -> void:
	var piano := await _go_to("ParlorPiano", Vector3(0, 0, 2.3)) as HauntedWaltzPiano
	if piano == null:
		return
	# The strips are where they should be, and reachable once what hides them moves.
	var strips: Dictionary[int, HauntedWaltzStrip] = {}
	for strip: HauntedWaltzStrip in game.floors.floor_root.find_children("Strip*", "HauntedWaltzStrip", true, false):
		strips[strip.index] = strip
	equal(strips.size(), 6, "strips in the room")
	check(not strips[0]._handle.enabled and not strips[3]._handle.enabled, "a hidden strip can be taken")
	check(not strips[4]._handle.enabled and not strips[5]._handle.enabled, "a veiled strip can be taken without the lantern")
	_prop("ParlorMusicBox").call("set_open", true)
	_prop("ParlorMetronome").call("lift")
	(_prop("ParlorBust").find_children("*", "Interactable", false, false)[0] as Interactable).use(game.player)
	for i: int in [4, 5]:
		strips[i]._veil.forced = true
	await wait_until(func() -> bool: return range(6).all(func(i: int) -> bool: return strips[i]._handle.enabled), 6.0, "the strips to come within reach")
	for i: int in [3, 0, 5, 1, 4, 2]:
		strips[i]._handle.use(game.player)
	equal(piano.found, [3, 0, 5, 1, 4, 2] as Array[int], "strips on the desk")
	check(not strips[0].visible, "a strip is in two places")
	# In the wrong order she stops at the first wrong line.
	Engine.time_scale = 5.0
	piano.play_page()
	equal(piano._parts.size(), 1, "lines played before the wrong one")
	await wait_until(func() -> bool: return piano.mode == HauntedWaltzPiano.Mode.QUIET, 20.0, "her to stop")
	check(Captions.showing(piano).contains("Line 1"), "nothing says which line is wrong")
	check(not HauntedHouse.of(piano).is_rested("odile"), "the wrong order laid her to rest")
	# Sorted the way a player does it.
	piano._desk.use(game.player)
	await settle()
	for i: int in 6:
		while piano._row > piano.found.find(i):
			piano.move(-1)
		while piano._row < piano.found.find(i):
			piano.move(1)
		piano.lift()
		while piano._row > i:
			piano.move(-1)
		piano.lift()
	check(piano.is_in_order(), "the strips can't be put in order: %s" % [piano.found])
	var saved: Variant = piano.capture()
	piano.restore({"found": [2.0], "done": false})
	piano.restore(saved)
	check(piano.is_in_order(), "the order was forgotten")
	var news := _listen(piano)
	await press(&"leave")
	equal(piano.mode, HauntedWaltzPiano.Mode.FINALE, "after the page is right")
	await wait_until(func() -> bool: return HauntedHouse.of(piano).is_rested("odile"), 60.0, "her to finish and rest")
	Engine.time_scale = 1.0
	check(piano.is_done, "the waltz isn't done")
	check(news.has(&"waltz"), "no news of the waltz")


func test_haunted_parlor_music() -> void:
	var piano := await _go_to("ParlorPiano", Vector3(0, 0, 2.3)) as HauntedWaltzPiano
	if piano == null:
		return
	# Out of sight she plays alone, and stops when seen.
	game.player.place(piano.to_global(Vector3(0, 0.02, 2.3)), piano.global_rotation.y + PI)
	piano._rest = 0.0
	piano._alone = 3.9
	await wait_until(func() -> bool: return piano.mode == HauntedWaltzPiano.Mode.ALONE, 4.0, "her to play alone")
	game.player.place(piano.to_global(Vector3(0, 0.02, 2.3)), piano.global_rotation.y)
	await wait_until(func() -> bool: return piano.mode == HauntedWaltzPiano.Mode.QUIET, 4.0, "her to stop when seen")
	var quartet := _prop("ParlorQuartet") as HauntedQuartet
	for i: int in 4:
		quartet.play_a_little(i)
	quartet.play()
	check(quartet.playing, "the quartet won't play")
	var harp := _prop("ParlorHarp") as HauntedHarp
	harp._station.use(game.player)
	await _key(KEY_A)
	equal(harp.plucked, 1, "harp strings plucked")
	await press(&"leave")
	var glasses := _prop("ParlorGlasses") as HauntedSingingGlasses
	glasses._station.use(game.player)
	await _key(KEY_D, 0, false)
	await wait_until(func() -> bool: return glasses.singing[2] > 0.5, 3.0, "the third glass to sing")
	await press(&"leave")
	await wait_until(func() -> bool: return glasses.singing[2] < 0.01, 4.0, "the glass to fall quiet")
	var phonograph := _prop("ParlorPhonograph") as HauntedPhonograph
	phonograph.play(3)
	equal(phonograph.playing, 3, "the cylinder that plays")
	phonograph.stop()
	equal(phonograph.playing, -1, "after lifting the needle")
	var metronome := _prop("ParlorMetronome")
	metronome.call("set_going", false, true)
	check(not metronome.get("going"), "the metronome can't be stopped")
	await wait_until(func() -> bool:
		game.player.place(metronome.to_global(Vector3(0, -0.7, 1.4)), metronome.global_rotation.y + PI)
		return metronome.get("going"), 40.0, "the metronome to go on by itself")
	var drum := _prop("ParlorDrum")
	drum.call("beat")
	equal(drum.get("beats"), 1, "beats of the drum")


## Presses a key the way the keyboard does, and lets go of it if asked.
func _key(key: Key, letter := 0, let_go := true) -> void:
	for down: bool in ([true, false] if let_go else [true]):
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.unicode = letter if down else 0
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frames(2)


func _listen(from: Node) -> Array:
	var news: Array = []
	HauntedHouse.of(from).news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	return news


## Loads the house and stands the player in front of a prop of this area.
func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var prop := _prop(id)
	check(prop != null, "no %s on level %d" % [id, LEVEL])
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(LEVEL) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(3)
	return prop


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
