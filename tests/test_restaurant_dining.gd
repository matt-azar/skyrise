extends RestaurantSuite
## The dining room: table seven, the two crafts, and what a guest can touch.


func test_restaurant_dining_table_is_laid_by_ruler() -> void:
	var table := await enter("DiningLaying") as RestDiningLaying
	await reach(table, Vector3(0, 0, 1.0), table.get_node(^"Station") as Interactable, "the unlaid table")
	var station := table.get_node(^"Station") as PropStation
	check(station.in_use(), "the station did not start")
	for id: String in RestDiningLaying.PIECES:
		table.lift(id)
		table.slide_to(RestDiningLaying.MIDDLE + (RestDiningLaying.PIECES[id][2] as Vector2) + Vector2(0.001, 0))
		table.set_down()
	check(table.is_done(), "the table is not laid")
	check(table.score() < 1.5, "a millimeter out was measured as %.1f" % table.score())
	await wait_until(func() -> bool: return not station.in_use(), 6.0, "the verdict")
	equal((restaurant().get_tree().get_first_node_in_group(RestDiningTube.GROUP).get(&"voice") as Voice).line, "restaurant_dining/laid_best", "what Anselme said")
	var kept := saved(table)
	table.clear()
	equal(table.laid.size(), 0, "pieces left after clearing")
	table.restore(kept)
	check(table.is_done() and table.score() < 1.5, "the laid table was not kept")
	# A course can be served there now.
	Hands.of(game.player).take(RestDish.held("sole", 0.9))
	await get_tree().create_timer(0.8).timeout
	await reach(table, Vector3(0, 0, 0.95), find(table.place, "A place"), "the laid place")
	check(table.place.is_full(), "nothing was set down")


func test_restaurant_dining_piece_follows_the_mouse() -> void:
	var table := await enter("DiningLaying") as RestDiningLaying
	await reach(table, Vector3(0, 0, 1.0), table.get_node(^"Station") as Interactable, "the unlaid table")
	await get_tree().create_timer(1.0).timeout
	var camera := get_viewport().get_camera_3d()
	var click := func(at: Vector2) -> void:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = camera.unproject_position(table.to_global(Vector3(at.x, RestDiningLaying.TOP, at.y)))
		table._on_pressed(event)
	var fork: Array = RestDiningLaying.PIECES["fork"]
	click.call(fork[1])
	check(not table.laid.has("fork"), "the fork was laid before it was moved")
	click.call(RestDiningLaying.MIDDLE + (fork[2] as Vector2) + Vector2(0.02, 0))
	check(table.laid.has("fork"), "the fork was not set down")
	check(absf(table.miss("fork") - 20.0) < 3.0, "20 mm out was measured as %.1f" % table.miss("fork"))


func test_restaurant_dining_every_napkin_folds() -> void:
	var board := await enter("DiningFolding") as RestDiningFolding
	await reach(board, Vector3(-0.2, 0, 0.8), board.get_node(^"Station") as Interactable, "the folding board")
	for id: String in RestDiningFolding.STEPS:
		board.begin(id)
		for step: Array in RestDiningFolding.STEPS[id]:
			equal(board.now(), step, "step of the " + id)
			if step[1] is String:
				board.grab(Vector2.ZERO)
				await wait_until(func() -> bool: return not board._busy, 4.0, "the %s to be turned" % id)
				continue
			board.grab(step[1])
			board.drag_to((step[2] as Vector2) + Vector2(0.01, 0))
			board.let_go()
			var area := 0.0
			for leaf: RestDiningFolding.Leaf in board._leaves:
				for i: int in leaf.corners.size():
					area += leaf.corners[i].cross(leaf.corners[(i + 1) % leaf.corners.size()]) / 2.0 * (1.0 if not Geometry2D.is_polygon_clockwise(leaf.corners) else -1.0)
			check(absf(absf(area) - 1.0) < 0.01, "the cloth of the %s changed its size: %.3f" % [id, area])
		equal(board.made, id, "napkin on the plate")
	check(board.quality > 0.8, "a careful fold was judged %.2f" % board.quality)
	(board.get_node(^"Station") as PropStation).leave()
	await get_tree().create_timer(0.8).timeout
	await reach(board, Vector3(0.45, 0, 0.8), find(board, "Take the swan"), "the swan")
	check(Hands.has(board, "napkin:swan"), "no swan in hand")
	# It stands on table seven instead of the one there.
	var seven := await enter("DiningSeven") as RestDiningSeven
	seven.stage = RestDiningSeven.LAID
	seven._show()
	seven._use_napkin(game.player)
	equal(seven.napkin, "swan", "napkin on table seven")


func test_restaurant_dining_a_loose_corner_springs_back() -> void:
	var board := await enter("DiningFolding") as RestDiningFolding
	board.begin("mitre")
	board.grab(Vector2(0, -0.5))
	board.drag_to(Vector2(0, 0.1))
	board.let_go()
	equal(board.step, 0, "steps done by half a fold")
	equal(board._leaves.size(), 1, "layers of cloth")


func test_restaurant_dining_table_seven() -> void:
	var seven := await enter("DiningSeven") as RestDiningSeven
	var chair := await enter("DiningSevenChair")
	await stand(seven, Vector3(-0.85, 0, 1.2))
	(chair.get_node(^"Seat1") as Seat).use(game.player)
	await get_tree().create_timer(0.8).timeout
	var heard: Array[Dictionary] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"bell":
			heard.append(about))
	await use_seated(find(seven, "Ring for service"), "the bell")
	equal(heard, [{"at": "dining"}] as Array[Dictionary], "news of the bell")
	var tube := await enter("DiningTube") as RestDiningTube
	await wait_until(func() -> bool: return tube.voice.line == "restaurant_dining/bell_1", 4.0, "an answer")
	# All seven courses can be eaten here.
	for course: String in Personne.COURSES:
		Hands.of(game.player).take(RestDish.held(course, 0.8))
		seven.place.use(game.player)
		check(seven.place.is_full(), "no %s on the table" % course)
		for i: int in 3:
			seven.place.use(game.player)
		check(not seven.place.is_full(), "the %s was not finished" % course)
		seven.place.use(game.player)
		Hands.of(game.player).discard()
	check(restaurant().has_star(), "no third star after seven courses")
	equal(seven.stage, RestDiningSeven.PAID, "the end of dinner")
	check(seven.crumbs, "no crumbs after dinner")
	game.player.stand()


func use_seated(thing: Interactable, what: String) -> void:
	var way := (thing.global_position - game.player.camera.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()
	equal(game.player.target, thing, "looking at " + what)
	await press(&"interact")


func test_restaurant_dining_nobody_dines_unwatched() -> void:
	var seven := await enter("DiningSeven") as RestDiningSeven
	await stand(seven, Vector3(0, 0, -1.6))
	await look_at_point(seven.to_global(Vector3(0, 0.76, 0)))
	var before := seven.stage
	await get_tree().create_timer(RestDiningSeven.EVERY + 2.0).timeout
	equal(seven.stage, before, "dinner while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return seven.stage != before, 4.0, "nobody to start")
	seven.advance()
	seven.wine = 0.5
	var kept := saved(seven)
	seven.restore({})
	seven.restore(kept)
	equal(seven.stage, before + 2, "stage after a save")
	equal(seven.wine, 0.5, "wine after a save")


func test_restaurant_dining_lectern_orders_and_marks() -> void:
	var lectern := await enter("DiningLectern") as RestDiningLectern
	var tickets: Array[String] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"ticket":
			tickets.append(String(about.course)))
	await reach(lectern, Vector3(0, 0, 0.8), find(lectern, "Sole"), "the sole on the menu")
	equal(tickets, ["sole"] as Array[String], "tickets sent")
	check(not lectern.is_marked("sole"), "marked before it was served")
	restaurant().serve("sole", 0.7)
	check(lectern.is_marked("sole"), "not marked after it was served")
	restaurant().memory["menu"] = {"title": "Supper for Nobody", "motto": "Quietly"}
	restaurant().tell(&"menu", {})
	equal(lectern._title.text, "Supper for Nobody", "title on the lectern")
	var kept: Variant = JSON.parse_string(JSON.stringify(lectern.capture()))
	lectern.restore([])
	lectern.restore(kept)
	equal(lectern.ordered, ["sole"] as Array[String], "orders after a save")


func test_restaurant_dining_small_things() -> void:
	var waiter := await enter("DiningGueridon")
	await reach(waiter, Vector3(-0.9, 0, 0.2), find(waiter, "Take the crumb scraper"), "the crumb scraper")
	check(Hands.has(waiter, "crumb_scraper"), "no scraper in hand")
	var seven := await enter("DiningSeven") as RestDiningSeven
	seven.crumbs = true
	seven._show()
	seven._use_crumbs(game.player)
	check(not seven.crumbs, "the crumbs are still there")
	var bucket := await enter("DiningBucket")
	await reach(bucket, Vector3(0.8, 0, 0), find(bucket, "Take the bottle"), "the bottle")
	seven.wine = 0.0
	seven._use_glass(game.player)
	equal(seven.wine, 1.0, "wine in the glass")
	var curtains := await enter("DiningWindow3") as Prop
	await reach(curtains, Vector3(0.9, 0, 0.9), find(curtains, "Close the curtains"), "the curtains")
	equal(curtains.call(&"capture"), true, "curtains drawn")
	var buffet := await enter("DiningBuffetWest")
	await reach(buffet, Vector3(-0.4, 0, 1.0), find(buffet, "Open the drawer"), "a drawer")
	check(find(buffet, "Close the drawer") != null, "the drawer did not open")
	var set_ := await enter("DiningWestInnerSet") as Prop
	(set_.get(&"_handles") as Array)[0].use(game.player)
	equal((set_.get(&"loose") as Array).size(), 1, "napkins shaken out")
	var violin := await enter("DiningViolin") as Prop
	await reach(violin, Vector3(0.72, 0, 0.9), find(violin, "Pluck"), "the violin")
	equal((violin.get(&"played") as Array).size(), 1, "notes played")
