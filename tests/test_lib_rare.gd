extends LibSuite
## The rare books room of the grand library.


func seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _clear_way(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.28
	body.height = 1.5
	query.shape = body
	query.transform.origin = at + Vector3.UP * 0.95
	query.collision_mask = 1
	query.exclude = [game.player.get_rid()]
	return game.player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func test_every_manuscript_opens_and_turns() -> void:
	for name_: String in ["RareBelles", "RareApocalypse", "RareShahnama", "RareJeanne", "RareVoynich"]:
		var book := await enter(name_, 1) as LibRareCodex
		check(book.count() >= 10, name_ + " is too short")
		await stand(book, Vector3(0, -0.918, 0.75) if name_ != "RareVoynich" else Vector3(0, -0.785, 0.85))
		await use(prompted(book, "Read"), name_)
		await wait_until(func() -> bool: return book._pictures.size() >= 2, 8.0, "the pages of " + name_)
		check(book.turn(1), name_ + " does not turn")
		await wait_until(func() -> bool: return not book.is_turning(), 4.0, "the leaf to land")
		check(book.turn(-1), name_ + " does not turn back")
		game.player.station.leave()
		await physics_frames(2)
	check(((await enter("RareVoynich", 1)) as LibRareCodex).count() >= 40, "the cipher manuscript is not whole")


func test_an_initial_is_gilded_and_hung() -> void:
	var desk := await enter("RareGilding", 1) as LibRareGilding
	await stand(desk, Vector3(0, 0, 0.75))
	await use(prompted(desk, "Gild"), "the gilding desk")
	desk.choose(1)
	desk.take()
	var every := func(step: float, action: Callable) -> void:
		for y: int in int(1.0 / step):
			for x: int in int(1.0 / step):
				action.call(Vector2(x + 0.5, y + 0.5) * step)
	desk.pick(LibRareGilding.Tool.SIZE)
	every.call(0.05, func(at: Vector2) -> void: desk.touch(at))
	var dry := desk.page.stuck
	desk.lay(Vector2(0.5, 0.5))
	check(desk.page.stuck == dry, "gold holds on dry size")
	desk.moist = 20.0
	desk.pick(LibRareGilding.Tool.LEAF)
	every.call(0.1, func(at: Vector2) -> void: desk.lay(at))
	check(desk.page.stuck > 200, "no gold holds")
	desk.pick(LibRareGilding.Tool.SWEEP)
	every.call(0.05, func(at: Vector2) -> void: desk.touch(at))
	desk.pick(LibRareGilding.Tool.BURNISH)
	for i: int in 14:
		every.call(0.03, func(at: Vector2) -> void: desk.touch(at))
	await wait_until(func() -> bool: return library().has_stamp("gilded"), 3.0, "the stamp for gold")
	for tool_: int in [LibRareGilding.Tool.LAPIS, LibRareGilding.Tool.VERMILION, LibRareGilding.Tool.GREEN, LibRareGilding.Tool.ROSE]:
		desk.pick(tool_)
		every.call(0.03, func(at: Vector2) -> void:
			desk._kind = desk.page.kind_at(at)
			desk.touch(at))
	check(desk.page.painted > 400, "nothing is painted")
	var wall := await enter("RareFrames", 1) as LibRareFrames
	var before := wall.hung().filter(func(one: Variant) -> bool: return one != null).size()
	desk.hang()
	var list := wall.hung()
	check(list.filter(func(one: Variant) -> bool: return one != null).size() == before + 1, "it doesn't hang")
	check(JSON.stringify(list).length() < 400000, "the works are too large to save")
	var kept: Variant = JSON.parse_string(JSON.stringify(list))
	library().memory["gilded"] = kept
	wall.refresh()
	check(wall._sheets[before].visible, "it is gone after a save")
	game.player.station.leave()


func test_what_was_scraped_away() -> void:
	var desk := await enter("RarePalimpsest", 1) as LibRarePalimpsest
	await stand(desk, Vector3(0, 0, 0.7))
	await use(prompted(desk, "Look under"), "the lamp")
	for leaf: int in 4:
		for light: int in 4:
			for y: int in 20:
				for x: int in 12:
					desk.shine(Vector2((x + 0.5) / 12.0, (y + 0.5) / 20.0))
			desk.change_light(1)
		desk.turn_leaf(1)
	check(desk.read.size() >= 8, "only %d pieces can be read" % desk.read.size())
	check(library().has_stamp("scraped"), "no stamp for the palimpsest")
	game.player.station.leave()


func test_the_letter_is_mended() -> void:
	var bench := await enter("RareMender", 1)
	await stand(bench, Vector3(0, 0, 0.75))
	await use(prompted(bench, "Mend"), "the bench")
	for i: int in bench._pieces.size():
		bench.places[i] = (bench._pieces[i].get_meta(&"middle") as Vector2) + Vector2(0.004, -0.003)
		bench.turns[i] = 0.1
		check(bench.settle(i), "piece %d doesn't fit" % i)
	check(bench.step == 1, "the letter isn't whole")
	for seam: Vector2 in bench._seams:
		bench.paste_at(seam)
	check(bench.step == 2, "the paste isn't done")
	bench.lay_tissue()
	game.player.station.leave()
	await physics_frames(3)
	var letter := prompted(bench, "Read")
	check(letter != null and letter.collision_layer != 0, "the letter can't be read")
	var state: Dictionary = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.restore(state)
	check(bench.step == 3, "the mending isn't kept")


func test_a_letter_is_sealed_posted_and_answered() -> void:
	var desk := await enter("RareSealing", 1)
	await stand(desk, Vector3(0, 0, 0.65))
	await use(prompted(desk, "Seal"), "the wax")
	desk.set_process(false)
	desk.hand = desk.FLAME
	for i: int in 40:
		desk.advance(0.1, true)
	desk.hand = desk.FLAP
	for i: int in 40:
		desk.advance(0.1, true)
	desk._grip()
	check(desk.pressed == 0.0 and not desk._holding, "a seal holds in boiling wax")
	for i: int in 30:
		desk.advance(0.1, false)
	desk._grip()
	for i: int in 30:
		desk.advance(0.1, true)
	check(desk.step == 3, "it isn't sealed")
	game.player.station.leave()
	await physics_frames(3)
	await use(prompted(desk, "Take the letter"), "the letter")
	check(Hands.has(desk, "rare_letter"), "no letter in hand")
	var post := await enter("RarePostbox", 1)
	prompted(post, "Post").use(game.player)
	check(not Hands.has(desk, "rare_letter") and post.waiting.size() == 1, "it isn't posted")
	game.player.camera.look_at(post.global_position + Vector3(0, 0, 8))
	await stand_on(1, 14, -7)
	post._deliver()
	game.player.rotation.y = PI
	await physics_frames(3)
	post._deliver()
	check(post.has_answer(), "nobody answers")


func test_flowers_and_marks() -> void:
	var press := await enter("RarePress", 1)
	await stand(press, Vector3(0, 0, 0.65))
	await use(prompted(press, "Press"), "the press")
	press.choose(1)
	for i: int in 40:
		press.screw(0.1)
	press._dry()
	game.player.station.leave()
	await physics_frames(3)
	await use(prompted(press, "Take out"), "the flower")
	check(Hands.has(press, "rare_flower"), "no flower")
	Hands.of(game.player).discard()
	var table := await enter("RareWatermarks", 1)
	await stand(table, Vector3(0, 0, 0.7))
	await use(prompted(table, "Hold paper"), "the light table")
	for i: int in 7:
		var mark: int = table.SHEETS[table.sheet]
		if mark < 6:
			check(table.point(mark), "the mark doesn't match")
		else:
			table.point(0)
			table.point(1)
		table.change(1)
	check(table.matched.size() == 7, "not every sheet is matched")
	game.player.station.leave()


func test_a_chained_book_goes_as_far_as_its_chain() -> void:
	var desk := await enter("RareLectern", 1)
	await stand(desk, Vector3(0, 0, 0.75))
	await use(prompted(desk, "Take down"), "a chained book")
	check(Hands.of(game.player).item != null, "nothing in hand")
	await seconds(0.3)
	check(Hands.of(game.player).item != null, "the chain is too short to read by")
	await stand(desk, Vector3(0, 0, 3.4))
	await wait_until(func() -> bool: return Hands.of(game.player).item == null, 2.0, "the chain to pull the book home")
	check(desk._which == -1, "the book isn't back")


func test_the_air_and_the_gate() -> void:
	var air := await enter("RareAir", 1)
	var gate := await enter("RareGate", 1) as LibRareGate
	check(gate.open, "the gate is shut on arrival")
	air.reading = 49.0
	air.tick(20.0)
	check(air.reading < 49.0, "the air doesn't dry")
	prompted(gate, "Shut").use(game.player)
	air.tick(400.0)
	check(is_equal_approx(air.reading, 50.0), "the air doesn't come back")
	prompted(gate, "Open").use(game.player)
	await seconds(1.6)


func test_signing_the_book() -> void:
	var book := await enter("RareVisitors", 1)
	await stand(book, Vector3(0, 0, 0.7))
	await use(prompted(book, "Sign"), "the visitors' book")
	for i: int in 30:
		book.write_to(Vector2(80 + i * 16, 120 + 50 * sin(i * 0.9)))
	game.player.station.leave()
	await physics_frames(2)
	check(book.is_signed(), "no name in the book")
	book.restore(JSON.parse_string(JSON.stringify(book.capture())))
	check(book.is_signed(), "the name isn't kept")
	await stand_on(1, 14, -7.4)
	game.player.rotation.y = -PI / 2.0
	await physics_frames(3)
	book._look_round()
	check(book.visited, "nobody else signs")


func test_the_rest_of_the_room() -> void:
	var counter := await enter("RareCounter", 1)
	await stand(counter, Vector3(0, -0.74, 0.85))
	await use(prompted(counter, "Count"), "the counting frame")
	for i: int in 4:
		counter.slide_to(0.0)
		counter.change(1)
	check(counter.tried.size() == 4, "a card doesn't slide")
	game.player.station.leave()
	var glass := await enter("RareVitrine", 1)
	await stand(glass, Vector3(0, 0, 0.75))
	await use(prompted(glass, "Look through"), "the glass case")
	for find: Array in glass.FINDS:
		var place: Rect2 = [glass.BIBLE, glass.FOLIO][find[0]]
		glass.hand = place.position + place.size * (find[1] as Vector2)
		await seconds(1.2)
	check(glass.found() == 5, "the lens finds %d of 5" % glass.found())
	glass.hand = glass.TINY
	await seconds(1.0)
	check(glass._large.visible, "the tiny book can't be read")
	game.player.station.leave()
	var desk := await enter("RareSorrel", 1)
	prompted(desk, "Open the drawer").use(game.player)
	prompted(desk, "Put on").use(game.player)
	check(desk.worn, "the gloves stay in the drawer")
	for i: int in 3:
		prompted(desk, "Ring").use(game.player)
	var grille := await enter("RareGrille1", 1)
	prompted(grille, "Open").use(game.player)
	await seconds(0.8)


func test_the_ways_in_are_clear() -> void:
	await enter("RareGate", 1)
	var up := Building.elevation(28) + HEIGHTS[1]
	for spot: Vector2 in [Vector2(9.6, -5.2), Vector2(9.6, -6.0), Vector2(9.3, -6.4), Vector2(8.2, -8), Vector2(9.0, -8.0), Vector2(9.7, -8), Vector2(9.7, -11.2), Vector2(14, -12), Vector2(17.95, -9.7), Vector2(18.7, -9.7), Vector2(18.8, -12.5), Vector2(18.8, -6.5), Vector2(14.1, -7.5)]:
		check(_clear_way(Vector3(spot.x, up, spot.y)), "something stands in the way at %s" % spot)
