extends LibSuite
## The library's iron stacks.


func _saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func test_lib_stacks_labels_tell_the_truth() -> void:
	await enter("StacksLow1")
	var found := 0
	for case: Node in get_tree().get_nodes_in_group(&"lib_cases"):
		var row := case as LibStacksCase
		if row == null:
			continue
		var books := LibBooks.in_case(row.case_id) if not row.case_id.is_empty() else ([] as Array[Dictionary])
		if books.is_empty():
			check(not " – " in row.told() or not row.says.is_empty(), "%s names marks it has not got" % row.name)
			continue
		found += 1
		equal(row.told(), "%s – %s" % [books[0].mark, String(books[-1].mark).get_slice(" ", 1)], "label of " + row.name)
		for book: Dictionary in books:
			check(row.handle_of(book.id) != null, "%s is not in %s" % [book.id, row.name])
	equal(found, 8, "cases with real books")


func test_lib_stacks_lights_go_out_behind_the_player() -> void:
	var lights := await enter("StacksLightsLow") as LibStacksLights
	await stand_on(0, -14.2, -2.6)
	await look_at_point(lights.timer_of(0).global_position)
	equal(game.player.target, lights.timer_of(0), "looking at the timer")
	await press(&"interact")
	await wait_until(func() -> bool: return lights.burning(0) == 3, 3.0, "three bulbs")
	# In the middle, looking at the wall, none is in sight.
	await stand_on(0, -16.6, -2.24)
	await look_at_point(lights.to_global(Vector3(-16.6, 0.6, -3.1)))
	await wait_until(func() -> bool: return lights.burning(0) == 0, 75.0, "the lights to go out")
	await wait_until(func() -> bool: return not lights.is_processing(), 5.0, "rest")


func test_lib_stacks_presses_open_one_aisle_and_never_close_on_anybody() -> void:
	var presses := await enter("StacksPresses") as LibStacksPresses
	equal(presses.open, 0, "the open aisle")
	await stand_on(0, -14.1, presses.position.z)
	await use(presses.wheel_of(1), "the second wheel")
	await wait_until(func() -> bool: return not presses.is_moving(), 10.0, "the presses")
	equal(presses.open, 2, "the open aisle")
	check(library().has_stamp("presses"), "no stamp")
	# The case with the real books is in reach now.
	var case := presses.get_node(^"StacksLow4") as LibStacksCase
	var id := String(LibBooks.in_case("stacks_low_4")[0].id)
	await stand(presses, presses.aisle() + Vector3(presses.to_local(case.place_of(id)).x, 0, 0))
	await look_at_point(case.place_of(id) + Vector3(0, 0.1, 0))
	equal(game.player.target, case.handle_of(id), "looking at the book")
	presses.wheel_of(2).use(game.player)
	check(not presses.is_moving(), "they closed on the player")
	# Walk in while they move, and they wait.
	var between := presses.aisle()
	await stand_on(0, -14.1, presses.position.z)
	presses.wheel_of(2).use(game.player)
	await physics_frames(20)
	await stand(presses, Vector3(1.0, 0, between.z + 0.05))
	var stood := case.position.z
	await physics_frames(30)
	check(absf(case.position.z - stood) < 0.02, "they moved with the player among them")
	await stand_on(0, -14.1, presses.position.z)
	await wait_until(func() -> bool: return not presses.is_moving(), 10.0, "the presses")
	equal(presses.open, 3, "the open aisle")
	equal(presses.sittings, 1, "teas")
	await stand(presses, presses.aisle() + Vector3(0.0, 0, 0.1))
	await use(prompted(presses, "Feel the cup"), "the cup")
	var state: Variant = _saved(presses)
	presses.restore({})
	equal(presses.open, 0, "after nothing was saved")
	presses.restore(state)
	equal(presses.open, 3, "restored")


func test_lib_stacks_lift_sends_a_book_to_the_desk() -> void:
	var lift := await enter("StacksLift") as LibStacksLift
	var id := String(LibBooks.in_case("stacks_low_1")[0].id)
	var got: Array[String] = []
	library().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"sent":
			got.append(String(about.id)))
	library().tell(&"slip", {"id": id})
	equal(lift.slips, [id] as Array[String], "slips")
	lift.restore(_saved(lift))
	equal(lift.slips, [id] as Array[String], "slips after a save")
	await stand_on(0, -11.5, -0.4)
	await use(prompted(lift, "Read the slip"), "the slip")
	check(LibBooks.entry(id).title in Captions.showing(lift), "the slip does not name the book")
	Hands.of(game.player).take(LibVolume.make(id, lift))
	await use(lift.car(), "the lift")
	check(Hands.carried(lift) == null and lift.inside != null, "the book is not in the lift")
	lift.restore(_saved(lift))
	equal(lift.inside.book_id, id, "the book in the lift after a save")
	await use(lift.rope(), "the rope")
	await wait_until(func() -> bool: return not lift.is_busy(), 15.0, "the lift")
	equal(got, [id] as Array[String], "books sent")
	check(lift.slips.is_empty() and lift.inside == null, "something is left")


func test_lib_stacks_cart_is_emptied_by_marks() -> void:
	var cart := await enter("StacksCart") as LibStacksCart
	equal(cart.left.size(), 10, "books on the cart")
	var load_now := cart.left.duplicate()
	await stand(cart, Vector3(0.1, 0, 0.72))
	var first := cart.hold_of(load_now[0])
	await use(first, "the first book")
	check(Hands.has(cart, "book:" + load_now[0]), "the book is not in the hand")
	cart._look_at_hands()
	await use(prompted(cart, "Put it back"), "the cart")
	check(Hands.carried(cart) == null, "the book did not go back on the cart")
	var state: Variant = null
	for id: String in load_now:
		cart.hold_of(id).use(game.player)
		var case := _case_of(id)
		check(not case.is_home(id), id + " is in two places")
		case.handle_of(id).use(game.player)
		await physics_frames(4)
		check(case.is_home(id), id + " is not back")
		if cart.left.size() == 6:
			state = _saved(cart)
	check(cart.left.is_empty() and library().has_stamp("shelving"), "the cart is not empty")
	cart.restore(state)
	equal(cart.left.size(), 6, "books after a save")
	cart.fill("2031-01-01")
	equal(cart.left.size(), 10, "books on another day")


func _case_of(id: String) -> LibCase:
	for case: Node in get_tree().get_nodes_in_group(&"lib_cases"):
		if (case as LibCase).case_id == LibBooks.entry(id).case:
			return case as LibCase
	return null


func test_lib_stacks_long_range_goes_on_and_lets_go() -> void:
	var long := await enter("StacksLong") as LibStacksLong
	equal(LibStacksLong.mark(8, 1).get_slice(" ", 0), "AA", "the mark after Z")
	await stand(long, Vector3(0, 0, -0.6))
	game.player.yaw = 0.0
	game.player.pitch = 0.0
	Input.action_press(&"sprint")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return long.rounds >= 11, 20.0, "eleven rounds")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	check(long.depth(game.player) < 7.5, "the player is too far in")
	check(long.hold().collision_layer != 0, "the far book is not there")
	var at := long.to_local(long.hold().global_position)
	await stand(long, Vector3(0, 0, at.z))
	await use(long.hold(), "the far book")
	check(Hands.carried(long) is LibVolume, "the book is not in the hand")
	# Around, and out in a few steps.
	await stand(long, Vector3(0, 0, -6.0))
	game.player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return long.depth(game.player) < -1.3, 6.0, "the way out")
	Input.action_release(&"forward")
	await physics_frames(3)
	equal(long.rounds, 0, "rounds outside")


func test_lib_stacks_somebody_walks_overhead() -> void:
	var ceiling := await enter("StacksCeiling") as LibStacksCeiling
	await stand_on(0, -14, -5)
	await wait_until(func() -> bool: return ceiling.steps > 5, 45.0, "footsteps")
	await stand_on(0, -14, -4)
	await physics_frames(3)
	var many := ceiling.steps
	await wait_until(func() -> bool: return not ceiling.walking, 6.0, "quiet")
	check(ceiling.steps <= many + 1, "they went on walking")


func test_lib_stacks_small_things_work() -> void:
	var trap := await enter("StacksTrap") as LibStacksTrap
	await stand_on(0, -9.75, -1.15)
	Input.action_press(&"crouch")
	await physics_frames(30)
	(prompted(trap, "Touch the tiny book")).use(game.player)
	check(trap.sprung, "the trap did not go off")
	Input.action_release(&"crouch")
	var blind := game.floors.floor_root.get_node(^"Generated/Props/StacksBlind5") as LibStacksBlind
	blind.pull()
	await wait_until(func() -> bool: return blind.drawn > 0.99, 4.0, "the blind")
	blind.restore(0.0)
	var kettle := game.floors.floor_root.get_node(^"Generated/Props/StacksKettle") as LibStacksKettle
	await stand_on(0, -18.7, 0.2)
	await use(prompted(kettle, "Light the ring"), "the gas ring")
	await wait_until(func() -> bool: return kettle.heat >= LibStacksKettle.BOIL, 20.0, "the kettle")
	await physics_frames(3)
	prompted(kettle, "Open the cupboard").use(game.player)
	prompted(kettle, "Close the cupboard").use(game.player)
	await use(prompted(kettle, "Pour a cup"), "the kettle")
	check(Hands.has(kettle, "tea"), "no tea")
	Hands.of(game.player).discard()
	var stool := game.floors.floor_root.get_node(^"Generated/Props/StacksStoolLow") as LibStacksStool
	await stand(stool, Vector3(0.8, 0, 0))
	stool.climb(game.player)
	await physics_frames(40)
	check(game.player.global_position.y > stool.global_position.y + 0.4, "the player is not on the stool")
	await stand(stool, Vector3(0.8, 0, 0))
	var was := stool.position.x
	stool.kick(game.player)
	await wait_until(func() -> bool: return stool.position.x < was - 0.2, 3.0, "the stool to roll")
	var desk := game.floors.floor_root.get_node(^"Generated/Props/StacksDesk") as LibStacksDesk
	await stand_on(0, -17.0, -0.2)
	prompted(desk, "Open the drawer").use(game.player)
	equal((_saved(desk) as Array).count(true), 1, "open drawers")
	var glasses := game.floors.floor_root.get_node(^"Generated/Props/StacksSpectacles") as LibStacksSpectacles
	prompted(glasses, "Borrow").use(game.player)
	check(Hands.has(glasses, "pym_spectacles"), "no spectacles")
	prompted(glasses, "Mr. Pym").use(game.player)
	check(glasses.is_here, "the spectacles did not go back")


func test_lib_stacks_dust_keeps_what_is_written() -> void:
	var dust := await enter("StacksDust") as LibStacksDust
	await stand(dust, Vector3(0, 0, 0.75))
	var station := prompted(dust, "Write in the dust") as PropStation
	await use(station, "the dust")
	for x: int in range(60, 400, 20):
		dust.write_to(Vector2(x, 100 + (x % 40)))
	await physics_frames(2)
	var written := dust.written()
	check(written > 0.01, "nothing was written")
	station.leave()
	var state: Variant = _saved(dust)
	dust.wipe()
	check(dust.written() > 0.9, "the sleeve missed")
	dust.restore(state)
	check(absf(dust.written() - written) < 0.001, "the writing changed")


func test_lib_stacks_tube_answers_in_stamps() -> void:
	var tube := await enter("StacksTube") as LibStacksTube
	await stand_on(0, -16.0, 0.4)
	await use(prompted(tube, "Speak"), "the tube")
	await key(KEY_1)
	await wait_until(func() -> bool: return Captions.showing(tube) == "Yes.", 5.0, "an answer")
	await key(KEY_3)
	await wait_until(func() -> bool: return "That is" in Captions.showing(tube), 25.0, "a mark")
	await press(&"leave")
	check(game.player.station == null, "still at the tube")
