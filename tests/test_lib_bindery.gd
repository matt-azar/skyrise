extends LibSuite
## The bindery: a book from its first word to its shelf, and everything beside it.

const BENCHES: Array[String] = ["BinderyFrame", "BinderyPress", "BinderyFolding", "BinderyBench", "BinderyNip", "BinderyShears", "BinderyIsland", "BinderyFinish"]


## Does a bench's steps the way a player does, holding and letting go of E. Leaves
## halfway through each step, saves and loads, and comes back, if `leaving`.
func do_bench(id: String, leaving := false) -> void:
	var bench := await enter(id) as LibBinderyBench
	equal(LibBinderyJob.stage(bench), LibBinderyJob.STAGES.find(bench.stage), "the stage before " + id)
	var station := bench._station
	station.use(game.player)
	check(game.player.station == station, "could not begin at " + id)
	var guard := 0
	while LibBinderyJob.book(bench).stage == bench.stage and game.player.station == station and guard < 40:
		guard += 1
		var step := bench.phase()
		await physics_frames(3)
		if bench.steps[step].has("pick"):
			await press(&"right")
			await press(&"back")
			await press(&"fire")
			await settle()
			continue
		if leaving:
			bench.work(0.45)
			await press(&"leave")
			await round_trip()
			equal(bench.phase(), step, "the step at %s after coming back" % id)
			check(absf(float(bench.job().along) - 0.45) < 0.02, "%s forgot how far step %d had come" % [id, step])
			station.use(game.player)
			await physics_frames(3)
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return bench.phase() != step or LibBinderyJob.book(bench).stage != bench.stage or game.player.station != station, 9.0, "step %d at %s" % [step, id])
		Input.action_release(&"fire")
	await settle()
	check(game.player.station == null, "still at %s when it is done" % id)


## Saves the floor as JSON and puts it back.
func round_trip() -> void:
	var library := library()
	var saved: Variant = JSON.parse_string(JSON.stringify(library.capture()))
	library.restore(saved)
	await physics_frames(2)


func write(title: String, author: String, words: String) -> void:
	var desk := await enter("BinderyDesk") as LibBinderyDesk
	desk._station.use(game.player)
	await settle()
	check(desk.editor != null, "no sheet of paper")
	desk.editor.title.text = title
	desk.editor.title.text_changed.emit(title)
	desk.editor.author.text = author
	desk.editor.author.text_changed.emit(author)
	desk.editor.text.text = words
	desk.editor._on_text()
	desk.editor._send()
	await settle()
	check(game.player.station == null, "still at the desk")


func test_lib_bindery_a_book_from_first_word_to_shelf() -> void:
	await write("The Long Way Down", "M. Reader", "# One\n\nIt was late.\n\nThe lamps were lit, and nobody was there.\n\n# Two\n\nShort lines,\nleft alone.")
	for id: String in BENCHES:
		await do_bench(id)
	var library := library()
	var mine := LibBooks.own(library)
	equal(mine.keys(), ["own_1"], "the player's books")
	var book: Dictionary = mine["own_1"]
	equal(book.title, "The Long Way Down", "title")
	equal(book.mark, "Z 1", "mark")
	equal((LibBooks.text("own_1", library).chapters as Array).size(), 2, "chapters")
	equal(LibBooks.text("own_1", library).chapters[1].paragraphs, ["Short lines,\nleft alone."], "verse")
	check(library.has_stamp("bound") and library.has_stamp("printed"), "no stamps")
	equal(LibBooks.author(book), "M. Reader", "author")
	check(Hands.has(library, "book:own_1"), "the new book is not in the hand")
	var shelf: LibCase = null
	for one: Node in get_tree().get_nodes_in_group(&"lib_cases"):
		if (one as LibCase).case_id == book.case:
			shelf = one as LibCase
	check(shelf != null, "no shelf called " + String(book.case))
	check(shelf.handle_of("own_1") != null, "no place on the shelf")
	check(not shelf.is_home("own_1"), "the book is in two places")
	shelf.handle_of("own_1").use(game.player)
	await physics_frames(3)
	check(shelf.is_home("own_1"), "the book did not go on its shelf")
	# It is still there after a save, and can be read.
	await round_trip()
	check(shelf.is_home("own_1") and shelf.handle_of("own_1") != null, "the book was lost")
	await stand(shelf, shelf.to_local(shelf.place_of("own_1")) * Vector3(1, 0, 1) + Vector3(0, 0, 0.9))
	var hold := shelf.handle_of("own_1")
	await look_at_point(hold.global_position)
	var eye := game.player.camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, eye - game.player.camera.global_basis.z * 2.2)
	ray.collide_with_areas = true
	print("DEBUG ", shelf.name, " ", shelf.case_id, " ", hold.global_position, " ", eye, " ", game.player.get_world_3d().direct_space_state.intersect_ray(ray), " ", game.player.camera.global_basis.z)
	await use(hold, "the player's book on its shelf")
	check(Hands.has(library, "book:own_1"), "cannot take the book down")
	var reader := LibReader.open(game.player, "own_1")
	await settle()
	check(reader != null and LibReader.is_open(library), "the book will not open")
	var words := ""
	for page: int in range(reader.book.first_page(), reader.book.last_page() + 1):
		words += reader.book.text_on(page).replace("\n", " ")
	check("nobody was there" in words and "left alone" in words, "not the player's words: " + words.left(80))
	reader.close()
	await wait_until(func() -> bool: return not LibReader.is_open(library), 3.0, "the book to close")


func test_lib_bindery_every_step_waits_for_the_binder() -> void:
	await write("Halfway", "", "Some words.")
	for id: String in BENCHES:
		await do_bench(id, true)
	check(LibBooks.own(library()).has("own_1"), "no book")


func test_lib_bindery_a_book_can_be_taken_apart() -> void:
	await write("First", "A", "One.")
	var desk := await enter("BinderyDesk") as LibBinderyDesk
	var id := LibBinderyJob.finish(desk)
	equal(id, "own_1", "the first book")
	var shelf := await enter("BinderyCase1") as LibCase
	check(shelf.is_home(id), "not on the shelf")
	await write("Second", "B", "Two.")
	check(LibBinderyJob.unbind(desk, id), "it would not come apart")
	await settle()
	equal(LibBinderyJob.book(desk).title, "First", "the draft on the desk")
	equal(LibBinderyJob.book(desk).text, "One.", "its words")
	equal(LibBinderyJob.shop(desk).drawer[0].title, "Second", "the draft in the drawer")
	check(shelf.handle_of(id) == null, "its place is still on the shelf")
	LibBinderyJob.take_out(desk, 0)
	equal(LibBinderyJob.book(desk).title, "Second", "the draft out of the drawer")


func test_lib_bindery_twelve_books_are_enough() -> void:
	var desk := await enter("BinderyDesk") as LibBinderyDesk
	for i: int in LibBinderyJob.MOST:
		LibBinderyJob.book(desk).title = "Book %d" % (i + 1)
		LibBinderyJob.book(desk).case = "hall_west_1" if i % 2 == 0 else "bindery_case_1"
		check(not LibBinderyJob.finish(desk).is_empty(), "book %d" % (i + 1))
	LibBinderyJob.book(desk).title = "One too many"
	check(LibBinderyJob.finish(desk).is_empty(), "a thirteenth book")
	equal(LibBinderyJob.book(desk).title, "One too many", "the thirteenth is still on the bench")
	var shelf := await enter("BinderyCase1") as LibCase
	var places: Array[float] = []
	for i: int in 6:
		places.append((shelf._real["own_%d" % (i * 2 + 2)].at as Transform3D).origin.x)
	for i: int in 5:
		check(places[i + 1] - places[i] > 0.012, "books stand in each other")


func test_lib_bindery_the_editor() -> void:
	var desk := await enter("BinderyDesk") as LibBinderyDesk
	await stand(desk, Vector3(-0.12, 0, 0.75))
	await use(desk._station, "the typewriter")
	await settle()
	var editor := desk.editor
	editor.text.grab_focus()
	for letter: String in "hello e":
		var event := InputEventKey.new()
		event.unicode = letter.unicode_at(0)
		event.keycode = OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	equal(editor.text.text, "hello e", "typed words")
	equal(LibBinderyJob.book(desk).text, "hello e", "the draft in memory")
	editor.text.text = "x".repeat(25000)
	editor._on_text()
	equal(String(LibBinderyJob.book(desk).text).length(), LibBinderyJob.LONGEST, "the longest book")
	editor._begin("New", "Words")
	equal(LibBinderyJob.shop(desk).drawer.size(), 1, "drafts in the drawer")
	editor._commonplace()
	check(String(LibBinderyJob.book(desk).text).length() > 10, "an empty commonplace book")
	editor._new_chapter()
	check("# Chapter 1" in editor.text.text, "no new chapter")
	await press(&"leave")
	await settle()
	check(game.player.station == null and desk.editor == null, "Esc did not put the paper away")


func test_lib_bindery_chapters() -> void:
	var list := LibBinderyJob.chapters("A long line that goes on for more than sixty letters, which makes it prose and not a line of verse.\nAnother long line that goes on for more than sixty letters, so it is a paragraph of its own.\n\n#Next\nshort\nlines *")
	equal(list.size(), 2, "chapters")
	equal((list[0].paragraphs as Array).size(), 2, "paragraphs")
	equal(list[1].title, "Next", "title")
	equal(list[1].paragraphs, ["short\nlines ·"], "verse")
	equal(LibBinderyJob.chapters("").size(), 1, "a blank book")


## Every quotation is word for word in its book, once the books are here.
func test_lib_bindery_quotations_are_exact() -> void:
	for quote: Dictionary in LibBinderyJob.data().quotes:
		var text := LibBooks.text(String(quote.book))
		if text.is_empty():
			continue
		var found := false
		for chapter: Dictionary in text.chapters:
			for paragraph: String in chapter.paragraphs:
				found = found or String(quote.words) in paragraph
		check(found, "not in %s: %s" % [quote.book, String(quote.words).left(50)])


func test_lib_bindery_cards() -> void:
	var press_table := await enter("BinderyCardPress") as LibBinderyCardPress
	var station := press_table._station
	await stand(press_table, Vector3(0, 0, 0.75))
	await use(station, "the little press")
	check(press_table.order != null, "nothing to fill in")
	press_table.about.line_1 = "Ada"
	press_table.order.ordered.emit()
	await physics_frames(3)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return press_table.step == 2, 4.0, "the ink")
	Input.action_release(&"fire")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(press_table.capture()))
	press_table.restore(saved)
	await physics_frames(3)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return press_table.step == 0, 4.0, "the pull")
	Input.action_release(&"fire")
	await settle()
	check(Hands.has(press_table, "bindery_card"), "no card in the hand")
	check(library().has_stamp("printed"), "no stamp")
	var line := await enter("BinderyLine") as LibBinderyLine
	(line.get_node(^"Peg0") as Interactable).use(game.player)
	equal(line.cards().size(), 1, "cards on the line")
	for i: int in 9:
		Hands.of(game.player).take(LibBinderyCard.new({"plate": false, "face": 0, "ornament": i, "line_1": str(i), "line_2": ""}))
		(line.get_node(^"Peg0") as Interactable).use(game.player)
	equal(line.cards().size(), 8, "cards on a full line")
	equal(line.cards()[7].line_1, "8", "the newest card")
	await round_trip()
	equal(line.cards().size(), 8, "cards after a save")


func test_lib_bindery_marbling() -> void:
	var tray := await enter("BinderyMarbling") as LibBinderyMarbling
	await stand(tray, Vector3(0, 0, 0.85))
	await use(tray._station, "the tray")
	tray.drop(Vector2(0.66, 0.5), 1, 0.2)
	equal(tray.color_at(Vector2(0.66, 0.5)), 1, "the middle of a drop")
	tray.drop(Vector2(0.66, 0.5), 2, 0.1)
	equal(tray.color_at(Vector2(0.66, 0.5)), 2, "a drop in a drop")
	equal(tray.color_at(Vector2(0.66, 0.5 - 0.21)), 1, "the first drop, pushed outward")
	equal(tray.color_at(Vector2(0.05, 0.05)), 6, "clear size")
	tray.point(Vector2(0.66, 0.5))
	for i: int in LibBinderyMarbling.TOOLS.size() - 1:
		tray.tool = i
		await press(&"fire")
	var many := tray.ops.size()
	check(many > 8, "the combs did nothing")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(tray.capture()))
	tray.restore(saved)
	equal(tray.ops.size(), many, "drops and strokes after a save")
	tray.lay_sheet()
	await wait_until(func() -> bool: return not tray._busy, 8.0, "the sheet")
	var papers: Array = LibBinderyJob.shop(tray).papers
	equal(papers.size(), 1, "sheets")
	check(LibBinderyPaper.picture(papers[0]) != null, "the sheet is no picture")
	check(String(papers[0]).length() < 60000, "a sheet of %d letters" % String(papers[0]).length())
	await press(&"leave")


func test_lib_bindery_the_mistake_in_the_proof() -> void:
	var proof := await enter("BinderyProof") as LibBinderyProof
	await stand(proof, Vector3(0, -1.65, 0.95))
	await use(proof._station, "the proof")
	await physics_frames(4)
	await press(&"fire")
	check(not proof.found(), "any word will do")
	for i: int in proof._answer():
		await press(&"right")
	await press(&"fire")
	check(proof.found(), "the mistake was not found")
	await press(&"leave")
	var mugs := await enter("BinderyMugs")
	prompted(mugs, "A white mug").use(game.player)
	mugs.set(&"tea", 1)
	prompted(mugs, "A white mug").use(game.player)
	check(Hands.has(mugs, "bindery_dollar"), "no dollar in the paste")


func test_lib_bindery_drawers_stove_and_apron() -> void:
	var drawers := await enter("BinderyDrawers")
	await stand(drawers, Vector3(0, 0, 1.1))
	var first := prompted(drawers, "Open the drawer")
	first.use(game.player)
	equal(first.prompt, "Close the drawer", "a drawer")
	drawers.call(&"restore", JSON.parse_string(JSON.stringify(drawers.call(&"capture"))))
	equal(first.prompt, "Close the drawer", "a drawer after a save")
	var stove := await enter("BinderyStove") as LibBinderyStove
	await stand(stove, Vector3(0, 0, 1.0))
	await use(stove._tap, "the stove")
	check(not stove.lit, "the stove will not go out")
	stove.restore(JSON.parse_string(JSON.stringify(stove.capture())))
	check(not stove.lit, "the stove forgot")
	var apron := await enter("BinderyApron")
	prompted(apron, "Tie on").use(game.player)
	prompted(apron, "Hang up").use(game.player)
	prompted(await enter("BinderyGuillotine"), "Try the wheel").use(game.player)
	prompted(await enter("BinderyCushion"), "Feel").use(game.player)


## Everything is within reach of somebody standing in front of it.
func test_lib_bindery_benches_can_be_reached() -> void:
	var stages := LibBinderyJob.STAGES
	for id: String in BENCHES:
		var bench := await enter(id) as LibBinderyBench
		LibBinderyJob.go(bench, stages[stages.find(bench.stage)])
		await settle()
		var at := bench._station.position
		await stand(bench, Vector3(at.x, 0, {"BinderyPress": 0.95, "BinderyFolding": 0.75, "BinderyBench": 0.75, "BinderyIsland": 0.95, "BinderyFinish": 0.95}.get(id, 0.8)))
		await use(bench._station, id)
		await press(&"leave")
		await settle()
