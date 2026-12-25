extends CathedralSuite
## The cloister, the chapter house and the sacristy, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _aim(thing: Interactable, what: String) -> void:
	await look_at_point((thing.get_node(^"Shape") as Node3D).global_position)
	check(game.player.target == thing, "%s is not in reach, but %s" % [what, game.player.target])
	thing.use(game.player)
	await physics_frames(2)


func test_cathedral_cloister_garden_is_watered() -> void:
	var can_place := await enter("CloisterCan") as CathedralCloisterCan
	var well := await enter("CloisterWell")
	await stand(can_place, Vector3(0, 0.0 - 0.86, 0.85))
	await _aim(_find(can_place, "Take the watering can"), "the can")
	check(Hands.has(game.player, CathedralCloisterCan.ID), "the can was not taken")
	var beds := get_tree().get_nodes_in_group(&"cathedral_beds")
	equal(beds.size(), CathedralCloisterBed.ALL, "beds")
	for trip: int in 2:
		await stand(well, Vector3(1.0, 0, 1.0))
		await _aim(_find(well, "Let the bucket down"), "the crank")
		await wait_until(func() -> bool: return not well.get(&"_busy"), 8.0, "the bucket to go down")
		await _aim(_find(well, "Wind the bucket up"), "the crank")
		await wait_until(func() -> bool: return not well.get(&"_busy"), 8.0, "the bucket to come up")
		await physics_frames(3)
		await _aim(_find(well, "Fill the watering can"), "the bucket")
		equal(float(Hands.carried(game.player).data.water), 1.0, "water in the can")
		for i: int in 3:
			var bed := beds[trip * 3 + i] as CathedralCloisterBed
			await stand(bed, Vector3(bed.side * 1.13, 0, 0))
			await physics_frames(3)
			await _aim(_find(bed, "Water the"), "a bed")
			check(bed.watered, "%s stayed dry" % bed.herb)
	check(cathedral().has_kept("garden"), "the garden was not ticked")
	var again := (beds[0] as CathedralCloisterBed).capture()
	check(bool(again.watered), "the bed forgets")


func test_cathedral_cloister_bees_hear_the_news() -> void:
	var hives := await enter("CloisterSkeps")
	await stand(hives, Vector3(0, 0, 1.2))
	await _aim(_find(hives, "Tell the bees"), "the hives")
	equal((hives.get(&"told") as Array).size(), 1, "things told")
	check(Captions.showing(game.player).contains("visit"), "they were told: " + Captions.showing(game.player))
	Cathedral.keep(hives, "candle")
	equal(hives.call(&"_next"), "A candle has been lit.", "the next news")
	equal(hives.call(&"_next"), "", "news when there is none")


func test_cathedral_cloister_birds_come_for_bread() -> void:
	var birds := await enter("CloisterBirds") as CathedralCloisterBirds
	var shelf := await enter("CloisterBread")
	await stand(shelf, Vector3(0, 0, 1.2))
	await _aim(_find(shelf, "Take a loaf"), "the bread")
	var loaf := Hands.carried(game.player)
	check(loaf != null and loaf.id == &"cathedral_loaf", "no loaf was taken")
	await stand(birds, Vector3(1.2, 0, -2.4))
	loaf.on_use.call(game.player)
	equal(int(loaf.data.left), 4, "bread left")
	await wait_until(func() -> bool:
		return birds.get_children().filter(func(child: Node) -> bool: return child is CathedralCloisterBirds.Bird and (child as Node3D).position.y < 0.3).size() == 3, 6.0, "the birds to come down")


func test_cathedral_cloister_herbal_and_sundial() -> void:
	var book := await enter("CloisterHerbal")
	await stand(book, Vector3(0, -0.737, 1.0))
	var station := book.get_node(^"Station") as PropStation
	await _aim(station, "the herbal")
	await press(&"right")
	await wait_until(func() -> bool: return int(book.get(&"page")) == 1, 3.0, "the page to turn")
	await press(&"leave")
	await physics_frames(5)
	var dial := await enter("CloisterSundial")
	await stand(dial, Vector3(0, 0, 1.0))
	await get_tree().create_timer(0.8).timeout
	await _aim(_find(dial, "Move the lantern"), "the lantern")
	equal(int(dial.get(&"hour")), 10, "the hour")


func test_cathedral_cloister_chapter_votes() -> void:
	var table := await enter("CloisterBallot")
	await stand(table, Vector3(0, 0, 0.9))
	await _aim(_find(table, "Take a black pebble"), "the black pebbles")
	await physics_frames(2)
	await _aim(_find(table, "Drop the black pebble"), "the box")
	equal(table.get(&"cast"), "black", "the pebble in the box")
	check(Hands.carried(game.player) == null, "the pebble is still in the hand")
	await _aim(_find(table, "Count the pebbles"), "the drawer")
	check(Captions.showing(game.player).begins_with("38 white, 2 black"), "counted: " + Captions.showing(game.player))
	var state := table.call(&"capture") as Dictionary
	equal(int(state.motion), 1, "the motion after a count, as saved")
	await wait_until(func() -> bool: return int(table.get(&"motion")) == 1, 12.0, "the next motion")


func test_cathedral_cloister_thurible_is_swung() -> void:
	var censer := await enter("CloisterCenser") as CathedralCloisterThurible
	await stand(censer, Vector3(0, 0, 0.9))
	for words: String in ["Put charcoal", "Light the charcoal", "Spoon in Rose"]:
		await _aim(_find(censer, words), words)
	equal(censer.stage, CathedralCloisterThurible.FILLED, "the thurible")
	var station := censer.get_node(^"Station") as PropStation
	await _aim(station, "the hanging thurible")
	var tilt := func() -> float: return (censer.get(&"_speed") as Vector2).x
	# A hand that moves against the swing, as a real one does, drives it.
	for i: int in 1500:
		if censer.swings >= CathedralCloisterThurible.NEEDED:
			break
		var moved := InputEventMouseMotion.new()
		moved.screen_relative = Vector2(-30.0 * signf(tilt.call()), 0)
		station.pressed.emit(moved)
		await get_tree().physics_frame
	check(cathedral().has_kept("incense"), "after %d swings it was not ticked" % censer.swings)
	station.leave()
	censer.restore(censer.capture())
	equal(censer.scent, "rose", "the scent it remembers")
	_find(censer, "Carry the thurible").use(game.player)
	check(Hands.has(censer, "cathedral_thurible"), "it cannot be carried")
	await physics_frames(5)
	_find(censer, "Hang up the thurible").use(game.player)
	check(Hands.carried(censer) == null, "it cannot be hung up")


func test_cathedral_cloister_safe_opens_with_the_dovecote_key() -> void:
	var safe := await enter("CloisterSafe")
	var board := await enter("CloisterKeys")
	await stand(safe, Vector3(0, 0, 1.1))
	await _aim(_find(safe, "Try the safe"), "the safe")
	check(not bool(safe.get(&"unlocked")), "it opened without a key")
	await stand(board, Vector3(0, -1.3, 0.9))
	var spot: Vector3 = board.call(&"_spot", 5)
	for each: Node in board.find_children("*", "Interactable", true, false):
		if (each as Node3D).position.distance_to(spot) < 0.06:
			await _aim(each as Interactable, "the dovecote's key")
	check(Hands.has(board, "cathedral_key:dovecote"), "no key in hand")
	await stand(safe, Vector3(0, 0, 1.1))
	await _aim(_find(safe, "Try the safe"), "the safe")
	await _aim(_find(safe, "Open the safe"), "the safe")
	await get_tree().create_timer(1.8).timeout
	await _aim(_find(safe, "Polish"), "the silver")
	equal(int(safe.get(&"polished")), 1, "polished")


func test_cathedral_cloister_wafers_vestments_and_flowers() -> void:
	var hearth := await enter("CloisterHearth")
	await stand(hearth, Vector3(0.36, 0, 1.75))
	await _aim(_find(hearth, "Pour batter"), "the irons")
	await _aim(_find(hearth, "Close the irons"), "the irons")
	await get_tree().create_timer(5.0).timeout
	await _aim(_find(hearth, "Open the irons"), "the irons")
	equal(int(hearth.get(&"done")), 2, "wafers")
	var press_ := await enter("CloisterPress") as CathedralCloisterPress
	var robe := await enter("CloisterRobeStand") as CathedralCloisterRobe
	await stand(press_, Vector3(0, 0, 1.75))
	await _aim(_find(press_, "Open the violet"), "a drawer")
	await get_tree().create_timer(0.8).timeout
	await _aim(_find(press_, "Hang the violet"), "the cope")
	equal(robe.color, "violet", "the cope on the stand")
	var bench := await enter("CloisterFlowers")
	var pillar := await enter("CloisterFlowerStand")
	await stand(bench, Vector3(0, 0, 0.8))
	await _aim(_find(bench, "Add a rose"), "the roses")
	await _aim(_find(bench, "Add a fern"), "the ferns")
	await _aim(_find(bench, "Carry the flowers"), "the vase")
	await stand(pillar, Vector3(0.9, 0, 0))
	await physics_frames(3)
	await _aim(_find(pillar, "Stand the flowers"), "the stone stand")
	equal((pillar.get(&"stems") as Array).size(), 2, "stems on the stand")
