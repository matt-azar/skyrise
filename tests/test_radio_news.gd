extends TestSuite
## The newsroom on the radio floor.


func _stand(x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(52) + 0.02, z))
	await physics_frames(2)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _station(id: String) -> PropStation:
	return _prop(id).get_node(^"Station") as PropStation


func _key(code: Key, letter := "") -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		if down and not letter.is_empty():
			event.unicode = letter.unicode_at(0)
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _held() -> Held:
	return Hands.of(game.player).item


func test_wire_and_weather() -> void:
	await start_game()
	await ride_to(52)
	await _stand(-10.5, -7.0)
	var wire := _prop("NewsTeletypeCity")
	_station("NewsTeletypeCity").use(game.player)
	await _key(KEY_SPACE)
	equal(wire.get(&"printing"), 1, "bulletin being printed")
	Engine.time_scale = 8.0
	await wait_until(func() -> bool: return wire.get(&"printing") == 0, 10.0, "the bulletin")
	Engine.time_scale = 1.0
	equal(wire.get(&"waiting"), [1] as Array[int], "bulletins waiting")
	await _key(KEY_F)
	equal(_held().id, &"bulletin:1", "torn off")
	equal(_held().data.line, "radio_news/bulletin_1", "its voice line")
	equal(_held().data.text, Voice.text_of("radio_news/bulletin_1"), "its words")
	check(ResourceLoader.exists("res://art/voices/radio_news/bulletin_1.ogg"), "not recorded")
	equal(game.player.station, null, "station after tearing it off")
	_held().on_use.call(game.player)
	equal(Captions.showing(game.player), _held().data.text, "words when read")

	var map := _prop("NewsWeather")
	for symbol: int in 4:
		map.call(&"slide", symbol, Vector2(0, -0.5))
	equal(map.call(&"line"), "radio_news/weather_none", "forecast with an empty map")
	for symbol: int in 4:
		for zone: Dictionary in RadioNews.data().zones:
			map.call(&"slide", symbol, Vector2(zone.at[0], zone.at[1]))
			equal(map.call(&"line"), "radio_news/weather_%s_%s" % [RadioNews.data().symbols[symbol], zone.id], "forecast")
			check(not Voice.text_of(map.call(&"line")).is_empty(), "no words for %s" % map.call(&"line"))
	var station := _station("NewsWeather")
	station.use(game.player)
	await _key(KEY_1)
	Input.action_press(&"forward")
	await get_tree().create_timer(0.3).timeout
	Input.action_release(&"forward")
	await _key(KEY_ENTER)
	equal(_held().id, &"bulletin:weather", "the forecast")
	check(String(_held().data.line).begins_with("radio_news/weather_"), "its voice line")


func test_tape_bench() -> void:
	await start_game()
	await ride_to(52)
	await _stand(-18.0, -10.0)
	var bench := _prop("NewsBench")
	_station("NewsBench").use(game.player)
	equal(bench.call(&"words_of"), "When the music stops, the elevator comes up empty.", "words on the first tape")
	await _key(KEY_6)
	await _key(KEY_4)
	await _key(KEY_1)
	await _key(KEY_4)
	await _key(KEY_8)
	equal(bench.call(&"words_of"), "Every night around midnight, the elevator comes up empty and I tell it good night.", "words")
	await _key(KEY_Q)
	equal(bench.get(&"cuts")[1].clip, 8, "after moving a cut")
	var plain: Dictionary = bench.call(&"make_tape")
	await _key(KEY_S)
	var slow: Dictionary = bench.call(&"make_tape")
	check(slow.seconds > plain.seconds + 0.2, "a slow cut takes no longer")
	check((plain.stream as AudioStreamWAV).data.size() > 88200, "the tape is empty")
	var loud := 0
	for i: int in range(0, 60000, 2):
		loud = maxi(loud, absi((plain.stream as AudioStreamWAV).data.decode_s16(i)))
	check(loud > 1500, "the tape is silent: %d" % loud)
	await _key(KEY_4)
	equal((bench.get(&"cuts") as Array).size(), 2, "cuts after hanging one up")
	for code: Key in [KEY_1, KEY_8]:
		await _key(code)
	for clip: int in RadioNews.data().uncut:
		bench.call(&"toggle", clip)
	check(bench.call(&"is_uncut"), "the order it was said in")
	var aired: Array = []
	RadioAir.on(bench).aired.connect(func(kind: StringName, id: String) -> void: aired.append([kind, id]))
	await _key(KEY_T)
	await _key(KEY_SPACE)
	await wait_until(func() -> bool: return not aired.is_empty(), 3.0, "the tape to be aired")
	equal(aired[0] if not aired.is_empty() else [], [&"tape", "tape:cut_67541238"], "on the air")
	bench.set(&"_elapsed", 1000.0)
	await wait_until(func() -> bool: return bench.get(&"found"), 2.0, "the ninth cut")
	await _key(KEY_ENTER)
	equal(_held().id, &"tape:cut_67541238", "the tape")
	check(_held().data.stream is AudioStream, "the tape has no sound")
	check(String(_held().data.words).ends_with("Leave that one on."), "the ninth cut is not on the tape")
	var saved: Variant = bench.call(&"capture")
	bench.call(&"restore", JSON.parse_string(JSON.stringify(saved)))
	check(bench.call(&"is_uncut"), "the tape was forgotten")


func test_scanner_clocks_and_desks() -> void:
	await start_game()
	await ride_to(52)
	await _stand(-18.0, -12.4)
	var scanner := _prop("NewsScanner")
	_station("NewsScanner").use(game.player)
	await _key(KEY_SPACE)
	check(scanner.get(&"on"), "the scanner is off")
	await wait_until(func() -> bool: return not Captions.showing(game.player).is_empty(), 4.0, "someone on the radio")
	scanner.call(&"set_squelch", 0.9)
	check(not scanner.call(&"is_heard"), "the squelch does nothing")
	scanner.call(&"set_squelch", 0.1)
	await _key(KEY_LEFT)
	equal(scanner.get(&"channel"), 5, "channel")
	(_prop("NewsCabinet3").get(&"_handles")[2] as Interactable).use(game.player)
	var heard: Array[String] = []
	for i: int in 9:
		heard.append(scanner.call(&"next_line"))
	check("radio_news/room_drawer" in heard, "it did not notice the drawer: %s" % ", ".join(heard))
	for line: String in heard:
		check(not Voice.text_of(line).is_empty(), "no words for " + line)
	_station("NewsScanner").leave()

	var london := _prop("NewsClockLondon")
	var now := Time.get_unix_time_from_system()
	var gap := fposmod(float(london.call(&"showing")) - float(_prop("NewsClockTokyo").call(&"showing")), 86400.0)
	check(absf(gap - (15.0 if not london.call(&"is_summer", "eu", now) else 16.0) * 3600.0) < 3.0, "London and Tokyo are %f apart" % gap)
	var july := Time.get_unix_time_from_datetime_string("2027-07-04T12:00:00")
	equal(_prop("NewsClockNewYork").call(&"right_time", july), 8.0 * 3600.0, "noon UTC in New York in July")
	equal(_prop("NewsClockNewYork").call(&"right_time", july - 180 * 86400.0), 7.0 * 3600.0, "noon UTC in New York in January")

	(_prop("NewsCabinet3").get(&"_notes")[2] as Interactable).use(game.player)
	equal(_held().id, &"bulletin:17", "tomorrow's bulletin")
	var basket := _prop("NewsBasket")
	(basket.get(&"_handle") as Interactable).use(game.player)
	equal(_held(), null, "in hand after the wastebasket")

	var typewriter := _prop("NewsTypewriter1")
	_station("NewsTypewriter1").use(game.player)
	for letter: String in "Hello.":
		await _key(OS.find_keycode_from_string(letter.to_upper()) if letter != "." else KEY_PERIOD, letter)
	equal(typewriter.call(&"text"), "Hello.", "typed")
	await _key(KEY_TAB)
	equal(_held().id, &"page:typed", "the page")
	equal(_held().data.text, "Hello.", "words on the page")
	var sign_ := _prop("NewsDeadAirSign")
	RadioAir.on(sign_).set_carrier(false)
	equal(sign_.get(&"days"), 0, "days since dead air")
