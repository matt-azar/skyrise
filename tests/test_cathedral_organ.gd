extends CathedralSuite
## The great organ, played as a visitor would: keys, stops, pistons, the book, a lesson, the recorder and the wind.

const TEN: Array[int] = [36, 43, 48, 52, 55, 60, 64, 67, 72, 76]


func _console() -> CathedralOrganConsole:
	var console := await enter("OrganConsole", 77) as CathedralOrganConsole
	check(console != null, "the console has no script")
	return console


func _sit(console: CathedralOrganConsole) -> void:
	await stand(console, Vector3(0.0, 0.01, 1.35))
	await use(console.station_here, "the keys")
	check(console.station_here.in_use(), "not sitting at the organ")


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await frames(2)


func _tap(code: Key) -> void:
	await _key(code, true)
	await _key(code, false)


func frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _leave() -> void:
	await press(&"leave")
	await frames(2)


func _listen(heard: Array) -> Callable:
	var listener := func(what: StringName, about: Dictionary) -> void: heard.append([what, about])
	cathedral().news.connect(listener)
	return listener


func test_cathedral_organ_keys_and_couplers() -> void:
	var console := await _console()
	var heard: Array = []
	var listener := _listen(heard)
	await _sit(console)
	console.draw_all(["open_diapason", "swell_to_great", "rohr_flute"])
	await _key(KEY_Z, true)
	check(console.is_held(2, 48), "Z does not play C on the great")
	check(console.keys[2].is_down(48) and console.keys[3].is_down(48), "the coupler does not move the swell's key")
	check(console.engine.is_sounding(2, 48), "it is silent")
	await _key(KEY_Z, false)
	check(not console.is_held(2, 48) and not console.keys[3].is_down(48), "the key stayed down")
	check(heard.any(func(one: Array) -> bool: return one[0] == &"organ_note" and one[1] == {"note": 48, "down": true}), "nobody was told of the note")
	await _tap(KEY_UP)
	equal(console.manual, 3, "the manual after Up")
	await _tap(KEY_RIGHT)
	await _key(KEY_Q, true)
	check(console.is_held(3, 72), "an octave up is not there")
	await _key(KEY_Q, false)
	await _tap(KEY_A)
	await _key(KEY_X, true)
	check(console.is_held(0, 38), "the feet do not play D")
	await _key(KEY_X, false)
	await _tap(KEY_A)
	await _tap(KEY_DOWN)
	await _tap(KEY_SPACE)
	await _key(KEY_SPACE, true)
	await _tap(KEY_B)
	check(console.is_held(2, 55), "Space does not hold a note")
	await _key(KEY_SPACE, false)
	check(not console.is_held(2, 55), "Space did not let it go")
	await _leave()
	check(not console.station_here.in_use(), "cannot leave")
	cathedral().news.disconnect(listener)


func test_cathedral_organ_stops_and_pistons() -> void:
	var console := await _console()
	await _sit(console)
	await _tap(KEY_BACKSPACE)
	equal(console.drawn.size(), 0, "stops after cancel")
	await _tap(KEY_F9)
	check(console.drawn.size() > 15, "the last piston is not the full organ")
	await _tap(KEY_F2)
	var flutes := console.drawn.size()
	check(flutes > 0 and flutes < 10, "the first piston")
	console._use_control("stop:voix_celeste", Vector2.ZERO)
	console._use_control("set", Vector2.ZERO)
	await _tap(KEY_F3)
	await _tap(KEY_BACKSPACE)
	await _tap(KEY_F3)
	equal(console.drawn.size(), flutes + 1, "stops on the piston that was set")
	for step: int in 12:
		await _tap(KEY_HOME)
	equal(console.crescendo, 12, "the crescendo pedal")
	check(console.with_crescendo().size() > 20 and console.drawn.size() == flutes + 1, "the crescendo changed the knobs or added nothing")
	console.set_crescendo(0)
	console.set_swell(0.3)
	var state: Variant = JSON.parse_string(JSON.stringify(console.capture()))
	console.draw_all([])
	console.restore(state)
	equal(console.drawn.size(), flutes + 1, "stops kept")
	check(is_equal_approx(console.swell, 0.3), "the swell was not kept")
	await _leave()


## Every knob, button and page can be clicked from the bench, and so can the middle of each keyboard.
func test_cathedral_organ_mouse() -> void:
	var console := await _console()
	await _sit(console)
	await get_tree().create_timer(1.5).timeout
	var camera := get_viewport().get_camera_3d()
	var window := get_viewport().get_visible_rect().size # Square in tests, but on a screen at least 16 to 10.
	for spot: Dictionary in console._controls:
		var node: Node3D = spot.node
		if String(spot.what).begins_with("shoe"):
			continue
		var at := camera.unproject_position(node.global_position)
		check(absf(at.x - window.x / 2.0) < window.y * 0.8 and absf(at.y - window.y / 2.0) < window.y / 2.0, "%s is out of the picture" % spot.what)
		equal(String(console._control_under(at).get("what", "")), String(spot.what), "what the mouse finds")
		if String(spot.what).begins_with("stop:") and spot.what != "stop:nameless":
			check(not console._describe(spot).is_empty(), "%s says nothing" % spot.what)
	for d: int in [1, 2, 3]:
		var under := console._key_under(camera.unproject_position(console.keys[d].to_global(console.keys[d].top(60, 0.012))))
		check(under.size() > 1 and under[0] == d and under[1] == 60, "the mouse misses C on the " + CathedralOrganConsole.NAMES[d])
	await _leave()


## Each piece in the book is there, and one plays, moves keys and stops, and puts the player's stops back.
func test_cathedral_organ_plays_itself() -> void:
	var console := await _console()
	for id: String in CathedralOrganConsole.OPENINGS:
		check(ResourceLoader.exists(CathedralOrganConsole.PICTURES + id + ".webp"), "no page " + id)
		if id in ["contents", "own"]:
			continue
		var data := CathedralOrganRoll.piece(id)
		check(not data.is_empty() and not String(data.title).is_empty(), "no piece " + id)
		for change: Array in data.stops:
			for stop: String in change[1]:
				check(not CathedralOrganStops.one(stop).is_empty(), "%s asks for the stop %s" % [id, stop])
	var heard: Array = []
	var listener := _listen(heard)
	console.draw_all(["voix_celeste"])
	console.turn_to(CathedralOrganConsole.OPENINGS.find("hundredth"))
	console.push("play")
	check(console.roll.mode == CathedralOrganRoll.Mode.PLAY, "it does not play")
	var moved := false
	for i: int in 240:
		await frames(1)
		moved = moved or range(36, 97).any(func(note: int) -> bool: return console.keys[2].is_down(note))
	check(moved, "no key moved")
	check(console.drawn.size() > 1, "no stop was drawn for it")
	console.roll.clock = float(console.roll.data.seconds) + 60.0
	await frames(3)
	equal(console.drawn.keys(), ["voix_celeste"], "the stops afterwards")
	equal(heard.filter(func(one: Array) -> bool: return one[0] == &"organ_piece").size(), 2, "news of the piece")
	check(console.engine.notes_of(2).is_empty(), "a key stayed down")
	cathedral().news.disconnect(listener)


func test_cathedral_organ_lesson() -> void:
	var console := await _console()
	cathedral().kept().erase("organ")
	await _sit(console)
	var lessons := 0
	for id: String in CathedralOrganConsole.OPENINGS:
		if CathedralOrganRoll.piece(id).has("learn"):
			lessons += 1
			check(console.learn_piece(id) and console.roll.wanted_note() >= 0, "the lesson %s does not begin" % id)
	equal(lessons, 8, "lessons")
	console.stop_roll()
	console.turn_to(CathedralOrganConsole.OPENINGS.find("toccata"))
	console.push("learn")
	check(console.roll.mode == CathedralOrganRoll.Mode.LEARN, "there is no lesson")
	await frames(40)
	var first := console.roll.wanted_note()
	check(console._lights[0].visible, "the next key is not lit")
	console.player_down(console.manual, first + 1)
	console.player_up(console.manual, first + 1)
	equal(console.roll.wanted_note(), first, "a wrong note went by")
	var steps := 0
	while console.roll.mode == CathedralOrganRoll.Mode.LEARN and console.roll.wanted_note() >= 0 and steps < 400:
		steps += 1
		var note := console.roll.wanted_note()
		console.player_down(console.manual, note)
		await frames(1)
		console.player_up(console.manual, note)
		await frames(2)
	for i: int in 600:
		if console.roll.mode == CathedralOrganRoll.Mode.REST:
			break
		await frames(1)
	check(console.roll.mode == CathedralOrganRoll.Mode.REST, "the lesson does not end")
	check(cathedral().has_kept("organ"), "the duty was not kept")
	await _leave()


func test_cathedral_organ_recorder() -> void:
	var console := await _console()
	await _sit(console)
	console.draw_all([CathedralOrganStops.division(2).stops[0].id])
	await _tap(KEY_F)
	check(console.recording, "not recording")
	await _tap(KEY_C)
	await _tap(KEY_V)
	await _tap(KEY_F)
	check(not console.recording and console.tape.size() >= 6, "nothing was recorded")
	var state: Variant = JSON.parse_string(JSON.stringify(console.capture()))
	console.tape = []
	console.restore(state)
	var played: Array = []
	var listener := _listen(played)
	await _tap(KEY_APOSTROPHE)
	for i: int in 200:
		await frames(1)
	var notes := played.filter(func(one: Array) -> bool: return one[0] == &"organ_note" and one[1].down).map(func(one: Array) -> int: return one[1].note)
	equal(notes, [52, 53], "the notes it repeats")
	cathedral().news.disconnect(listener)
	await _leave()


## The nameless stop tells the crypt what was played last, and without wind there is no sound.
func test_cathedral_organ_quiet_and_wind() -> void:
	var console := await _console()
	var heard: Array = []
	var listener := _listen(heard)
	console.stop_roll()
	console.draw_all([CathedralOrganStops.division(2).stops[0].id])
	console.draw_stop(CathedralOrganStops.NAMELESS, true)
	for note: int in [60, 62, 64]:
		console.player_down(2, note)
		await frames(2)
		console.player_up(2, note)
	console._since = CathedralOrganConsole.QUIET
	await frames(4)
	var quiet := heard.filter(func(one: Array) -> bool: return one[0] == &"organ_quiet")
	check(quiet.size() == 1 and quiet[0][1].notes == [60, 62, 64], "the echo was not asked: %s" % [quiet])
	console.draw_stop(CathedralOrganStops.NAMELESS, false)
	var was: Variant = cathedral().memory.get("wind")
	console.player_down(2, 60)
	cathedral().memory["wind"] = false
	cathedral().tell(&"wind", {"on": false})
	await get_tree().create_timer(6.0).timeout
	check(console.engine.pressure < 0.1, "the wind did not run out")
	check(not console.engine.is_sounding(2, 60) or console.engine.pressure < 0.1, "it sounds without wind")
	console.player_up(2, 60)
	cathedral().memory["wind"] = true
	cathedral().tell(&"wind", {"on": true})
	await get_tree().create_timer(4.0).timeout
	check(console.engine.pressure > 0.95, "the wind did not come back")
	if was == null:
		cathedral().memory.erase("wind")
	cathedral().news.disconnect(listener)


## Everything drawn and ten notes at once: the voices stay within what the players can hold.
func test_cathedral_organ_full() -> void:
	var console := await _console()
	console.engine.warm_up()
	console.draw_all((CathedralOrganStops.data().pistons.back() as Array)[1])
	console.set_crescendo(12)
	for i: int in 60:
		await frames(1)
	for note: int in TEN:
		console.press(2, note)
	console.press(0, 36)
	await get_tree().create_timer(0.5).timeout
	var voices := 0
	for place: int in 6:
		voices += console.engine.voices_in(place)
	check(voices > 20 and voices <= 160, "%d voices" % voices)
	print("  full organ: %d voices" % voices)
	for note: int in TEN:
		console.release(2, note)
	console.release(0, 36)
	console.set_crescendo(0)
	await get_tree().create_timer(3.5).timeout
	voices = 0
	for place: int in 6:
		voices += console.engine.voices_in(place)
	equal(voices, 0, "voices afterwards")


func test_cathedral_organ_fittings() -> void:
	var fittings := await enter("OrganFittings", 77) as CathedralOrganFittings
	fittings._switch.use(game.player)
	check(not fittings.is_on, "the lamp stayed on")
	fittings._switch.use(game.player)
	var metronome := await enter("OrganMetronome", 77) as CathedralOrganMetronome
	for i: int in 3:
		metronome._handle.use(game.player)
	equal(metronome.tempo, 2, "the metronome's tempo")
	metronome._handle.use(game.player)
	equal(metronome.tempo, -1, "the metronome after the last tempo")


## Every rank of pipes loads and has a recording near each key.
func test_cathedral_organ_ranks() -> void:
	for id: String in CathedralOrganEngine.all_ranks():
		var rank := load(CathedralOrganEngine.FOLDER + id + ".tres") as CathedralOrganRank
		check(rank != null, "no rank " + id)
		if rank == null:
			continue
		equal(rank.pipes.size(), rank.keys.size(), "pipes of " + id)
		for pipe: AudioStreamWAV in rank.pipes:
			check(pipe.loop_mode == AudioStreamWAV.LOOP_FORWARD and pipe.get_length() > 0.5, "a pipe of %s does not go on" % id)


## What comes out of the speakers, with the echo of the nave: audible with one flute, and never clipped with
## everything drawn and ten notes and a pedal down. SKYRISE_ORGAN_WAV=FILE also writes it to listen to.
# At real speed: it measures sound.
func test_cathedral_organ_loudness() -> void:
	var console := await _console()
	await _sit(console)
	console.engine.warm_up()
	await wait_until(func() -> bool: return console.engine.is_ready(), 30.0, "the pipes")
	var ear := AudioEffectCapture.new()
	ear.buffer_length = 1.0
	AudioServer.add_bus_effect(0, ear)
	var all := PackedVector2Array()
	var full := (CathedralOrganStops.data().pistons.back() as Array)[1] as Array
	console.set_swell(1.0)
	var peaks: Array[float] = []
	var loud: Array[float] = []
	for part: Array in [[["rohr_flute"], 3, [60]], [["open_diapason", "stopped_diapason", "principal_4", "fifteenth", "mixture", "open_wood", "octave"], 2, [48, 55, 60, 64]], [full, 2, TEN]]:
		console.draw_all(part[0])
		await get_tree().create_timer(0.3).timeout
		ear.clear_buffer()
		for note: int in part[2]:
			console.press(part[1], note)
		if part[1] == 2:
			console.press(0, 36)
		var peak := 0.0
		var sum := 0.0
		var count := 0
		for i: int in 90:
			if i == 60:
				for note: int in part[2]:
					console.release(part[1], note)
				console.release(0, 36)
			await get_tree().create_timer(0.05).timeout
			var got := ear.get_buffer(ear.get_frames_available())
			all.append_array(got)
			for sample: Vector2 in got:
				var most := maxf(absf(sample.x), absf(sample.y))
				peak = maxf(peak, most)
				if i > 20 and i < 60:
					sum += sample.length_squared() / 2.0
					count += 1
		peaks.append(peak)
		loud.append(linear_to_db(sqrt(sum / maxi(count, 1)) + 1e-9))
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	await _leave()
	print("  organ: peaks %s, loudness %s dB" % [peaks, loud])
	check(peaks[2] < 0.99 and peaks[2] > 0.3, "the full organ peaks at %.2f" % peaks[2])
	check(loud[0] > -48.0 and loud[0] < -14.0, "one flute is %.1f dB" % loud[0])
	check(loud[2] > loud[1] and loud[1] > loud[0] + 3.0, "more stops are not louder: %s" % [loud])
	var file := OS.get_environment("SKYRISE_ORGAN_WAV")
	if not file.is_empty():
		var bytes := PackedByteArray()
		for sample: Vector2 in all:
			bytes.append_array(PackedFloat32Array([sample.x, sample.y]).to_byte_array())
		FileAccess.open(file, FileAccess.WRITE).store_buffer(bytes)
