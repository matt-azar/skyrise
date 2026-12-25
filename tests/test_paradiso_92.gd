extends FinaleSuite
## Level 92, Jupiter: writing a word on the page, the wing that comes of it, and what is in the margins.


func _key(code: Key, letter := "") -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	event.pressed = true
	Input.parse_input_event(event)
	await physics_frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await physics_frames(2)


func _begin_writing() -> P92Speech:
	var speech := act() as P92Speech
	game.player.place(speech.to_global(Vector3(0, 0.05, 21.0)), 0.0, -0.15)
	await physics_frames(4)
	await use(speech.writing, "the well")
	await physics_frames(12)
	check(speech.writing.in_use(), "writing did not begin")
	check(speech.player_at().y > -0.3, "fell through the page: %s" % speech.player_at())
	return speech


func test_a_word_becomes_the_way() -> void:
	await start_finale(92)
	# From the gate down to the page on foot.
	var back := gate_to(91)
	game.player.place(back.to_global(Vector3(0, 0.1, 1.4)), back.global_rotation.y + PI, 0.0)
	await physics_frames(20)
	check(act().player_at().y > 8.0 and game.player.is_on_floor(), "nothing to stand on behind the gate: %s" % act().player_at())
	await walk(9.0)
	var down := act().player_at()
	check(down.y < 4.0 and down.y > -0.5 and down.z < 36.0 and game.player.is_on_floor(), "the slope does not lead down to the page: %s" % down)
	var speech := await _begin_writing()
	for letter: String in ["M", "e", "r", "c", "u"]:
		await _key(OS.find_keycode_from_string(letter.to_upper()), letter)
	await _key(KEY_BACKSPACE)
	await _key(KEY_Y, "y")
	equal(speech.draft, "Mercy", "what was typed")
	await _key(KEY_ENTER)
	check(not act().is_done(), "the way was open before the eagle lowered its wing")
	await wait_until(func() -> bool: return act().is_done(), 60.0, "the eagle's wing")
	check(not speech.writing.in_use(), "the player is still held at the page")
	equal(Facts.value(P92Speech.FACT, ""), "Mercy", "the word that is kept")
	await wait_until(func() -> bool: return not speech.is_busy(), 10.0, "the end of the act")
	# Up the wing on foot, steering by its middle.
	game.player.place(speech.to_global(P92Speech.way_at(-1.0) + Vector3(0, 0.3, 1.5)), 0.0, 0.0)
	Input.action_press(&"forward")
	for i: int in 90:
		var here := speech.player_at()
		if here.z < -43.0:
			break
		var ahead := P92Speech.way_at(here.z - 3.0) - here
		game.player.rotation.y = atan2(-ahead.x, -ahead.z)
		await physics_frames(12)
	Input.action_release(&"forward")
	check(speech.player_at().z < -42.0 and speech.player_at().y > 15.0, "the wing does not carry to the gate: %s" % speech.player_at())
	# Who falls off is put back on it.
	var middle := P92Speech.way_at(-24.0)
	game.player.place(speech.to_global(middle + Vector3.UP * 0.4), 0.0, 0.0)
	await physics_frames(30)
	game.player.place(speech.to_global(middle + Vector3(12.0, -1.5, 0)), 0.0, 0.0)
	await physics_frames(150)
	check(absf(speech.player_at().y - middle.y) < 1.2, "fell off the wing and stayed down: %s" % speech.player_at())
	check(not game.player.frozen, "the player can't move after a fall")
	await walk_through(gate_to(93))
	# And back: the wing still lies there, and the word still stands.
	await go_to(92)
	speech = act() as P92Speech
	equal(speech.word, "Mercy", "the word on the page after coming back")
	check(speech.clock >= P92Speech.END, "the eagle is gone after coming back")
	await end_finale()


func test_any_word_will_do() -> void:
	await start_finale(92)
	var speech := await _begin_writing()
	# Escape leaves, and nothing is written.
	speech.type("x")
	await _key(KEY_ESCAPE)
	await physics_frames(6)
	check(not speech.writing.in_use(), "Escape does not leave the page")
	equal(speech.word, "", "a word that was not finished")
	# Letters of every sort become places for birds. What no font has becomes a star.
	for text: String in ["i", "WWWWWWWWWWWWWWWWWWWWWWWW", "ß?!…", "Ελλάδα", "мир", "正義", "…", "\u00a0", "🦅"]:
		var letters := P92Letters.of(text, Lettering.font("garamond"), P92Speech.FIELD, 12288)
		check(letters.places.size() < 16000, "%s takes %d birds" % [text, letters.places.size()])
		check(not letters.places.is_empty() or text == "\u00a0", "no birds for " + text)
		for at: Vector3 in letters.places:
			if absf(at.x) > P92Speech.FIELD.x * 0.51 or absf(at.y) > P92Speech.FIELD.y * 0.51:
				check(false, "%s goes beyond its field: %s" % [text, at])
				break
	# Far too long is cut, and nothing at all gives the first word of the page.
	speech = await _begin_writing()
	for i: int in 40:
		speech.type("a")
	equal(speech.draft.length(), P92Speech.MOST, "the longest word")
	speech.draft = ""
	await _key(KEY_ENTER)
	equal(speech.word, P92Speech.DEFAULT, "the word when none is written")
	await wait_until(func() -> bool: return act().is_done(), 60.0, "the eagle's wing")
	await end_finale()


func test_the_margins() -> void:
	await start_finale(92)
	var margins := prop("margins") as P92Margins
	for i: int in 5:
		margins.touch_word(game.player, i)
	await physics_frames(10)
	check(margins.lit.count(true) == 5, "a word in the margin did not light")
	for i: int in 6:
		margins.touch_soul(game.player, i)
		await physics_frames(4)
	var snail := prop("snail") as P92Snail
	snail.touch()
	await physics_frames(30)
	check(snail.hidden > 0.0, "the snail did not draw in")
	# Whoever leaves the book is put back on it.
	game.player.place(act().to_global(Vector3(0, -30, 0)), 0.0, 0.0)
	await physics_frames(60)
	var here := act().player_at()
	check(here.y > -1.0 and absf(here.x) < 20.0, "fell out of the book: %s" % here)
	await go_to(93)
	await go_to(92)
	margins = prop("margins") as P92Margins
	check(margins.lit.count(true) == 5, "the words in the margin went out")
	await end_finale()
