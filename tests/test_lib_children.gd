extends LibSuite
## Mrs. Adeyemi's room: the pop-up book, story hour and everything on the low tables.


func seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


func _json(state: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(state))


func test_the_pop_up_book_stands_up_around_the_player() -> void:
	var book: LibChildrenPopup = await enter("ChildrenPopup")
	book.restore({})
	await stand(book, Vector3(0, 0.15, 1.95))
	check(book.spread == 0, "it should lie open at the wood")
	# Walk in between the wolf and the girl, as a player does.
	game.player.place(book.to_global(Vector3(0, 0.16, 1.9)), book.global_rotation.y)
	await physics_frames(5)
	Input.action_press(&"forward")
	await physics_frames(50)
	Input.action_release(&"forward")
	await physics_frames(5)
	var here := book.to_local(game.player.global_position)
	check(here.z < 0.8 and here.y > 0.1, "the player should have walked onto the pages, not %s" % here)
	check(library().has_stamp("popup"), "standing inside a book is worth a stamp")
	var crank := prompted(book, "Turn the page")
	for i: int in 4:
		crank.use(game.player)
		check(book.is_turning(), "the crank should turn the page")
		await seconds(LibChildrenPopup.SECONDS + 0.4)
		check(book.spread == i + 1, "page %d should lie open, not %d" % [i + 1, book.spread])
	check(crank.prompt == "Turn back to the beginning", "the last page goes back to the first")
	prompted(book, "The page before").use(game.player)
	await seconds(LibChildrenPopup.SECONDS + 0.4)
	check(book.spread == 3, "the ribbon should turn one back")
	crank.use(game.player)
	await seconds(LibChildrenPopup.SECONDS + 0.4)
	crank.use(game.player)
	await seconds(LibChildrenPopup.REWIND * 4 + 0.8)
	check(book.spread == 0, "it should be at the beginning again")


func test_nothing_of_paper_is_solid_and_every_piece_folds_flat() -> void:
	var book: LibChildrenPopup = await enter("ChildrenPopup")
	for spread: int in 5:
		for open: float in [PI, 1.6, 0.05]:
			book._unfold(spread, open)
			for piece: Dictionary in book._pieces[spread]:
				for node: Node3D in piece.nodes:
					var box := node.transform * (node as MeshInstance3D).get_aabb()
					check(node.find_children("*", "CollisionShape3D").is_empty(), "paper must not be solid")
					if open < 0.1: # Nearly shut: all of it lies between the two pages.
						var h := open / 2.0
						for corner: int in 8:
							var at := box.get_endpoint(corner)
							check(at.y < LibChildrenPopup.WIDE + 0.3 and absf(at.z) < LibChildrenPopup.DEEP / 2 + 0.35, "%s sticks out of the shut book at %s" % [piece.fact.id, at])
							check(absf(at.x) < at.y * tan(h) + 0.16, "%s goes through the page at %s" % [piece.fact.id, at])
	book._settle()


func test_tabs_move_the_paper_and_are_remembered() -> void:
	var book: LibChildrenPopup = await enter("ChildrenPopup")
	for spread: int in 5:
		book.restore({"spread": spread})
		await get_tree().process_frame
		var tab: Interactable = book._tabs[spread]
		check(tab.enabled and tab.collision_layer == Interactable.LAYER, "the tab of the open page can be pulled")
		tab.use(game.player)
		await seconds(1.0)
		check(book._pull[spread] > 0.9, "it should be out")
	check(book._window.visible, "the paper Lanthorn should have its light on")
	var saved: Variant = _json(book.capture())
	book.restore({})
	check(not book._window.visible, "and off")
	book.restore(saved)
	check(book.spread == 4 and book._window.visible, "the page and the light should come back")
	book.restore({})


func test_story_hour() -> void:
	var story: LibChildrenStory = await enter("ChildrenStory")
	story.restore({})
	await stand(story, Vector3(-0.2, 0, 0.3))
	prompted(story, "Put The Real Princess").use(game.player)
	var bell := prompted(story, "Ring for The Real Princess")
	bell.use(game.player)
	await seconds(3.0)
	check(story.is_reading() and story.picture() == 0, "the first slide should show")
	check(Captions.showing(story).contains("There was once a prince"), "the words should be read: " + Captions.showing(story))
	check(story._swing > 0.02, "the chair should rock")
	bell.use(game.player)
	check(not story.is_reading(), "the bell stops it too")
	# Skip through, as if every line had been read out.
	story.ring()
	for i: int in 60:
		if not story.is_reading():
			break
		story._wait = 0.0
		story._process(0.01)
		story._voice.quiet()
		story._voice.said.emit("")
	check(not story.is_reading() and int(story.heard.get("princess", 0)) == 1, "it should have come to the end")
	check(library().has_stamp("story"), "staying for the story is worth a stamp")
	var saved: Variant = _json(story.capture())
	story.restore({})
	story.restore(saved)
	check(int(story.heard.princess) == 1 and story.chosen == 3, "what was heard is kept, and the next tale stands in front")


func test_every_line_and_picture_of_the_tales_is_there() -> void:
	await enter("ChildrenStory")
	for tale: Dictionary in (Building.read_json(LibChildrenStory.DATA) as Dictionary).tales:
		var seconds_long := 0.0
		for line: Dictionary in tale.lines:
			check(not Voice.text_of("lib_children/" + line.line).is_empty(), "no words for " + line.line)
			check(ResourceLoader.exists(LibChildrenStory.SLIDE % [tale.id, int(line.picture)]), "no slide for " + line.line)
			var path: String = "res://art/voices/lib_children/%s.ogg" % line.line
			check(ResourceLoader.exists(path), "no recording of " + line.line)
			if ResourceLoader.exists(path):
				seconds_long += (load(path) as AudioStream).get_length() + LibChildrenStory.BREATH
		check(seconds_long > 110.0 and seconds_long < 330.0, "%s takes %d seconds" % [tale.id, seconds_long])


func test_every_cushion_and_nook_can_be_sat_in() -> void:
	await enter("ChildrenBoat")
	var count := 0
	for seat: Node in game.floors.floor_root.get_node("Generated/Props").find_children("*", "Seat", true, false):
		if not String(game.floors.floor_root.get_node("Generated/Props").get_path_to(seat)).begins_with("Children"):
			continue
		count += 1
		await stand_on(0, 11.0, -9.0)
		(seat as Seat).use(game.player)
		await physics_frames(2)
		check(game.player.seat == seat, "cannot sit on %s" % seat.get_parent().name)
		game.player.stand()
	check(count >= 14, "only %d places to sit" % count)


func test_the_boat_rocks_and_its_lamp_is_kept() -> void:
	var boat: LibChildrenBoat = await enter("ChildrenBoat")
	prompted(boat, "Give the boat a push").use(game.player)
	await seconds(1.0)
	check(absf(boat._hull.rotation.z) > 0.005, "it should rock")
	prompted(boat, "Turn down the lamp").use(game.player)
	var saved: Variant = _json(boat.capture())
	boat.restore({"lit": true})
	boat.restore(saved)
	check(not boat.is_lit and not boat._lamp.visible, "the lamp stays down")
	boat.light(true, true)


func test_the_tree_the_curtain_and_the_moons() -> void:
	var tree: LibChildrenTree = await enter("ChildrenTree")
	prompted(tree, "Draw the curtain").use(game.player)
	await seconds(1.2)
	check(tree._curtain.scale.x > 0.95, "the curtain should be drawn")
	tree.restore(_json(tree.capture()))
	check(tree.is_drawn, "and stay so")
	tree.draw_curtain(false, true)
	var moons: LibChildrenMoons = await enter("ChildrenMoons")
	var was := moons.phase
	prompted(moons, "Pull the star").use(game.player)
	check(moons.phase == (was + 1) % 8, "the moons should be a little older")
	moons.restore(_json(moons.capture()))
	check(moons.phase == (was + 1) % 8, "and remember")


func test_the_figure_in_the_dollhouse_follows_unseen() -> void:
	var house: LibChildrenDollhouse = await enter("ChildrenDollhouse")
	house.open(false, true)
	house.restore({})
	# Every room of the building has its place in the house.
	var y := Building.elevation(28)
	for spot: Array in [[Vector3(-14, y, -8), "stacks"], [Vector3(-14, y + 4.4, -8), "stacks_high"], [Vector3(0, y, 9), "hall"], [Vector3(0, y + 4.4, 2.5), "hall"], [Vector3(0, y, -9), "bindery"], [Vector3(0, y + 4.4, -9), "maps"], [Vector3(14, y, -9), "children"], [Vector3(14, y + 4.4, -9), "rare"]]:
		check(house.find(spot[0]).get("id", "") == spot[1], "%s should be %s" % [spot[0], spot[1]])
	check(house.find(Vector3(0, y, 0)).is_empty(), "the elevator isn't in it")
	house._trail.clear()
	house.note(Vector3(0, y, 9), 0.0)
	for i: int in 32:
		house._next = 0.0
		house._process(0.01)
	check(house.room == "hall", "a minute later it should be in the Reading Room, not " + house.room)
	# With the front open and somebody looking, it stays where it is.
	house.open(true, true)
	await stand(house, Vector3(0, 0, 1.2))
	game.player.place(game.player.global_position, house.global_rotation.y, -0.3)
	await seconds(0.3)
	house.follow({"at": Vector3(0, y, -9), "yaw": 0.0})
	check(house.room == "hall", "it must not move while it can be seen")
	house.open(false, true)
	house.follow({"at": Vector3(0, y, -9), "yaw": 0.0})
	check(house.room == "bindery", "but it does behind the closed front")
	house.light_up("maps", true, true)
	var saved: Variant = _json(house.capture())
	house.light_up("maps", false, true)
	house.restore(saved)
	check(house.room == "bindery" and house._lamps["maps"].visible, "its lamps and its place are kept")
	house.light_up("maps", false, true)


func test_making_a_picture_and_hanging_it_up() -> void:
	var table: LibChildrenStamps = await enter("ChildrenStamps")
	table.restore({})
	await stand(table, Vector3(0, 0, 0.8))
	(table.get_node("Station") as PropStation).use(game.player)
	await get_tree().process_frame
	for code: Key in [KEY_SPACE, KEY_X, KEY_C, KEY_SPACE, KEY_R, KEY_SPACE]:
		await key(code)
	check(table.marks.size() == 3 and int(table.marks[1][0]) == 1 and int(table.marks[1][1]) == 1, "three stamps, not %s" % [table.marks])
	await key(KEY_BACKSPACE)
	check(table.marks.size() == 2, "one taken back")
	await key(KEY_H)
	check(table.hung.size() == 1 and table.marks.is_empty(), "it should hang on the string")
	(table.get_node("Station") as PropStation).leave()
	var saved: Variant = _json(table.capture())
	table.restore({})
	table.restore(saved)
	check(table.hung.size() == 1 and table._line_up.size() == 1, "and stay there")


func test_the_train_spells() -> void:
	var train: LibChildrenTrain = await enter("ChildrenTrain")
	train.restore("")
	(train.get_node("Station") as PropStation).use(game.player)
	for code: Key in [KEY_C, KEY_A, KEY_T]:
		await key(code)
	check(train.word == "CAT", "it should say CAT, not " + train.word)
	await key(KEY_ENTER)
	check(train.is_out(), "the train should leave")
	await seconds(5.2)
	check(not train.is_out() and train.word == "DOG", "it should come back with DOG, not " + train.word)
	(train.get_node("Station") as PropStation).leave()
	for answer: String in LibChildrenTrain.ANSWERS.values():
		check(answer.length() <= LibChildrenTrain.MOST, answer + " doesn't fit")


func test_the_jar_the_flip_book_and_the_shadows() -> void:
	var jar: LibChildrenJar = await enter("ChildrenJar")
	jar.restore({})
	check(jar._marbles.instance_count == 413 and jar.top() < 0.205, "413 marbles should fit in the jar, not up to %.3f" % jar.top())
	(jar.get_node("Station") as PropStation).use(game.player)
	for code: Key in [KEY_4, KEY_1, KEY_3, KEY_ENTER]:
		await key(code)
	check(jar.count == 414 and jar._marbles.instance_count == 414, "one more drops in after the right answer")
	(jar.get_node("Station") as PropStation).leave()
	jar.restore(_json(jar.capture()))
	check(jar.count == 414, "and it stays")
	var flip: LibChildrenFlip = await enter("ChildrenFlip")
	(flip.get_node("Station") as PropStation).use(game.player)
	await seconds(0.2)
	Input.action_press(&"fire")
	await seconds(3.4)
	Input.action_release(&"fire")
	check(flip.page() == LibChildrenFlip.FRAMES - 1, "it should have run to the end, not %d" % flip.page())
	(flip.get_node("Station") as PropStation).leave()
	var shadows: LibChildrenShadows = await enter("ChildrenShadows")
	(shadows.get_node("Station") as PropStation).use(game.player)
	await key(KEY_3)
	check(shadows.shape == 2, "3 is the deer")
	await seconds(LibChildrenShadows.ALONE + 3.0)
	check(shadows.is_visited(), "somebody should have come")
	(shadows.get_node("Station") as PropStation).leave()


func test_being_measured_and_the_excuses() -> void:
	var post: LibChildrenHeights = await enter("ChildrenHeights")
	post.restore([])
	var ivy: Array = LibChildrenHeights.MARKS.filter(func(mark: Array) -> bool: return mark[0] == "Ivy")
	check(ivy.size() == 4 and ivy.all(func(mark: Array) -> bool: return mark[2] == ivy[0][2]), "Ivy never grows")
	await stand(post, Vector3(0, 0, 0.6))
	prompted(post, "Be measured").use(game.player)
	check(post.own.size() == 1 and post.own[0] > 1.6 and post.own[0] < 1.95, "a grown-up's height, not %s" % [post.own])
	post.restore(_json(post.capture()))
	check(post.own.size() == 1, "the mark stays")
	var desk: LibChildrenDesk = await enter("ChildrenDesk")
	check(not desk._notes[0].enabled, "nothing to read in a shut drawer")
	prompted(desk, "Open the drawer").use(game.player)
	await seconds(0.7)
	check(desk._notes.all(func(note: Document) -> bool: return note.enabled and note.visible), "six excuses")
	desk.open(false, true)
	var globe: LibChildrenGlobe = await enter("ChildrenGlobe")
	prompted(globe, "Put out the globe").use(game.player)
	globe.restore(_json(globe.capture()))
	check(not globe.is_lit, "it stays out")
	globe.light(true, true)
	prompted(globe, "Spin the globe").use(game.player)
