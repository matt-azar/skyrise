extends TestSuite
## The furniture every guest room of the hotel shares.


func test_hotel_rooms_sleep_and_wake() -> void:
	var props := await _check_in()
	var player := game.player
	var hotel := Hotel.of(props)
	var bed := props.get_node(^"Rooms2401Bed") as HotelBed
	_use(bed, "Turn down the bed")
	equal(bed.state, HotelBed.DOWN, "bed after turning it down")
	var rung: Array[String] = []
	hotel.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"ring":
			rung.append(String(about.to)))
	hotel.tell(&"wake_up", {"room": "2401"})
	player.place(bed.global_position + Vector3(0, 0.02, 1.4), 0.0)
	var pillow := bed.get_node(^"Pillow1") as Seat
	pillow.use(player)
	await get_tree().create_timer(0.8).timeout
	check(player.camera.global_position.distance_to(pillow.eye()) < 0.05, "the eyes are not on the pillow")
	check(player.pitch > 0.0, "lying down should look up")
	await wait_until(func() -> bool: return player.target != null and player.target.prompt == "Close your eyes", 2.0, "being able to sleep")
	player.target.use(player)
	check(player.frozen, "asleep and still walking")
	await wait_until(func() -> bool: return not bed.asleep, 20.0, "waking up")
	check(not player.frozen, "awake but frozen")
	equal(rung, ["2401"] as Array[String], "telephones rung by the wake-up call")
	player.stand()
	await get_tree().process_frame
	await get_tree().process_frame
	check(not bed.is_processing(), "an empty bed is doing work")


func test_hotel_rooms_bath_fogs_the_mirror() -> void:
	var props := await _check_in()
	var bath := props.get_node(^"Rooms2401Bath") as HotelBath
	var mirror := props.get_node(^"Rooms2401BathMirror") as HotelBathMirror
	await physics_frames(3)
	check(not bath.is_processing(), "a dry tub is doing work")
	_use(bath, "Run a bath")
	_use(bath, "Turn on the shower")
	await get_tree().create_timer(0.5).timeout
	check(bath.level > 0.0, "the tub does not fill")
	check(mirror.get(&"_fog") > 0.0, "the mirror stays clear")
	_use(bath, "Turn off the bath")
	_use(bath, "Turn off the shower")
	_use(bath, "Pull the plug")
	await wait_until(func() -> bool: return bath.level <= 0.0 and not bath.is_processing(), 4.0, "the tub to drain and rest")
	var saved: Variant = bath.capture()
	bath.restore([true, 0.5, true, false, true])
	check(bath.running and bath.curtain_drawn, "the tub forgot its state")
	bath.restore(saved)


func test_hotel_rooms_drawers_safe_and_paper() -> void:
	var props := await _check_in()
	var stand := props.get_node(^"Rooms2401Nightstand") as HotelRoomDrawers
	_use(stand, "Open the drawer")
	check(stand.open[0], "the drawer stayed shut")
	_use(stand, "Read guest guide")
	await get_tree().process_frame
	check(game.player.station is Document, "the guide cannot be read")
	game.player.station.leave()
	await get_tree().create_timer(1.0).timeout
	equal(stand.find_children("*", "Document", true, false).size(), 0, "pages left over after reading")
	var safe := props.get_node(^"Rooms2401Safe") as HotelRoomSafe
	safe.call(&"_try")
	check(safe.open, "an unlocked safe should open")
	for i: int in 4:
		safe.call(&"_pick", i)
		safe.call(&"_turn", i + 1)
	_use(safe, "Lock the safe")
	equal(safe.code, "1234", "the safe's number")
	safe.call(&"_turn", 9)
	safe.call(&"_try")
	check(not safe.open, "the safe opened with the wrong number")
	safe.call(&"_turn", 4)
	safe.call(&"_try")
	check(safe.open, "the safe stayed shut with the right number")
	var paper := props.get_node(^"Rooms2401Paper") as HotelNotepaper
	paper.call(&"_write", 1)
	check(not paper.answered, "answered at once")
	Hotel.of(props).tell(&"slept", {"room": "2401"})
	check(paper.answered or Hotel.of(props).is_watched(paper.global_position), "no answer after a night")


## Thirteen rooms must cost nothing while nobody uses them.
func test_hotel_rooms_rest() -> void:
	var props := await _check_in()
	await get_tree().create_timer(0.5).timeout
	for node: Node in props.find_children("Rooms*", "", false, false):
		for inner: Node in [node] + node.find_children("*", "", true, false):
			var script := inner.get_script() as Script
			var path := script.resource_path if script != null else ""
			if inner.is_processing() and path.contains("props/hotel/room_") and not (inner is HotelBath and (inner as HotelBath).running and (inner as HotelBath).level < 1.0):
				check(false, "%s is doing work while nobody is there" % props.get_path_to(inner))


func _check_in() -> Node:
	await start_game()
	await game.floors.load_floor(24)
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	game.player.place(props.get_node(^"Rooms2401Rug").global_position as Vector3 + Vector3(0.8, 0.05, 0))
	await physics_frames(2)
	return props


## Uses the part of a prop that has this prompt.
func _use(prop: Node, prompt: String) -> void:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var handle := node as Interactable
		if handle.prompt == prompt and handle.enabled:
			handle.use(game.player)
			return
	check(false, "%s has nothing to '%s'" % [prop.name, prompt])
