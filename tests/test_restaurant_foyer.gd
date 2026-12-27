extends RestaurantSuite
## The foyer, cloakroom and washroom of the restaurant.

const SEATS: Dictionary[String, int] = {"wedding": 9, "brothers": 2, "professor": 5, "colonel": 1, "contessa": 3, "thrales": 4, "blanc": 6, "finch": 8}


func test_restaurant_foyer_seating_has_rules() -> void:
	check(RestFoyerSeating.is_done(SEATS), "a good plan was refused")
	for id: String in SEATS:
		equal(RestFoyerSeating.trouble(id, SEATS), "", "what troubles " + id)
	# Many plans work, and most don't.
	var found := 0
	var free: Array[int] = [1, 2, 3, 4, 5, 6, 8, 9, 10]
	for empty: int in free:
		var plan: Dictionary = {"wedding": 10, "brothers": 6, "professor": 9, "colonel": 4, "contessa": 2, "thrales": 3, "blanc": 8, "finch": 5}
		if not plan.values().has(empty) and RestFoyerSeating.is_done(plan):
			found += 1
	equal(found, 1, "the second good plan")
	var bad := SEATS.duplicate()
	bad["finch"] = 7
	bad["professor"] = 10
	check(not RestFoyerSeating.trouble("professor", bad).is_empty(), "table 10 counts as a window table")
	bad["professor"] = 5
	bad["colonel"] = 10
	check(not RestFoyerSeating.trouble("colonel", bad).is_empty(), "the Colonel has no wall")


func test_restaurant_foyer_seats_the_evening() -> void:
	var desk := await enter("FoyerDesk") as RestFoyerDesk
	var phone := await enter("FoyerPhone") as RestFoyerPhone
	check(not desk.has_asked("colonel"), "the Colonel has not telephoned yet")
	for i: int in 3:
		phone.answer(game.player)
		await wait_until(func() -> bool: return not phone._lifted, 30.0, "the end of a call")
	equal(phone.answered.size(), 3, "calls answered")
	var tickets: Array[String] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"ticket":
			tickets.append(about.course))
	await stand(desk, Vector3(0, 0, 0.95))
	await use(desk.get_node(^"Station") as Interactable, "the plan")
	equal(game.player.station, desk.get_node(^"Station"), "station in use")
	desk.press("table:7")
	check(desk.seating.is_empty(), "somebody took M. Personne's table")
	# Two parties change places when one is put where the other sits.
	desk.press("party:colonel")
	desk.press("table:9")
	desk.press("party:wedding")
	desk.press("table:9")
	equal(desk._in_hand, "colonel", "who was taken up")
	desk.press("table:1")
	for id: String in SEATS:
		if not desk.seating.has(id):
			desk.press("party:" + id)
			desk.press("table:%d" % SEATS[id])
	check(desk.done, "the plan is not finished: %s" % desk.seating)
	await wait_until(func() -> bool: return tickets.size() == RestFoyerDesk.TICKETS, 8.0, "tickets for the kitchen")
	check(restaurant().memory.has("seating"), "the plan was not kept for the other rooms")
	equal(phone.caller(), "plan", "who telephones next")
	var kept := saved(desk)
	desk.press("clear")
	check(desk.seating.is_empty() and not desk.done, "the cards were not taken up")
	desk.restore(kept)
	check(RestFoyerSeating.is_done(desk.seating), "the plan was not restored")
	press(&"leave")


func test_restaurant_foyer_telephone_rings_and_bells_are_heard() -> void:
	var phone := await enter("FoyerPhone") as RestFoyerPhone
	var desk := await enter("FoyerDesk")
	var bells: Array[String] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"bell":
			bells.append(about.at))
	await stand(desk, Vector3(0.5, 0, 0.8))
	await get_tree().create_timer(20.0).timeout
	check(phone.rung.is_empty() and not phone.is_ringing(), "it rang because somebody stood near")
	await stand(desk, Vector3(0, 0, 0.95))
	await use(desk.get_node(^"Station") as Interactable, "the plan")
	await wait_until(phone.is_ringing, 6.0, "the telephone to ring at the plan")
	await press(&"leave")
	equal(phone.caller(), "colonel", "who waits when it is not answered")
	await stand(desk, Vector3(0.5, 0, 0.8))
	await wait_until(func() -> bool: return not phone.is_ringing(), 5.0, "the ringing to stop")
	await get_tree().create_timer(8.0).timeout
	check(not phone.is_ringing(), "it rings after the plan was left")
	await use(phone._handle, "the telephone")
	equal(phone.answered, ["colonel"] as Array[String], "the first caller")
	await wait_until(func() -> bool: return not phone._lifted, 30.0, "the end of the call")
	phone.expect("star")
	await wait_until(phone.is_ringing, 6.0, "the news to ring")
	await get_tree().create_timer(18.0).timeout
	check(not phone.is_ringing(), "the news rings without end")
	phone.restore(saved(phone))
	await get_tree().create_timer(8.0).timeout
	check(not phone.is_ringing(), "the news rings again after loading")
	phone.answer(game.player)
	equal(phone.waiting.size(), 0, "news left after it was told")
	var bell := await enter("FoyerBell")
	await stand(desk, Vector3(0.5, 0, 0.8))
	await use(find(bell, "Ring"), "the bell")
	var tube := await enter("FoyerTube")
	await reach(tube, Vector3(0.1, 0, 0.8), find(tube, "Blow"), "the speaking tube")
	equal(bells, ["foyer", "foyer_tube"] as Array[String], "bells")
	phone.restore(saved(phone))
	equal(phone.caller(), "blanc", "the next caller after loading")


func test_restaurant_foyer_star_comes_unseen() -> void:
	var plaque := await enter("FoyerConsole") as RestFoyerPlaque
	await stand(plaque, Vector3(0, 0, 1.2))
	await look_at_point(plaque.to_global(RestFoyerPlaque.STAR_AT))
	await use(find(plaque, "Look at"), "the plaque")
	for course: String in Personne.COURSES:
		restaurant().serve(course, 0.8)
	await get_tree().create_timer(1.0).timeout
	check(not plaque.has_third, "the third star came while the player watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return plaque.has_third, 4.0, "the third star")
	await stand(plaque, Vector3(0.3, 0, 0.75))
	await use(plaque._letter, "the letter")
	equal(game.player.station, plaque._letter, "reading the letter")
	press(&"leave")
	plaque.restore(false)
	plaque.restore(true)
	check(plaque._third.visible, "the star was not restored")


func test_restaurant_foyer_guest_book_is_signed() -> void:
	var book := await enter("FoyerGuestBook") as RestFoyerGuestBook
	await stand(book, Vector3(0, 0, 0.7))
	await use(book._station, "the guest book")
	await press(&"interact")
	for code: Key in [KEY_O, KEY_K]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.unicode = code
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	book._on_pressed(_enter_key())
	equal(book.signed_name, "OK", "the name in the book")
	book._station.leave()
	var kept := saved(book)
	book.restore({})
	book.restore(kept)
	equal(book.signed_name, "OK", "the name after loading")


func _enter_key() -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.pressed = true
	return event


func test_restaurant_foyer_coats_get_their_numbers() -> void:
	var rail := await enter("FoyerRail") as RestFoyerRail
	await stand(rail, Vector3(0, 0, 1.6))
	await use(rail._station, "the rail")
	equal(game.player.station, rail._station, "station in use")
	while rail.settled.size() < rail.claims().size():
		var wanted: String = rail.current().coat
		var steps := 0
		while String(rail._coats[rail.front()].get("id", "")) != wanted and steps < 20:
			rail.turn(1)
			steps += 1
		check(steps < 20, "no coat for " + wanted)
		if steps >= 20:
			return
		rail.choose()
		check(rail.brushing, "the right coat was refused: " + wanted)
		while rail.brushing:
			rail._brush_nearest()
	check(restaurant().memory.has("coats"), "nobody was told of the coats")
	var kept := saved(rail)
	rail.settled.clear()
	rail.restore(kept)
	equal(rail.settled.size(), 8, "claims after loading")
	rail._station.leave()
	# Madame Rose gives a flower for it.
	var hatch := await enter("FoyerHatch") as RestFoyerHatch
	await stand(hatch, Vector3(-0.1, 0, 0.85))
	await wait_until(func() -> bool: return hatch._counter.prompt == "Take the carnation", 3.0, "the flower")
	await use(hatch._counter, "the counter")
	check(Hands.has(hatch, "carnation"), "no flower in hand")
	# It can hang on the rail.
	await stand(rail, Vector3(0, 0, 1.6))
	await wait_until(func() -> bool: return rail._hang.enabled, 2.0, "a place to hang the flower")
	await use(rail._hang, "the spare hanger")
	equal(Hands.carried(rail), null, "what is in hand")
	await wait_until(func() -> bool: return not rail._hang.enabled, 2.0, "empty hands")
	await use(rail._station, "the rail again")
	rail.choose()
	check(Hands.has(rail, "carnation"), "the flower did not come down")


func test_restaurant_foyer_checks_what_the_player_carries() -> void:
	var hatch := await enter("FoyerHatch") as RestFoyerHatch
	var hands := Hands.of(game.player)
	var mine := RestDish.held("sole", 0.9)
	hands.take(mine)
	await stand(hatch, Vector3(-0.1, 0, 0.85))
	await wait_until(func() -> bool: return hatch._counter.prompt.begins_with("Check"), 2.0, "Madame Rose to see it")
	await use(hatch._counter, "the counter")
	check(Hands.has(hatch, "cloak_ticket"), "no ticket")
	var kept := saved(hatch)
	hatch.restore(kept)
	check(hatch.kept() == mine, "it was not kept")
	# It is still here after a trip to another floor.
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	await physics_frames(3)
	hatch = await enter("FoyerHatch") as RestFoyerHatch
	hatch.restore(kept)
	await stand(hatch, Vector3(-0.1, 0, 0.85))
	await use(hatch._counter, "the counter again")
	equal(Hands.carried(hatch), mine, "what came back")
	equal(hatch.checked, "", "what is still checked")


func test_restaurant_foyer_hats_and_hook() -> void:
	var hat := await enter("FoyerHatDiver") as RestFoyerHat
	await reach(hat, Vector3(0, 0, 0.75), hat._use, "the helmet")
	equal(RestFoyerHat.worn(game.player), "diver", "what is worn")
	var other := await enter("FoyerHatTop") as RestFoyerHat
	await reach(other, Vector3(0, 0, 0.75), other._use, "the top hat")
	equal(RestFoyerHat.worn(game.player), "top", "what is worn next")
	check(hat._hat.visible and not other._hat.visible, "the hats on the shelf are wrong")
	var pegs := await enter("FoyerPegs") as RestFoyerPegs
	await reach(pegs, Vector3(0.4, 0, 0.9), find(pegs, "Look at hook 7"), "hook 7")
	check(pegs._voice.is_speaking(), "Madame Rose said nothing about hook 7")
	var lost := await enter("FoyerHatCabinet")
	await reach(lost, Vector3(0, 0, 0.9), find(lost, "Open the drawer"), "a drawer")
	check(saved_list(lost).has(true), "no drawer is open")
	await game.floors.load_floor(1)
	equal(RestFoyerHat.worn(game.player), "", "a hat on another floor")


func saved_list(prop: Node) -> Array:
	return JSON.parse_string(JSON.stringify(prop.call("capture"))) as Array


func test_restaurant_foyer_washroom() -> void:
	var table := await enter("FoyerAttendant") as RestFoyerAttendant
	await stand(table, Vector3(0, 0, 0.75))
	for i: int in 7:
		await use(table._dish, "the dish")
		check(table.left() > 0, "the dish is empty")
		Hands.of(game.player).discard()
	await use(find(table, "Take a towel"), "the towels")
	check(Hands.has(table, "linen_towel"), "no towel")
	await use(find(table, "Drop your towel"), "the hamper")
	equal(Hands.carried(table), null, "what is in hand")
	var perfume := await enter("FoyerDresser") as RestFoyerPerfume
	await reach(perfume, Vector3(-0.45, 0, 0.75), find(perfume, "Spray \"Violets"), "the violets")
	equal(perfume.worn, 0, "the scent worn")
	var tap := await enter("FoyerTap2")
	await reach(tap, Vector3(0, 0, 0.75), find(tap, "Turn on"), "a tap")
	check(bool(tap.get(&"running")), "the tap does not run")
	var scale := await enter("FoyerScale")
	await reach(scale, Vector3(0, 0, 0.85), find(scale, "Weigh"), "the scale")
	await wait_until(func() -> bool: return Hands.has(scale, "fortune_card"), 4.0, "a fortune")
	var shine := await enter("FoyerShoeshine")
	for id: String in ["Rub in", "Brush your", "Snap the"]:
		await reach(shine, Vector3(0.45, 0, 1.0), find(shine, id), id)
		await get_tree().create_timer(1.5).timeout
	equal(int(shine.get(&"shine")), 3, "how the shoes shine")
	var toilet := await enter("FoyerToilet1")
	check(find(toilet, "Pull the chain") != null, "no chain")


func test_restaurant_foyer_closet_opens() -> void:
	var stalls := await enter("FoyerStalls")
	var free := stalls.get_node(^"Closet1") as RestFoyerStallDoor
	await stand(stalls, Vector3(-0.98, 0, 1.5))
	await use(free._handle, "a free closet")
	check(free.is_open, "the door is stuck")


func test_restaurant_foyer_is_light_to_draw() -> void:
	await enter("FoyerDesk")
	var heavy: Dictionary[String, int] = {}
	var rooms: Dictionary[String, int] = {}
	for prop: Node3D in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(prop.name).begins_with("Foyer"):
			continue
		var count := 0
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var shown := node as MeshInstance3D
			if shown.mesh == null or shown.visibility_range_begin > 0.0: # Plainer versions for far away.
				continue
			for i: int in shown.mesh.get_surface_count():
				var arrays := shown.mesh.surface_get_arrays(i)
				var index: Variant = arrays[Mesh.ARRAY_INDEX]
				count += ((index as PackedInt32Array).size() if index != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		heavy[String(prop.name)] = count
		var x := prop.global_position.x
		var room := "washroom" if x < -12.0 else "cloakroom" if x < -6.0 else "foyer"
		rooms[room] = rooms.get(room, 0) + count
	var worst := heavy.keys()
	worst.sort_custom(func(a: String, b: String) -> bool: return heavy[a] > heavy[b])
	for room: String in rooms:
		check(rooms[room] < 150000, "%s has %d triangles, most in %s" % [room, rooms[room], worst.slice(0, 12).map(func(id: String) -> String: return "%s %d" % [id, heavy[id]])])
