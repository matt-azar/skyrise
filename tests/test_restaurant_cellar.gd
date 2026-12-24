extends RestaurantSuite
## Lucien's cellar and the office above the menu press.


func test_restaurant_cellar_saber() -> void:
	var table := await enter("CellarSabrage") as RestCellarSabrage
	var heard: Array[Dictionary] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void: heard.append({what: about}))
	await reach(table, Vector3(0, 0, 0.95), table.get_node(^"Station") as Interactable, "the saber")
	check(game.player.station != null, "the table took nobody")
	await key(KEY_D)
	equal(table.chosen, 1, "bottle looked at")
	await key(KEY_SPACE)
	equal(table.stage, RestCellarSabrage.Stage.TURN, "stage with a bottle in hand")
	table.turn = 0.9 # Badly set, so it only rings.
	await key(KEY_SPACE)
	table.angle = deg_to_rad(20.0)
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	await wait_until(func() -> bool: return table.stage == RestCellarSabrage.Stage.TURN, 2.0, "the blade to ring")
	equal(table.collars.size(), 0, "collars after a bad stroke")
	table.turn = PI + 0.05 # The other seam does as well.
	await key(KEY_SPACE)
	table.angle = deg_to_rad(20.0)
	await key(KEY_SPACE)
	for i: int in 12:
		var sweep := InputEventMouseMotion.new()
		sweep.relative = Vector2(60, 0)
		Input.parse_input_event(sweep)
		Input.flush_buffered_events()
	await wait_until(func() -> bool: return table.stage == RestCellarSabrage.Stage.POUR, 8.0, "the glass to be poured")
	equal(table.collars.size(), 1, "collars after a good stroke")
	await key(KEY_SPACE)
	equal(game.player.station, null, "station after taking the glass")
	check(Hands.has(table, "glass"), "no champagne in hand")
	var state := saved(table)
	table.collars.clear()
	table.restore(state)
	equal(table.collars.size(), 1, "collars after loading")


func test_restaurant_cellar_slow_stroke_only_rings() -> void:
	var table := await enter("CellarSabrage") as RestCellarSabrage
	(table.get_node(^"Station") as PropStation).use(game.player)
	table._next()
	table.turn = 0.0
	table._next()
	table.angle = deg_to_rad(20.0)
	table._next()
	table._slide = 0.5
	await get_tree().create_timer(1.0, false).timeout
	table._slide = 1.0
	await physics_frames(3)
	equal(table.collars.size(), 0, "collars after a slow stroke")
	equal(table.stage, RestCellarSabrage.Stage.STROKE, "stage to try again")
	game.player.station.leave()


func test_restaurant_cellar_tasting() -> void:
	var table := await enter("CellarTasting") as RestCellarTasting
	await reach(table, Vector3(0, 0, 0.95), table.get_node(^"Station") as Interactable, "the tasting")
	check(game.player.station != null, "the table took nobody")
	for step: Key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		await key(step)
		await wait_until(func() -> bool: return not table._busy, 6.0, "the glass to come down")
	equal(table.known[0], 15, "what is known of the first glass")
	for i: int in RestCellarTasting.COUNT: # Pin every one where it was born.
		var wine := table.wine(table.selected)
		for place: int in table._regions().size():
			if table._regions()[place].id == wine.region:
				table.region = place
		await key(KEY_SPACE)
	check(table.revealed, "nothing was revealed")
	equal(table.right(), 5, "right answers")
	check(Hands.has(table, "tasting_certificate"), "no certificate")
	var state := saved(table)
	var before := table.mix.duplicate()
	await key(KEY_SPACE)
	check(not table.revealed and table.mix != before, "the same five again")
	table.restore(state)
	check(table.revealed and table.best == 5 and table.mix == before, "the tasting was forgotten")
	game.player.station.leave()


func test_restaurant_cellar_decanting() -> void:
	var table := await enter("CellarDecanting") as RestCellarDecanting
	await reach(table, Vector3(0, 0, 0.95), table.get_node(^"Station") as Interactable, "the old bottle")
	check(game.player.station != null, "the table took nobody")
	await key(KEY_D)
	Input.action_press(&"back") # Tilting gently, all the way to the sediment.
	await wait_until(func() -> bool: return table.cloud() > 0.2, 60.0, "the bottle to empty")
	Input.action_release(&"back")
	check(table.poured > 0.7, "only %.2f was poured" % table.poured)
	check(table.quality() > 0.6, "a gentle pour was cloudy: %.2f" % table.quality())
	await key(KEY_SPACE)
	await wait_until(func() -> bool: return Hands.has(table, "decanter"), 4.0, "the decanter")
	equal(restaurant().memory.wine.id, "vide", "the wine of the evening")
	var glass := await enter("CellarGlass2") as RestCellarWineglass
	await get_tree().create_timer(1.0, false).timeout # The eyes go back.
	await reach(table, Vector3(0.2, 0, 0.95), find(glass, "A clean glass"), "the glass")
	equal(glass.wine, "Domaine du Vide, 1904", "wine in the glass")
	var state := saved(glass)
	glass._use(game.player)
	equal(glass.wine, "", "wine after a drink")
	glass.restore(state)
	check(not glass.wine.is_empty(), "the wine was forgotten")


func test_restaurant_cellar_key_opens_the_grille() -> void:
	var clock := await enter("CellarOfficeClock") as RestCellarClock
	var grille := await enter("CellarGrille") as RestCellarGrille
	await reach(grille, Vector3(0, 0, 1.0), find(grille, "Open the grille"), "the grille")
	check(not grille.open, "the grille was not locked")
	await reach(clock, Vector3(0, -1.75, 0.9), find(clock, "Open the clock"), "the clock")
	await get_tree().create_timer(0.6, false).timeout
	await use(find(clock, "Take the key"), "the key")
	check(Hands.has(clock, RestCellarGrille.KEY), "no key in hand")
	await reach(grille, Vector3(0, 0, 1.0), find(grille, "Open the grille"), "the grille")
	check(grille.open, "the key did not open the grille")
	await get_tree().create_timer(1.1, false).timeout
	await reach(grille, Vector3(0, 0, 0.8), find(grille, "Lift the old bottle"), "the old bottle")
	var state := saved(grille)
	grille.restore({})
	check(not grille.open, "an empty save left it open")
	grille.restore(state)
	check(grille.open, "the grille was forgotten")
	check(clock.gone > 1.0, "the clock did not start")


func test_restaurant_cellar_small_things() -> void:
	var rack := await enter("CellarRack1") as RestCellarRack
	await reach(rack, Vector3(0, 0, 1.2), find(rack, "Give them"), "the rack")
	equal(rack.turns, 1, "eighths")
	rack.riddle()
	equal(rack.turns, 1, "eighths, asked twice in a visit")
	var bin := await enter("CellarCountBin") as RestCellarBin
	await reach(bin, Vector3(0, 0, 1.0), find(bin, "Count"), "the counting bin")
	bin.add_up()
	equal(bin.count, RestCellarBin.FIRST + 2, "bottles counted")
	bin.restore(JSON.parse_string(JSON.stringify(bin.capture())))
	equal(bin.count, RestCellarBin.FIRST + 2, "bottles after loading")
	var other := await enter("CellarBin2") as RestCellarBin
	await reach(other, Vector3(0, 0, 1.0), find(other, "Take a bottle"), "a bin")
	check(Hands.has(other, "wine_bottle"), "no bottle in hand")
	var casks := await enter("CellarCasks") as RestCellarCasks
	await reach(casks, Vector3(0, 0, 1.2), find(casks, "Fill a glass"), "the tap")
	await wait_until(func() -> bool: return Hands.has(casks, "glass"), 4.0, "a glass from the barrel")
	await reach(casks, Vector3(-0.4, 0, 1.0), find(casks, "Use the wine thief"), "the thief")
	await reach(casks, Vector3(0.4, 0, 1.0), find(casks, "Knock"), "a barrel")


func test_restaurant_cellar_office_prints_menus() -> void:
	var press_ := await enter("CellarOfficePress") as RestCellarPress
	var heard: Array[String] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"menu":
			heard.append(about.title))
	await reach(press_, Vector3(0, 0, 0.95), press_.get_node(^"Station") as Interactable, "the press")
	check(game.player.station != null, "the press took nobody")
	await key(KEY_A) # Back past the first title is one set by hand.
	check(press_.is_by_hand(), "the title is not set by hand")
	for letter: Key in [KEY_W, KEY_A, KEY_S, KEY_X, KEY_BACKSPACE, KEY_SPACE, KEY_Q, KEY_E]:
		await key(letter)
	equal(press_.card().title, "Was qe", "title set by hand")
	await key(KEY_ENTER)
	equal(press_.line, 1, "line after the title")
	await key(KEY_D)
	await key(KEY_SPACE)
	await wait_until(func() -> bool: return press_.inked and not press_._busy, 4.0, "the ink")
	await key(KEY_SPACE)
	await wait_until(func() -> bool: return press_.printed.size() == 1 and not press_._busy, 8.0, "the card")
	equal(heard, ["Was qe"] as Array[String], "news of a menu")
	equal(restaurant().memory.menu.motto, "Nobody goes hungry.", "motto in every menu")
	game.player.station.leave()
	var state := saved(press_)
	press_.restore(state)
	equal(press_.printed.size(), 1, "cards on the string after loading")
	await get_tree().create_timer(1.0, false).timeout # The eyes go back.
	await reach(press_, Vector3(0, 0, 0.9), find(press_, "Take the menu card"), "the card")
	check(Hands.has(press_, "menu_card"), "no card in hand")


func test_restaurant_cellar_office_things_work() -> void:
	var desk := await enter("CellarOfficeDesk") as RestCellarDesk
	var chair := await enter("CellarOfficeChair")
	chair.get_parent().remove_child(chair) # The desk is used from the chair, or beside it.
	chair.queue_free()
	await reach(desk, Vector3(0, 0, 1.0), find(desk, "Roll up"), "the top")
	check(desk.open, "the desk stayed shut")
	await reach(desk, Vector3(0, 0, 1.0), desk.get_node(^"DeskMemo") as Interactable, "the note")
	await press(&"leave")
	await reach(desk, Vector3(-0.4, 0, 1.1), find(desk, "Open the drawer"), "a drawer")
	desk.restore(saved(desk))
	check(desk.open and desk.pulled.has(true), "the desk was forgotten")
	await reach(desk, Vector3(-0.4, 0, 0.9), find(desk, "Call"), "the telephone")
	var lockers := await enter("CellarOfficeLockers") as RestCellarLockers
	await reach(lockers, Vector3(0, 0, 1.1), find(lockers, "Open Bettine"), "a locker")
	check(lockers.open[3], "the locker stayed shut")
	lockers.restore(JSON.parse_string(JSON.stringify(lockers.capture())))
	var stove := await enter("CellarOfficeStove") as RestCellarStove
	await reach(stove, Vector3(0, 0, 1.0), find(stove, "Pour a coffee"), "the coffee")
	await wait_until(func() -> bool: return Hands.has(stove, "coffee"), 3.0, "the cup")
	await use(find(stove, "Open the stove"), "the stove")
	var guide := await enter("CellarOfficeBookcase") as RestCellarGuide
	await reach(guide, Vector3(0, 0, 1.0), find(guide, "Take down the Guide of 1914"), "the Guide")
	equal(guide.book.page, 4, "page of the Guide")
	equal(game.player.station, guide.book, "station with the Guide")
	guide.book.leave()
	var lamp := await enter("CellarOfficeLamp") as RestCellarLamp
	await reach(lamp, Vector3(0.1, -3.29, 1.2), find(lamp, "Turn off"), "the lamp")
	check(not lamp.on, "the lamp stayed on")


func test_restaurant_cellar_office_has_company() -> void:
	var said: Array[String] = []
	for about: Array in [["CellarOfficeCookShelf", "Look through", 1.0], ["CellarOfficeCopper", "Tap", 1.0], ["CellarOfficeDominoes", "Look at the dom", 0.9], ["CellarOfficePegs", "Look at the coat", 1.1], ["CellarOfficePegs", "Look at the empty", 1.0]]:
		var prop := await enter(about[0])
		await stand(prop, Vector3(0, -prop.position.y, about[2]))
		await use(find(prop, about[1]), about[0])
		said.append(about[0])
	equal(said.size(), 5, "things to look at")
	for name: String in ["CellarOfficeButter", "CellarOfficeClean", "CellarOfficeBrigade"]:
		var framed := await enter(name)
		await reach(framed, Vector3(0, -framed.position.y, 0.9), framed as Interactable if framed is Interactable else framed.find_children("*", "Interactable", true, false)[0] as Interactable, name)
		await press(&"leave")
	var lamp := await enter("CellarOfficeFloorLamp") as RestCellarLamp
	await reach(lamp, Vector3(0.1, 0, 0.9), find(lamp, "Turn off"), "the floor lamp")
	check(not lamp.on, "the floor lamp stayed on")


func test_restaurant_cellar_office_after_the_star() -> void:
	var star := await enter("CellarOfficeStar") as RestCellarStar
	var guide := await enter("CellarOfficeBookcase") as RestCellarGuide
	var grille := await enter("CellarGrille") as RestCellarGrille
	var desk := await enter("CellarOfficeDesk") as RestCellarDesk
	desk._roll(true, true)
	check(not star.has_third(), "the third star came early")
	game.player.place(Vector3(-10, game.player.global_position.y, 3.0), PI, 0.0)
	await physics_frames(3)
	for course: String in Personne.COURSES:
		restaurant().serve(course, 1.0)
	await wait_until(star.has_third, 4.0, "the third star")
	await wait_until(func() -> bool: return grille.had, 4.0, "somebody at the old bottle")
	equal((guide.book.data.pages as Array).size(), RestCellarGuide.YEARS.size() + 1, "pages of the Guide")
	check((desk.get_node(^"StarLetter") as Document).visible, "no letter on the desk")


func test_restaurant_cellar_zz_count() -> void:
	var table := await enter("CellarSabrage")
	var rows: Array[Array] = []
	for prop: Node in table.get_parent().get_children():
		if not String(prop.name).begins_with("Cellar"):
			continue
		var sum := 0
		for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = null
			var times := 1
			if node is MeshInstance3D:
				mesh = (node as MeshInstance3D).mesh
			elif node is MultiMeshInstance3D:
				mesh = (node as MultiMeshInstance3D).multimesh.mesh
				times = (node as MultiMeshInstance3D).multimesh.instance_count
			if mesh != null:
				sum += mesh.get_faces().size() / 3 * times
		rows.append([sum, prop.name])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("COUNT ", rows)
