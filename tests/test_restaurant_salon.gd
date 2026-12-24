extends RestaurantSuite
## The private salon and the winter garden.


## Stands somewhere on the floor, from its middle.
func go(x: float, z: float) -> void:
	game.player.place((game.floors.floor_root as Node3D).to_global(Vector3(x, 0.02, z)))
	await physics_frames(3)


func click(thing: Node3D, station: PropStation, at: Vector3, pressed: bool, which := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = pressed
	event.position = get_viewport().get_camera_3d().unproject_position(thing.to_global(at))
	station.pressed.emit(event)


func drag(thing: Node3D, station: PropStation, at: Vector3, relative := Vector2(12, 0)) -> void:
	var event := InputEventMouseMotion.new()
	event.position = get_viewport().get_camera_3d().unproject_position(thing.to_global(at))
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	station.pressed.emit(event)


func test_restaurant_salon_mirror_keeps_what_is_cut() -> void:
	var mirror := await enter("SalonMirror") as RestSalonMirror
	var station := mirror.get_node(^"Station") as PropStation
	await reach(mirror, Vector3(0, 0, 1.3), station, "the mirror")
	await wait_until(func() -> bool: return station.in_use(), 2.0, "the ring in hand")
	await get_tree().create_timer(0.8).timeout
	var face := Vector3(0, RestSalonMirror.FOOT + 0.7, RestSalonMirror.FACE)
	click(mirror, station, face, true)
	for i: int in 12:
		drag(mirror, station, face + Vector3(i * 0.02, i * 0.01, 0))
	click(mirror, station, face + Vector3(0.24, 0.12, 0), false)
	equal(mirror.lines.size(), 1, "lines on the glass")
	check(mirror.lines[0].size() > 8, "the line is short")
	check(absf(mirror.lines[0][-1].x - 0.24) < 0.03, "the line ends elsewhere")
	station.leave()
	await go(18.0, 11.0)
	await wait_until(func() -> bool: return mirror.answered == 1, 30.0, "an answer")
	var kept := saved(mirror)
	mirror.restore({})
	equal(mirror.lines.size(), 0, "lines after forgetting")
	mirror.restore(kept)
	equal(mirror.lines.size(), 1, "lines after restoring")
	check(absf(mirror.lines[0][-1].x - 0.24) < 0.03, "the line moved")
	equal(mirror.answered, 1, "answers after restoring")


func test_restaurant_salon_glasses_are_tuned_and_play() -> void:
	var harp := await enter("SalonHarp") as RestSalonHarp
	var station := harp.get_node(^"Station") as PropStation
	await reach(harp, Vector3(0, 0, 1.0), station, "the glasses")
	await wait_until(func() -> bool: return station.in_use(), 2.0, "sitting at the glasses")
	check(not harp.is_true(2) and not harp.is_true(5), "nobody drank from the glasses")
	for i: int in [2, 5]:
		var key_down := InputEventKey.new()
		key_down.physical_keycode = (KEY_1 + i) as Key
		key_down.pressed = true
		station.pressed.emit(key_down)
		var up := key_down.duplicate() as InputEventKey
		up.pressed = false
		station.pressed.emit(up)
		click(harp, station, RestSalonHarp.place(i), true, MOUSE_BUTTON_RIGHT)
		await wait_until(func() -> bool: return harp.is_true(i), 8.0, "glass %d in tune" % (i + 1))
		click(harp, station, RestSalonHarp.place(i), false, MOUSE_BUTTON_RIGHT)
	var heard: Array[String] = []
	harp.played.connect(func(tune: String) -> void: heard.append(tune))
	for note: int in RestSalonHarp.TUNES["Au clair de la lune"]:
		for i: int in 30:
			harp.rub(note - 1, 0.05)
			if harp.singing[note - 1] > 0.6:
				break
		await get_tree().create_timer(0.7).timeout
	equal(heard, ["Au clair de la lune"] as Array[String], "tunes heard")
	var kept := saved(harp)
	harp.restore({"water": [0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]})
	check(not harp.is_true(0), "restoring did nothing")
	harp.restore(kept)
	check(harp.is_true(2) and harp.is_true(5), "the glasses forgot their water")


func test_restaurant_salon_cat_is_the_fourteenth_guest() -> void:
	var cat := await enter("SalonCat") as RestSalonCat
	var chair := await enter("SalonFourteenth") as RestSalonFourteenth
	await wait_until(func() -> bool: return chair.cat != null, 5.0, "the chair to know its guest")
	cat.restore({"place": "spot", "spot": 0})
	await go(18.2, 1.95)
	await use(find(cat, "Carry"), "the cat")
	check(Hands.has(cat, "salon_cat"), "the cat is not in the player's arms")
	await go(19.45, 3.35)
	await use(find(chair, "The fourteenth chair"), "the chair")
	check(cat.is_at_table(), "the cat was not seated")
	equal(Hands.of(game.player).item, null, "in hand after seating the cat")
	equal(chair.eaten, 0, "the sardine before anybody looks away")
	await go(16.0, 9.0) # Another room. Nobody is looking.
	await look_at_point(game.player.global_position + Vector3(0, 1.6, 5))
	await wait_until(func() -> bool: return chair.eaten == 2, 40.0, "the cat to eat")
	check(saved(cat).place == "table", "the cat's place is not saved")
	cat.restore({"place": "held"})
	equal(cat.place, "spot", "a carried cat after a reload")


func test_restaurant_salon_table_has_thirteen_reasons() -> void:
	var table := await enter("SalonTable") as RestSalonTable
	await go(15.0, 5.0)
	var card := find(table, "Read the card: M. Personne")
	card.use(game.player)
	check(Captions.showing(table).begins_with("No regrets"), "M. Personne sent an excuse")
	equal(table.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt.begins_with("Read the card")).size(), 13, "cards")
	equal((saved(table).read as Array).size(), 1, "cards read")
	var place := table.get_node(^"Place") as RestPlace
	Hands.of(game.player).take(RestDish.held("sole", 0.9))
	await go(13.2, 4.6)
	place.use(game.player)
	check(place.is_full(), "the course was not served")


func test_restaurant_salon_coffee_climbs_and_falls() -> void:
	var brewer := await enter("SalonSiphon") as RestSalonSiphon
	var station := brewer.get_node(^"Station") as PropStation
	await reach(brewer, Vector3(0, 0, 1.0), station, "the coffee table")
	await wait_until(func() -> bool: return station.in_use(), 2.0, "standing at the brewer")
	brewer.press("lamp")
	check(not brewer.lit, "an empty globe was put on the fire")
	await get_tree().create_timer(0.8).timeout
	click(brewer, station, Vector3(-0.3, RestSalonSiphon.TOP + 0.085, 0.06), true)
	await wait_until(func() -> bool: return brewer.low >= 1.0, 8.0, "water in the globe")
	click(brewer, station, Vector3(-0.3, RestSalonSiphon.TOP + 0.085, 0.06), false)
	brewer.press("tin")
	brewer.press("tin")
	equal(brewer.spoons, 2, "spoons of coffee")
	brewer.press("lamp")
	await wait_until(func() -> bool: return brewer.high > 0.9, 30.0, "the water to climb")
	click(brewer, station, RestSalonSiphon.HIGH, false)
	brewer.press("spoon")
	brewer.set("_mouse_down", true)
	await wait_until(func() -> bool: return brewer.stirred >= 1.0, 5.0, "stirring")
	brewer.set("_mouse_down", false)
	await wait_until(func() -> bool: return brewer.brewed >= 1.0, 20.0, "the coffee to brew")
	brewer.press("lamp")
	await wait_until(func() -> bool: return brewer.high <= 0.0, 20.0, "the coffee to come down")
	check(brewer.quality() > 0.85, "good coffee was judged poorly: %.2f" % brewer.quality())
	var kept := saved(brewer)
	brewer.press("cup")
	check(Hands.has(brewer, "coffee_cup"), "no cup in hand")
	equal(station.in_use(), false, "still at the brewer with a full cup")
	var cup := Hands.of(game.player).item
	for i: int in 4:
		cup.on_use.call(game.player)
	equal(cup.title, "Empty cup", "the cup after four sips")
	brewer.restore(kept)
	check(brewer.spoons == 2 and brewer.low > 0.9, "the brewer forgot its coffee")


func test_restaurant_salon_nightingale_and_garden() -> void:
	var bird := await enter("SalonCage") as RestSalonNightingale
	await reach(bird, Vector3(0, 0, 1.3), find(bird, "Wind"), "the key")
	for i: int in 2:
		find(bird, "Wind").use(game.player)
	await wait_until(func() -> bool: return bird.singing, 3.0, "the song")
	await wait_until(func() -> bool: return not bird.singing, 25.0, "the end of the song")
	bird.open_door(true)
	await go(14.0, 4.9)
	await wait_until(func() -> bool: return bird.outside, 20.0, "the bird to get out")
	check(bool(saved(bird).outside), "the open cage is not saved")
	var fountain := await enter("SalonFountain") as RestSalonFountain
	await stand(fountain, Vector3(0, 0, 1.6))
	var fish := fountain.get("_fish") as Node3D
	await wait_until(func() -> bool: return fountain.is_processing(), 3.0, "the fish to wake")
	for i: int in 40:
		await look_at_point(fish.global_position)
	check(not fountain.fish_is_there(), "the goldfish let itself be looked at")
	await look_at_point(fountain.to_global(Vector3(0, 1.6, 6)))
	await wait_until(func() -> bool: return fountain.fish_is_there(), 5.0, "the goldfish")
	find(fountain, "Stop the fountain").use(game.player)
	check(not fountain.running and not bool(saved(fountain).running), "the fountain still runs")


func test_restaurant_salon_small_things() -> void:
	var bell := await enter("SalonBell") as Prop
	var rung: Array[String] = []
	restaurant().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"bell":
			rung.append(String(about.at)))
	await reach(bell, Vector3(0, 0, 0.8), find(bell, "Ring"), "the bell pull")
	equal(rung, ["salon"] as Array[String], "bells heard")
	var candles := await enter("SalonCandlesWest") as RestSalonCandelabrum
	var fan := await enter("SalonFan") as Prop
	find(fan, "Take the ivory fan").use(game.player)
	await go(14.68, 4.75)
	await look_at_point(candles.global_position + Vector3.UP * 0.5)
	Hands.of(game.player).item.on_use.call(game.player)
	await wait_until(func() -> bool: return not candles.lit, 4.0, "the fan to put the candles out")
	candles.burn(true)
	check(bool(saved(candles).lit), "the candles did not light")
	find(fan, "Put the fan back").use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after the fan")
	var sideboard := await enter("SalonSideboard") as RestSalonSideboard
	await reach(sideboard, Vector3(-0.42, 0, 1.0), find(sideboard, "Open the left"), "the left drawer")
	check(sideboard.open[0], "the drawer stayed shut")
	await get_tree().create_timer(0.6).timeout
	await use(find(sideboard, "Read a letter"), "the letter")
	check(game.player.station is Document, "the letter can't be read")
	await press(&"leave")
	sideboard.slide(2, true)
	find(sideboard, "Take a sardine").use(game.player)
	check(Hands.has(sideboard, "sardine"), "no sardine")
	Hands.of(game.player).discard()
	sideboard.restore(saved(sideboard))
	check(sideboard.open[2] and not sideboard.open[1], "the drawers forgot")
	var cakes := await enter("SalonSweets") as Prop
	find(cakes, "Take a petit four").use(game.player)
	Hands.of(game.player).item.on_use.call(game.player)
	equal(int(saved(cakes).left), 11, "petits fours left")
	var orchids := await enter("SalonOrchids") as Prop
	find(orchids, "Mist").use(game.player)
	equal(int(saved(orchids).misted), 1, "times the orchids were misted")
	var slot := await enter("SalonSlot") as Prop
	find(slot, "Open the little door").use(game.player)
	check(bool(slot.get("is_open")), "the little door stayed shut")
