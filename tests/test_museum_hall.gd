extends TestSuite
## The museum's great hall: guides, coins, pennies, coats and the visitors' book.


func test_museum_guide_plays_stops() -> void:
	await start_game()
	var rack := _add("museum_guide_rack") as MuseumGuide
	check(rack.has_stop(10) and rack.has_stop(13), "stops are missing")
	check(not rack.play_stop(99), "played a stop that isn't there")
	_handle(rack).use(game.player)
	check(rack.worn, "did not take a guide")
	for digit: Key in [KEY_1, KEY_3]:
		var event := InputEventKey.new()
		event.physical_keycode = digit
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	check(rack.is_playing(), "typing 13 played nothing")
	_handle(rack).use(game.player)
	check(not rack.is_playing(), "a returned guide keeps talking")


func test_museum_coin_goes_down_the_funnel() -> void:
	await start_game()
	var dish := _add("museum_coin_dish")
	var funnel := _add("museum_funnel")
	_handle(funnel).use(game.player)
	check(not funnel.call(&"is_rolling"), "rolled without a coin")
	_handle(dish).use(game.player)
	check(Hands.has(funnel, "museum_coin"), "no coin in hand")
	_handle(funnel).use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after letting go")
	check(funnel.call(&"is_rolling"), "the coin is not rolling")
	for i: int in 300:
		if funnel.call(&"is_rolling"):
			funnel.call(&"_process", 0.05)
	equal(funnel.call(&"capture"), 1, "coins given")


func test_museum_penny_press_and_coats() -> void:
	await start_game()
	var press_ := _add("museum_penny_press")
	press_.call(&"restore", 2)
	for i: int in 40:
		press_.call(&"wind", 0.1)
	var take := press_.get(&"_take") as Interactable
	check(take.enabled, "no penny in the tray")
	take.use(game.player)
	check(Hands.has(press_, "museum_penny:Moth"), "not the penny that was chosen")
	Hands.of(game.player).discard()
	var coats := _add("museum_coat_check")
	coats.call(&"_swap", game.player, 1)
	equal(Hands.of(game.player).item.id, &"museum_coat", "in hand")
	coats.call(&"_swap", game.player, 7)
	equal(coats.call(&"capture"), [-1, -1, -1, -1, 0, -1, 2, 1], "coats on hooks")


func test_museum_visitors_book_keeps_names() -> void:
	await start_game()
	var book := _add("museum_visitors_book")
	var station := book.get_node(^"Station") as PropStation
	station.use(game.player)
	for letter: String in "Ada":
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		station._station_input(event)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	station._station_input(enter)
	equal(book.call(&"capture"), {"signed": ["Ada"]}, "names signed")
	for i: int in 20:
		book.call(&"turn", -1)
	equal(book.get(&"spread"), 0, "first pages")
	for year: Dictionary in Building.read_json("res://data/museum/visitors.json").years:
		check((year.names as Array).size() <= 9, "too many names in %d" % int(year.year))
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")


func test_museum_hall_props_work() -> void:
	await start_game()
	for kind: String in ["museum_desk_bell", "museum_desk_lamp", "museum_drinking_fountain", "museum_viewer"]:
		var prop := _add(kind)
		_handle(prop).use(game.player)
		await physics_frames(5)
		if game.player.station != null:
			await press(&"leave")


func _add(kind: String) -> Prop:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	return prop


func _handle(prop: Prop) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable
