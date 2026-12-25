extends FinaleSuite
## Level 94, the Fixed Stars, played as a player would.


func _to_rail() -> void:
	game.player.place(act().to_global(Vector3(0, 0.05, 10.6)), 0.0, 0.0)
	await physics_frames(5)


func test_stars_from_the_gate_to_the_end() -> void:
	await start_finale(93)
	await go_to(94)
	var recognition := act() as D94Recognition
	check(not recognition.is_done(), "nothing is done yet")
	check(recognition.route.size() > 40, "the route holds the floors visited, not %d" % recognition.route.size())
	# Down the stairs and to the rail: only the forward key.
	var start := game.player.global_position
	await walk(3.2)
	check(game.player.global_position.distance_to(start) > 4.0, "the way from the gate ends at %s, from %s" % [act().to_local(game.player.global_position), act().to_local(start)])
	await _to_rail()
	await look_at_point(recognition.focus())
	await physics_frames(5)
	check(game.player.target != null, "the building can be reached from the rail")
	await press(&"interact")
	check(recognition.begun, "a hand held out begins it")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return recognition.reached >= 5, 30.0, "the first windows")
	for i: int in 5:
		var id := recognition.route[i]
		check(recognition.tower.is_lit(id) == (id != Finale.given_up()), "the window of " + id)
	check(not recognition.is_done(), "not done halfway")
	await wait_until(func() -> bool: return recognition.is_done(), 150.0, "the last window")
	Engine.time_scale = 1.0
	await walk_through(gate_to(95))
	await end_finale()


func test_stars_the_one_given_up_stays_dark() -> void:
	await start_finale(93)
	var visited: Array[String] = FinaleTower.route()
	var gone := visited[12]
	Finale.give_up(gone)
	# Three floors that were seen in an order of their own.
	Facts.put(Visited.ORDER, [visited[30], gone, visited[4]], [])
	await go_to(94)
	var recognition := act() as D94Recognition
	var route := recognition.route
	check(route.find(visited[30]) < route.find(gone) and route.find(gone) < route.find(visited[4]), "the order of the visits is kept")
	await _to_rail()
	recognition.begin()
	Engine.time_scale = 8.0
	await wait_until(func() -> bool: return recognition.is_done(), 150.0, "the last window")
	Engine.time_scale = 1.0
	for id: String in route:
		check(recognition.tower.is_lit(id) == (id != gone), "the window of " + id)
	check(is_zero_approx(recognition.star_light(gone)), "its star is missing")
	check(recognition.star_light(route[0]) > 0.5, "the others have theirs")
	await end_finale()


func test_stars_looking_is_enough_and_walking_off_waits() -> void:
	await start_finale(94)
	var recognition := act() as D94Recognition
	await _to_rail()
	await look_at_point(recognition.focus())
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return recognition.begun, 20.0, "looking at it for a while")
	await wait_until(func() -> bool: return recognition.reached >= 2, 20.0, "two windows")
	game.player.place(recognition.to_global(Vector3(0, 0.05, -11.8)), 0.0, 0.0)
	await physics_frames(4)
	var before := recognition.reached
	await physics_frames(240)
	equal(recognition.reached, before, "it waits for whoever walks off")
	Engine.time_scale = 1.0
	await end_finale()


func test_stars_falling() -> void:
	await start_finale(94)
	await _to_rail()
	await physics_frames(5)
	game.player.global_position = act().to_global(Vector3(0, 0.0, 3.0))
	await wait_until(func() -> bool: return game.player.global_position.y < act().global_position.y - 2.0, 5.0, "falling")
	await wait_until(func() -> bool: return game.player.is_on_floor() and game.player.global_position.y > act().global_position.y - 0.3, 12.0, "being put back on the ring")
	var flat := act().to_local(game.player.global_position)
	var out := Vector2(flat.x, flat.z).length()
	check(out > 10.2 and out < 13.3, "not on the band, but %.1f m out" % out)
	await end_finale()


func test_stars_things_to_find() -> void:
	await start_finale(94)
	var heaven := D94Heaven.of(act())
	var globe := prop("globe") as D94Globe
	globe.push()
	await physics_frames(60)
	check(absf(heaven.turned) > 0.1, "the globe turns the sky")
	Engine.time_scale = 8.0
	await wait_until(func() -> bool: return is_zero_approx(heaven.turned), 60.0, "the sky comes back")
	# The figure over the rail is the Twins.
	var twins := heaven.figure_in(act().global_basis * D94Heaven.way_of(104.0, 4.0))
	check(twins > 0 and heaven.figures[twins - 1].name == "Gemini", "the Twins are in the north")
	var lights := prop("lights") as D94Lights
	for i: int in 3:
		var at := lights.to_global(D94Lights.place(i))
		var from := at * Vector3(0.88, 0, 0.88) + Vector3.UP * (lights.global_position.y + 0.05)
		game.player.place(from, 0.0, 0.0)
		await physics_frames(3)
		await look_at_point(at)
		await physics_frames(3)
		await press(&"interact")
		await wait_until(func() -> bool: return lights.asked[i], 40.0, "light %d has asked" % i)
		await wait_until(func() -> bool: return not lights._busy, 40.0, "light %d is back" % i)
	Engine.time_scale = 1.0
	await end_finale()


func test_stars_coming_back() -> void:
	await start_finale(94)
	act().finish()
	await go_to(95)
	await go_to(94)
	var recognition := act() as D94Recognition
	check(recognition.is_done(), "still done")
	check(recognition.tower.is_lit(recognition.route[0]), "the windows are still lit")
	check(gate_to(95).is_open(), "and the way on is open")
	await end_finale()
