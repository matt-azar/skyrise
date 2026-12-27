extends TestSuite
## The Stardial, its wall boxes, the dance floor and the rest of the juke room.


func test_diner_juke_every_record() -> void:
	var sides := DinerJukeRecords.all()
	equal(sides.size(), 20, "sides")
	var total := 0
	for side: Dictionary in sides:
		var stream := Sounds.stream(DinerJukeRecords.SOUND + String(side.id))
		check(stream != null, "%s is missing" % side.id)
		if stream == null:
			continue
		check(not (stream as AudioStreamOggVorbis).loop, "%s repeats" % side.id)
		check(stream.get_length() > 85.0 and stream.get_length() < 155.0, "%s lasts %.0f s" % [side.id, stream.get_length()])
		total += FileAccess.get_file_as_bytes(Sounds.FOLDER + DinerJukeRecords.SOUND + String(side.id) + ".ogg").size()
		if side.has("tempo"):
			var last := DinerJukeRecords.time_of(DinerJukeRecords.find(side.id), float(side.beats))
			check(last <= stream.get_length() + 0.1, "%s counts beats after it ends" % side.id)
			check(DinerJukeSteps.DANCES.has(String(side.dance)), "nobody knows how to dance %s" % side.dance)
	check(total < 30000000, "the records take %d bytes" % total)
	equal(DinerJukeRecords.code(12), "J7", "the first side of record 7")
	equal(DinerJukeRecords.code(19), "K0", "the last side")
	for beat: float in [0.0, 3.25, 7.5, 40.75]: # Swing there and back
		check(absf(DinerJukeRecords.beat_at(0, DinerJukeRecords.time_of(0, beat)) - beat) < 0.001, "beat %.2f does not come back" % beat)
	equal(DinerJukeRecords.root_of("Bb7"), 1, "half steps from A to B flat")
	equal(DinerJukeRecords.root_of("F#7"), 9, "half steps from A to F sharp")


func test_diner_juke_dance_is_scored() -> void:
	for side: int in DinerJukeRecords.all().size():
		var about := DinerJukeRecords.side(side)
		if not about.has("dance"):
			check(not DinerJukeSteps.new(side, 0.0).has_steps(), "%s has steps without a beat" % about.id)
			continue
		var good := DinerJukeSteps.new(side, 0.0)
		var lazy := DinerJukeSteps.new(side, 0.0)
		var least := INF
		var before: Dictionary[int, float] = {}
		var seconds := 0.0
		while seconds < DinerJukeRecords.time_of(side, float(about.beats)):
			good.follow(seconds)
			lazy.follow(seconds)
			for step: Dictionary in good.steps.duplicate():
				if not step.done and float(step.at) <= seconds:
					check(good.step(step.to, seconds) > 0.8, "a step on the beat was not taken")
					least = minf(least, seconds - before.get(step.to, -9.0))
					before[step.to] = seconds
			seconds += 1.0 / 60.0
		check(good.hits > 40 and good.missed == 0, "%s: %d hits and %d missed" % [about.id, good.hits, good.missed])
		check(good.share() == 1.0 and lazy.share() == 0.0 and lazy.missed == good.hits, "%s is scored wrong" % about.id)
		check(least > 0.21, "%s wants the same step twice in %.2f s" % [about.id, least])
	var late := DinerJukeSteps.new(0, 0.0)
	late.follow(DinerJukeRecords.time_of(0, 6.0))
	var first := late.steps[0]
	equal(late.step(first.to, float(first.at) - 0.3), -1.0, "a step far too early")
	equal(late.fault, "Too early", "what was wrong")
	equal(late.step((int(first.to) + 1) % 4, first.at), -1.0, "the wrong step")
	equal(late.fault, "", "what was wrong with another step")
	check(late.step(first.to, float(first.at) + 0.1) > 0.4, "a step a little late")
	var slow := DinerJukeSteps.new(0, 0.0)
	slow.follow(float(first.at) - 1.0)
	var went_by := slow.steps[0]
	slow.follow(float(went_by.at) + 0.25)
	equal(slow.step(went_by.to, float(went_by.at) + 0.25), -1.0, "a step too late")
	equal(slow.fault, "Too late", "what was wrong")


# At real speed: records play on the sound card's clock.
func test_diner_juke_keys_queue_and_remember() -> void:
	await start_game()
	var box := _add("diner_juke_box", Vector3(0, 0, -1.6)) as DinerJukeBox
	var station := _station_of(box)
	await _settle()
	await use(station, "the jukebox")
	check(station.in_use(), "the jukebox was not used")
	await _press_key(KEY_7)
	equal(box.current, -1, "a number alone chose something")
	await _press_key(KEY_J)
	await _press_key(KEY_7)
	equal(box.current, 12, "J7")
	await _press_key(KEY_K)
	await _press_key(KEY_0)
	equal(box.queue, [19] as Array[int], "K0 is lined up")
	check(not box.select(19), "the same side was lined up twice running")
	await press(&"back")
	equal(box.chosen, 0, "moving down from the last side")
	await press(&"right")
	equal(box.chosen, 10, "moving across")
	await press(&"fire")
	equal(box.queue, [19, 10] as Array[int], "the queue")
	await press(&"leave")
	check(await wait_until(box.is_playing, 14.0, "the music"), "silence")
	var saved: Variant = JSON.parse_string(JSON.stringify(box.capture()))
	(saved as Dictionary)["at"] = 40.0
	box.queue_free()
	await physics_frames(2)
	var again := _add("diner_juke_box", Vector3(0, 0, -1.6)) as DinerJukeBox
	again.restore(saved)
	await physics_frames(3)
	equal(again.current, 12, "side after coming back")
	equal(again.queue, [19, 10] as Array[int], "queue after coming back")
	check(again.is_playing() and (again.capture() as Dictionary).at >= 40.0, "the music did not go on where it was")
	again.reject()
	check(not again.is_playing(), "the music did not stop")
	await wait_until(func() -> bool: return again.current == 19, 8.0, "the next record")
	again.play_now(3)
	await wait_until(func() -> bool: return again.current == 3, 8.0, "a record put on at once")
	equal(again.queue, [10] as Array[int], "what still waits")


func test_diner_juke_wall_box() -> void:
	await start_game()
	var box := _add("diner_juke_box", Vector3(4, 0, -4)) as DinerJukeBox
	var small := _add("diner_juke_wall_box", Vector3(0, 0.9, -0.8)) as DinerJukeWallBox
	await _settle()
	await look_at_point(small.global_position + Vector3(0, 0.16, 0.0))
	equal(game.player.target, _station_of(small), "looking at the wall box")
	await press(&"interact")
	await press(&"right")
	equal(small.spread, 1, "page after turning")
	equal(small.chosen, 8, "first side of the second page")
	await press(&"forward")
	equal(small.chosen, 7, "the side before it")
	equal(small.spread, 0, "the page turned back")
	await press(&"fire")
	equal(box.current, 7, "side on the jukebox")
	await _press_key(KEY_J)
	await _press_key(KEY_2)
	equal(box.queue, [2] as Array[int], "J2 from the wall box")
	equal(int(small.capture()), 2, "what it remembers")


# At real speed: records play on the sound card's clock.
func test_diner_juke_dance_floor() -> void:
	await start_game()
	var box := _add("diner_juke_box", Vector3(0, 0, -5)) as DinerJukeBox
	var floor_prop := _add("diner_juke_floor", Vector3(0, 0, -1.4)) as DinerJukeFloor
	box.restore({"record": DinerJukeRecords.find("main_street"), "at": 0.4, "queue": [], "chosen": 0})
	await _settle()
	_station_of(floor_prop).use(game.player)
	await wait_until(func() -> bool: return floor_prop.steps != null and floor_prop.steps.has_steps(), 5.0, "the steps")
	var until := Time.get_ticks_msec() + 14000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var now := box.position_now()
		for due: Dictionary in floor_prop.steps.steps.duplicate():
			if not due.done and absf(float(due.at) - now) < 0.06:
				floor_prop.step(due.to)
	check(floor_prop.steps.hits >= 8, "%d steps were taken" % floor_prop.steps.hits)
	_station_of(floor_prop).leave()
	check(float(floor_prop.best.get("main_street", 0.0)) > 0.6, "best is %s" % floor_prop.best)
	var saved: Variant = JSON.parse_string(JSON.stringify(floor_prop.capture()))
	floor_prop.best = {}
	floor_prop.restore(saved)
	check(floor_prop.best.has("main_street"), "the best dance was forgotten")


func test_diner_juke_bandstand() -> void:
	await start_game()
	_add("diner_juke_box", Vector3(0, 0, -6))
	for kind: String in ["diner_juke_drums", "diner_juke_bass", "diner_juke_guitar"]:
		var prop := _add(kind, Vector3(0, 0, -1.7))
		await _settle()
		_station_of(prop).use(game.player)
		await physics_frames(10)
		for action: StringName in [&"left", &"right", &"forward", &"back", &"extra", &"fire"]:
			await press(action)
		check(prop.get_children().any(func(child: Node) -> bool: return child is AudioStreamPlayer3D), "no sound from " + kind)
		await press(&"leave")
		check(not _station_of(prop).in_use(), "still at " + kind)
		prop.queue_free()


func test_diner_juke_microphone() -> void:
	await start_game()
	var box := _add("diner_juke_box", Vector3(0, 0, -6)) as DinerJukeBox
	var mic := _add("diner_juke_mic", Vector3(0, 0, -0.9))
	await _settle()
	await use(_station_of(mic), "the microphone")
	await _press_key(KEY_1)
	equal(box.current, DinerJukeRecords.find("comet_hop"), "what the count-in starts")


func test_diner_juke_records_and_player() -> void:
	await start_game()
	var bins := _add("diner_juke_bins", Vector3(0, 0, -1.2)) as DinerJukeBins
	var portable := _add("diner_juke_player", Vector3(0.8, 0.9, -0.4)) as DinerJukePlayer
	await _settle()
	_station_of(bins).use(game.player)
	await physics_frames(10)
	await press(&"right")
	await press(&"right")
	equal(bins.slot_now(), 3, "the third record")
	await press(&"fire")
	var hands := Hands.of(game.player)
	check(hands.item != null and int(hands.item.data.slot) == 3, "no record in hand")
	portable._on_used(game.player)
	check(portable.playing and hands.item == null and portable.slot == 3, "it does not play")
	portable._on_used(game.player)
	check(not portable.playing and portable.flip == 1, "the needle did not lift")
	portable.restore({"slot": 5.0, "flip": 0.0})
	equal(portable.slot, 5, "record after coming back")


func test_diner_juke_board_hats_and_pictures() -> void:
	await start_game()
	var box := _add("diner_juke_box", Vector3(0, 0, -6)) as DinerJukeBox
	var board := _add("diner_juke_requests", Vector3(0, 1.1, -1.2)) as DinerJukeRequests
	var hats := _add("diner_juke_hats", Vector3(1, 0, 0)) as DinerJukeHats
	var photos := _add("diner_juke_photos", Vector3(-1, 1.4, -1)) as DinerJukePhotos
	await _settle()
	board._ask(game.player)
	equal(board.written, 4, "lines on the board")
	equal(box.current, DinerJukeRecords.find("two_forks"), "what the request plays")
	board.restore(JSON.parse_string(JSON.stringify(board.capture())))
	equal(board.written, 4, "lines after coming back")
	hats._on_used(game.player, 0)
	check(Hands.has(self, "juke_hat"), "no hat in hand")
	equal(hats.capture(), [0] as Array[int], "hats that are gone")
	hats._on_used(game.player, 0)
	check(hats.gone.is_empty() and Hands.of(game.player).item == null, "the hat is not back")
	_station_of(photos).use(game.player)
	await physics_frames(5)
	check(Captions.showing(photos).contains("John Vachon"), "no words for the first picture")
	await press(&"left")
	check(Captions.showing(photos).contains("1943"), "no words for the last picture")


## The floor itself: everything is there, and a song is already on.
# At real speed: records play on the sound card's clock.
func test_diner_juke_on_the_floor() -> void:
	await start_on(57)
	await settle()
	var box := DinerJukeBox.of(self)
	check(box != null, "no jukebox")
	if box == null:
		return
	await wait_until(box.is_playing, 12.0, "the song that is on when you come in")
	equal(DinerJukeRecords.side(box.current).id, DinerJukeBox.FIRST_SONG, "the first song")
	var told: Array = []
	Diner.of(self).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"song":
			told.append(about))
	box.reject()
	check(told.size() == 1 and (told[0] as Dictionary).is_empty(), "nobody heard that the song ended")
	equal(get_tree().root.find_children("JukeWallBox*", "DinerJukeWallBox", true, false).size(), 8, "wall boxes")


func _add(kind: String, away: Vector3) -> Prop:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	prop.global_position = game.player.global_position + away
	return prop


func _settle() -> void:
	for i: int in 4:
		await get_tree().process_frame
	await physics_frames(3)


func _station_of(prop: Node) -> PropStation:
	return prop.get_node(^"Station") as PropStation


func _press_key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frames(2)
