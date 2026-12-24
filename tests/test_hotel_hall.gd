extends TestSuite
## The Evenholm's entrance hall: signing in, keys, the bell and the luggage.

const HALL := 22


func test_guests_sign_in_and_take_keys() -> void:
	await _arrive(Vector3(-6.6, 0.02, 9.5), PI / 2.0)
	var register := _prop("HallRegister") as HotelGuestRegister
	var rack := _prop("HallKeys") as HotelKeyRack
	var hotel := Hotel.of(register)
	var news: Array[StringName] = []
	hotel.news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	await use(register.reader(), "the register")
	equal(game.player.station, register.reader(), "station in use")
	await press(&"left")
	await wait_until(func() -> bool: return register.spread == register.spreads() - 2, 2.0, "a page to turn")
	await get_tree().create_timer(0.4).timeout
	await press(&"right")
	await wait_until(func() -> bool: return register.spread == register.spreads() - 1, 2.0, "the page to turn back")
	await get_tree().create_timer(0.4).timeout
	await press(&"interact")
	for letter: String in ["A", "d", "a"]: # Letters are only letters here.
		await _key(letter.to_upper().unicode_at(0) as Key, letter.unicode_at(0))
	await _key(KEY_ENTER, 0)
	equal(register.signed_name, "Ada", "name in the book")
	check(news.has(&"checked_in"), "nobody was told about the new guest")
	check(not rack.has_key("2401"), "the key should be on the desk")
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout
	var key := register.find_children("*", "Interactable", true, false).filter(
			func(node: Interactable) -> bool: return node.prompt == "Take the key to 2401")[0] as Interactable
	await use(key, "the key on the desk")
	check(Hands.has(rack, "room_key:2401"), "the key was not handed over")
	# Another line appears once they are gone.
	game.player.place(Vector3(8.5, _ground(), 4.0), 0.0)
	register.call(&"_maybe_echo")
	check(register.echoed, "nobody else signed in")
	# And the key goes back on its hook.
	game.player.place(Vector3(-8.7, _ground(), 11.7), PI / 2.0)
	await wait_until(func() -> bool: return rack.hook("2401").enabled, 2.0, "the hook to be free")
	await use(rack.hook("2401"), "the hook")
	equal(Hands.of(game.player).item, null, "in hand after hanging up the key")
	check(rack.has_key("2401"), "the key is not on its hook")


func test_missing_key_is_in_the_drawer() -> void:
	await _arrive(Vector3(-8.75, 0.02, 10.6), -PI / 2.0)
	var rack := _prop("HallKeys") as HotelKeyRack
	var drawers := _prop("HallDrawers") as HotelDeskDrawers
	check(not rack.has_key("2508"), "2508's key should be missing")
	check(rack.hook("2508").enabled, "2508's hook should have a card to read")
	await use(drawers.front(1), "the lost and found drawer")
	await get_tree().create_timer(0.5).timeout
	await use(drawers.key_handle(), "the key in the drawer")
	check(Hands.has(rack, "room_key:2508"), "the key was not taken")
	Hands.of(game.player).discard()
	# It is on its hook for good after that.
	game.store()
	await start_game(false)
	await game.floors.load_floor(HALL)
	await physics_frames(3)
	check((_prop("HallKeys") as HotelKeyRack).has_key("2508"), "the key was lost with the save")
	check((_prop("HallDrawers") as HotelDeskDrawers).open[1], "the drawer shut itself")


func test_luggage_is_taken_in_upstairs() -> void:
	await _arrive(Vector3(5.4, 0.02, 2.9), 0.0)
	var suitcase := _prop("HallCaseA") as HotelSuitcase
	await use(suitcase.lid(), "the suitcase")
	check(suitcase.is_open, "the case stayed shut")
	await get_tree().create_timer(0.6).timeout
	suitcase.grip().use(game.player)
	check(Hands.has(suitcase, "suitcase:2402"), "the case was not picked up")
	var hotel := Hotel.of(suitcase)
	var up := Building.elevation(HALL) + Building.lift("hotel", 2) + 0.02
	game.player.place(Vector3(-10.0, up, -9.0), 0.0, -0.6)
	await physics_frames(3)
	Hands.of(game.player).put_down()
	game.player.place(Vector3(0, up, -6.0), PI, 0.0)
	await wait_until(func() -> bool: return (hotel.memory.get("luggage", []) as Array).has("2402"), 12.0, "the case to be taken in")


func test_hall_things_answer() -> void:
	await _arrive(Vector3(0, 0.02, 13.4), 0.0)
	var hotel := Hotel.of(_prop("HallBell"))
	var heard: Array[int] = [0]
	hotel.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"bell":
			heard[0] += 1)
	var fountain := _prop("HallFountain") as HotelWallFountain
	await use(_first(fountain), "the fountain")
	await wait_until(func() -> bool: return fountain.coins == 10, 2.0, "the coin to sink")
	game.player.place(Vector3(-6.7, _ground(), 10.5), PI / 2.0)
	await use(_first(_prop("HallBell")), "the bell")
	equal(heard[0], 1, "rings heard")
	game.player.place(Vector3(-2.9, _ground(), 2.7), 0.0)
	await use(_first(_prop("HallScale")), "the weighing machine")
	await wait_until(func() -> bool: return Hands.has(fountain, "weight_card"), 3.0, "the weight card")
	game.player.place(Vector3(-4.55, _ground(), 2.9), 0.0)
	var clock := _prop("HallLongClock") as HotelLongClock
	await use(_first(clock), "the tall clock")
	check(clock.wound, "the clock was not wound")
	game.player.place(Vector3(8.2, _ground(), 7.2), -PI / 2.0)
	var stand := _prop("HallNewsstand") as HotelNewspaperStand
	await use(stand.find_children("*", "Interactable", true, false)[1] as Interactable, "the newspaper")
	check(game.player.station is Document, "the newspaper is not being read")
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout
	equal(stand.find_children("*", "Document", true, false).size(), 0, "newspapers left lying about")


func _arrive(at: Vector3, yaw: float) -> void:
	await start_game()
	await game.floors.load_floor(HALL)
	game.player.place(Vector3(at.x, _ground(), at.z), yaw, 0.0)
	await physics_frames(5)


func _ground() -> float:
	return Building.elevation(HALL) + 0.02


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _first(prop: Prop) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable


func _key(code: Key, letter: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter if down else 0
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
