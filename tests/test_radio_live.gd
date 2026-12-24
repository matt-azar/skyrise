extends TestSuite
## The live room's instruments and tape loop, and the radio station's lobby.


func test_every_instrument_answers_its_keys() -> void:
	await _arrive()
	var vibes := _prop("LiveVibraphone") as LiveInstrument
	vibes.played.use(game.player)
	equal(vibes.call(&"bar_for", KEY_Q), 60, "the bar under Q")
	equal(vibes.call(&"bar_for", KEY_2), 61, "the bar under 2")
	equal(vibes.call(&"bar_for", KEY_4), -1, "between E and F")
	await _stroke(KEY_T)
	check(_ringing(vibes) == 1, "the vibraphone is silent")
	await press(&"left")
	equal(vibes.call(&"bar_for", KEY_Q), 59, "the bar under Q after moving down")
	await _leave()
	var bass := _prop("LiveBass") as LiveInstrument
	bass.played.use(game.player)
	await _stroke(KEY_A)
	await _stroke(KEY_V)
	check(_ringing(bass) == 2, "the bass did not sound two strings")
	equal(bass.call(&"pitch_of", [1, 2, 0.5]), 35.0, "two steps up the A string")
	await _leave()
	var drums := _prop("LiveDrumKit") as LiveInstrument
	drums.played.use(game.player)
	for code: Key in [KEY_SPACE, KEY_S, KEY_W, KEY_A, KEY_Q, KEY_D, KEY_F, KEY_J, KEY_K]:
		await _stroke(code)
	equal(_ringing(drums), 9, "drum sounds")
	await _stroke(KEY_R)
	check(drums.get(&"keeping"), "nobody keeps time")
	await _stroke(KEY_R)
	check(not drums.get(&"keeping"), "the time will not stop")
	await _leave()


func test_theremin_follows_the_hands() -> void:
	await _arrive()
	var theremin := _prop("LiveTheremin") as LiveInstrument
	theremin.played.use(game.player)
	var tone: AudioStreamPlayer3D = theremin.get(&"_tones")[0]
	await _hold([&"right", &"forward"], 0.6)
	check(tone.playing, "the theremin is silent")
	var low := tone.pitch_scale
	await _hold([&"right"], 0.7)
	check(tone.pitch_scale > low * 1.1, "moving right did not raise the pitch")
	theremin.set(&"scale_mode", 1)
	var note: float = theremin.call(&"pitch_at", 0.55)
	check(posmod(roundi(note), 12) in [0, 2, 4, 7, 9] and absf(note - roundf(note)) < 0.1, "%.2f is outside five notes" % note)
	await _leave()
	await wait_until(func() -> bool: return not tone.playing or tone.volume_db < -25.0, 2.0, "the theremin to fade")


func test_tape_loop_layers_and_the_extra_note() -> void:
	await _arrive()
	var deck := _prop("LiveLoopDeck") as LiveLoopDeck
	var vibes := _prop("LiveVibraphone") as LiveInstrument
	var bass := _prop("LiveBass") as LiveInstrument
	vibes.played.use(game.player)
	await _stroke(KEY_TAB)
	equal(deck.state, LiveLoopDeck.State.ARMED, "after the pedal")
	await _stroke(KEY_T)
	equal(deck.state, LiveLoopDeck.State.FIRST, "after the first note")
	await get_tree().create_timer(0.9).timeout
	await _stroke(KEY_TAB)
	equal(deck.state, LiveLoopDeck.State.PLAYING, "after closing the loop")
	check(deck.length > 0.79 and deck.length < 2.0, "a loop of %.2f seconds" % deck.length)
	await _leave()
	deck.tap()
	bass.perform([1, 0, 0.9])
	deck.tap()
	equal(deck.layers.size(), 2, "layers")
	deck.tap()
	deck.tap()
	equal(deck.layers.size(), 2, "layers after an empty one")
	await wait_until(func() -> bool: return not deck.extra.is_empty(), 9.0, "a note nobody played")
	equal(deck.extra[1], "vibes", "who played it")
	var saved: Variant = JSON.parse_string(JSON.stringify(deck.capture()))
	deck.erase()
	check(deck.layers.is_empty() and deck.extra.is_empty() and not deck.is_processing(), "the tape was not erased")
	deck.restore(saved)
	equal(deck.state, LiveLoopDeck.State.STOPPED, "after loading")
	deck.run()
	bass.hush(1)
	await get_tree().create_timer(deck.length + 0.2).timeout
	check(_ringing(bass) > 0, "the tape does not play the bass")
	deck.run()
	check(not deck.is_processing(), "a stopped tape is working")
	deck.erase()
	var drums := _prop("LiveDrumKit") as LiveInstrument
	drums.call(&"keep_time", true)
	deck.tap()
	vibes.perform([69, 0.5])
	deck.tap()
	equal(deck.length, 2.5, "a loop that fits the drums' bar")
	drums.call(&"keep_time", false)


func test_live_room_things() -> void:
	await _arrive()
	var stool := _prop("LiveStoolFourth")
	stool.call(&"spin", 2.0)
	check(stool.call(&"is_turning"), "the stool is still")
	var screen := _prop("LiveScreenA") as Node3D
	var stood := screen.global_position
	game.player.place(screen.to_global(Vector3(0, 0.02, -1.2)))
	await physics_frames(2)
	_handles(screen)[0].use(game.player)
	await get_tree().create_timer(1.0).timeout
	check(screen.global_position.distance_to(stood) > 0.1, "the screen did not roll")
	check(absf(screen.global_position.y - stood.y) < 0.01, "the screen left the floor")
	var curtain := _prop("LiveCurtainW")
	_handles(curtain)[0].use(game.player)
	check(curtain.get(&"drawn"), "the curtain is open")
	var air := RadioAir.on(game.floors.floor_root)
	if air != null:
		var sign_lamp := _prop("LiveSilence")
		air.set_carrier(true)
		air.set_switch(RadioAir.Channel.MIC, true)
		check(sign_lamp.call(&"is_lit"), "SILENCE is dark with the microphones open")
		air.set_switch(RadioAir.Channel.MIC, false)
		check(not sign_lamp.call(&"is_lit"), "SILENCE stays lit")


func test_lobby_book_phone_and_wheel() -> void:
	await _arrive()
	var book := _prop("LobbyGuestBook") as Prop
	var station := _station(book)
	station.use(game.player)
	for letter: String in "Matt E":
		await _stroke(OS.find_keycode_from_string(letter) if letter != " " else KEY_SPACE, letter)
	equal(game.player.station, station, "still at the book")
	await _stroke(KEY_ENTER)
	equal((book.get(&"signed") as Array).size(), 1, "signatures")
	equal(book.get(&"signed")[0][0], "Matt E", "the signature")
	await _leave()
	station.use(game.player)
	equal(book.get(&"signed")[1][0], "Ivy", "who signed next")
	await _leave()
	var phone := _prop("LobbyPhone")
	phone.call(&"ring")
	check(phone.call(&"is_ringing"), "the phone does not ring")
	_handles(phone)[0].use(game.player)
	check(not phone.call(&"is_ringing"), "the phone rings on")
	_handles(phone)[0].use(game.player)
	var wheel := _prop("LobbyWheel") as Node3D
	game.player.place(wheel.to_global(Vector3(0, 0.02, 1.2)))
	wheel.call(&"spin", 3.0, game.player)
	await wait_until(func() -> bool: return not wheel.is_processing(), 8.0, "the wheel to stop")
	var tote := _prop("LobbyTote")
	var before: int = tote.get(&"callers")
	_handles(tote)[0].use(game.player)
	equal(tote.get(&"callers"), before + 1, "callers")


func test_lobby_dial_awards_and_umbrella() -> void:
	await _arrive()
	var dial := _prop("LobbyDial")
	var station := _station(dial)
	station.use(game.player)
	dial.call(&"turn_by", 101.0 - float(dial.get(&"tuned")))
	await wait_until(func() -> bool: return int(dial.get(&"playing")) == 4, 3.0, "Elevator 101")
	check(absf(float(dial.get(&"tuned")) - 101.1) < 0.1, "the dial did not settle on the station")
	await _leave()
	equal(dial.get(&"playing"), -1, "playing after leaving")
	check(not dial.is_processing(), "the dial works while nobody turns it")
	var awards := _prop("LobbyAwards")
	_named(awards, "Open the case").use(game.player)
	_named(awards, "Take the award").use(game.player)
	check(Hands.has(awards, "award"), "the award is not in hand")
	_named(awards, "Put it back").use(game.player)
	check(not Hands.has(awards, "award"), "the award was not put back")
	var stand := _prop("LobbyCoats")
	_handles(stand)[0].use(game.player)
	var umbrella := Hands.of(game.player).item
	umbrella.on_use.call(game.player)
	equal(umbrella.verb, "Close", "an open umbrella")
	_handles(stand)[0].use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after hanging it up")
	equal(_prop("LobbyMail").find_children("*", "Document", true, false).size(), 8, "letters")


func _arrive() -> void:
	await start_game()
	await ride_to(52)


func _prop(id: String) -> Node:
	return game.floors.floor_root.get_node("Generated/Props/" + id)


func _station(prop: Node) -> PropStation:
	return prop.find_children("*", "PropStation", true, false)[0] as PropStation


func _handles(prop: Node) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if not node is Seat:
			found.append(node as Interactable)
	return found


func _named(prop: Node, prompt: String) -> Interactable:
	for handle: Interactable in _handles(prop):
		if handle.prompt == prompt:
			return handle
	check(false, "nothing says " + prompt)
	return null


func _ringing(instrument: LiveInstrument) -> int:
	var pool: Array = instrument.get(&"_pool")
	return pool.filter(func(speaker: AudioStreamPlayer3D) -> bool: return speaker.playing).size()


func _stroke(code: Key, letter := "") -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _hold(actions: Array[StringName], seconds: float) -> void:
	for action: StringName in actions:
		Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	for action: StringName in actions:
		Input.action_release(action)


func _leave() -> void:
	await press(&"leave")
	await physics_frames(2)
	equal(game.player.station, null, "station after leaving")
