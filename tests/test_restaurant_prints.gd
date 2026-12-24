extends RestaurantSuite
## The real posters on the restaurant's walls, and the folder with the rest of them.


func test_restaurant_prints_are_real_and_recorded() -> void:
	var table := FileAccess.get_file_as_string("res://docs/assets.csv")
	var all := RestPrintsKit.all()
	check(all.size() >= 40, "only %d prints" % all.size())
	for id: String in all:
		var known: Dictionary = all[id]
		check(table.contains("art/textures/rest_prints/%s.webp#%s," % [known.sheet, id]), id + " has no line in docs/assets.csv")
		for word: String in ["title", "artist", "year", "line"]:
			check(not String(known[word]).is_empty(), "%s has no %s" % [id, word])
		var place := RestPrintsKit.place_of(id)
		check(Rect2(0, 0, 1, 1).encloses(place), id + " is off its sheet")
		var size := RestPrintsKit.size_of(id)
		check(absf(size.aspect() - place.size.aspect()) < 0.02, id + " is stretched")


func test_restaurant_prints_every_one_is_somewhere() -> void:
	var folder := await enter("PrintsPortfolio") as RestPrintsPortfolio
	var seen: Array[String] = []
	seen.assign(folder.get("_prints"))
	for node: Node in folder.get_parent().get_children():
		if node is RestPrintsPoster:
			var id := (node as RestPrintsPoster).print
			check(id not in seen, id + " is there twice")
			seen.append(id)
	for id: String in RestPrintsKit.all():
		check(id in seen, id + " is nowhere")


func test_restaurant_prints_poster_has_a_closer_look() -> void:
	var poster := await enter("PrintsBarChat") as RestPrintsPoster
	var station := poster.get_node(^"Station") as PropStation
	await reach(poster, Vector3(0.3, -poster.position.y, 1.5), station, "the cat")
	equal(game.player.station, station, "station at the poster")
	check(station.hint.contains("Steinlen, 1896"), "the hint doesn't name it")
	var far := station.view.global_position
	await key(KEY_E)
	check(poster.is_close, "E did not come closer")
	await wait_until(func() -> bool: return poster.to_local(station.view.global_position).z < 0.5, 4.0, "the camera to come closer")
	var low := poster.to_local(station.view.global_position).y
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return poster.to_local(station.view.global_position).y > low + 0.3, 4.0, "the view to move up the picture")
	Input.action_release(&"forward")
	await key(KEY_E)
	await wait_until(func() -> bool: return station.view.global_position.distance_to(far) < 0.05, 4.0, "the camera to step back")
	station.leave()
	check(not poster.is_processing(), "it still works while nobody looks")


func test_restaurant_prints_pasted_can_be_read() -> void:
	var poster := await enter("PrintsKitchenConsomme") as RestPrintsPasted
	await reach(poster, Vector3(0, -poster.position.y, 1.3), poster.get_node(^"Station") as Interactable, "the pasted poster")
	check(game.player.station != null, "nobody was let in")
	check(Captions.showing(poster).contains("fresh"), "no word about it")
	game.player.station.leave()


func test_restaurant_prints_folder_turns_and_remembers() -> void:
	var folder := await enter("PrintsPortfolio") as RestPrintsPortfolio
	await reach(folder, Vector3(0, 0, 1.0), folder.get_node(^"Station") as Interactable, "the folder")
	check(game.player.station != null, "the folder took nobody")
	await key(KEY_A)
	equal(folder.page, 0, "sheet before the first")
	for i: int in 3:
		await key(KEY_D)
		await get_tree().create_timer(0.8, false).timeout
	equal(folder.page, 3, "sheet after three turns")
	await key(KEY_A)
	await get_tree().create_timer(0.8, false).timeout
	equal(folder.page, 2, "sheet after one turn back")
	var state := saved(folder)
	folder.restore({"page": 9999.0})
	equal(folder.page, folder.count() - 1, "a page that is not there")
	folder.restore(state)
	equal(folder.page, 2, "sheet after loading")
	game.player.station.leave()


func test_restaurant_prints_folder_opens_at_an_empty_menu() -> void:
	var folder := await enter("PrintsPortfolio") as RestPrintsPortfolio
	(folder.get_node(^"Station") as PropStation).use(game.player)
	game.player.station.leave()
	game.player.place(Vector3(0, game.player.global_position.y, 3.0), PI, 0.0) # In the foyer, looking away.
	await wait_until(func() -> bool: return folder.showing() == RestPrintsPortfolio.NOBODY, RestPrintsPortfolio.AWAY_SECONDS + 10.0, "the folder to turn by itself")
