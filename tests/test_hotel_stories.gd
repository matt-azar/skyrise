extends TestSuite
## What the hotel's guests left in rooms 2401 to 2407 and 2501 to 2506.


func _room(level: int) -> void:
	await start_on(level)
	var hotel := Hotel.of(game)
	for number: String in Hotel.data().rooms: # Every key at once.
		hotel.unlock(number)


func _prop(id: String) -> HotelStory:
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if node.name.to_snake_case().replace("_", "") == ("stories" + id).replace("_", ""):
			return node as HotelStory
	check(false, "no prop called " + id)
	return null


## Stands the player at a place in a prop's own space, on its storey.
func _stand(at: Node3D, offset: Vector3) -> void:
	var storey := Building.elevation(game.floors.level)
	var spot := at.global_transform * offset
	game.player.place(Vector3(spot.x, storey + 0.02, spot.z))
	await physics_frames(4)


func _handle(prop: Node, prompt: String) -> Interactable:
	for found: Interactable in prop.find_children("*", "Interactable", true, false):
		if found.prompt == prompt:
			return found
	check(false, "nothing says " + prompt)
	return null


func test_hotel_stories_bells_card_and_paper() -> void:
	await _room(24)
	Hotel.of(game).tell(&"checked_in", {"room": "2401", "name": "Sam"})
	var welcome := _prop("2401_welcome") as HotelWelcome
	equal(welcome.guest_name(), "Sam", "name on the card")
	await _stand(welcome, Vector3(0, 0, 1.0))
	await wait_until(func() -> bool: return welcome.inside, 3.0, "the room to notice its guest")
	await use(_handle(welcome, "Take some fruit"), "the fruit")
	check(Hands.has(game.player, "fruit"), "no fruit in hand")
	var saved: Variant = welcome.capture()
	welcome.kept = {}
	welcome.restore(saved)
	equal(welcome.guest_name(), "Sam", "name after a save")
	var bells := _prop("2402_bells") as HotelBellCase
	await _stand(bells, Vector3(0, 0, 0.95))
	for i: int in 8:
		await use(_handle(bells, "Turn it" if i == 3 else "Ring " + HotelBellCase.NAMES[i]), "bell %d" % (i + 1))
	equal((bells.kept.rung as Array).size(), 8, "bells rung")
	await use(_handle(bells, "Press the one with no bell"), "the ninth")
	equal(bells.count("far"), 1, "far bells")


func test_hotel_stories_card_trick() -> void:
	await _room(25)
	var trick := _prop("2501_cards") as HotelCardTrick
	await _stand(trick, Vector3(0, 0, 0.95))
	var station := trick.find_children("*", "PropStation", true, false)[0] as PropStation
	await use(station, "the cards")
	equal(game.player.station, station, "station in use")
	var mine: int = trick.order[17]
	for i: int in 3:
		await wait_until(func() -> bool: return not trick._busy, 5.0, "the deal")
		trick.choose(trick.order.find(mine) % 3)
	var hat := _prop("2501_hat") as HotelMagicHat
	await wait_until(func() -> bool: return Hotel.of(game).memory.has("lomax_card"), 8.0, "the reveal")
	equal(int(Hotel.of(game).memory.lomax_card), mine, "the card in the hat")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the end of the trick")
	hat._reach(game.player)
	check(Hands.has(game.player, "playing_card"), "the card is not in the hat")
	var cabinet := _prop("2501_cabinet") as HotelVanishingCabinet
	cabinet._swing(true)
	cabinet._use_inside(game.player)
	equal(Hands.of(game.player).item, null, "hands after the cabinet")
	cabinet._swing(false)
	await wait_until(func() -> bool: return not hat.inside_it.is_empty(), 4.0, "it to vanish")
	hat._reach(game.player)
	check(Hands.has(game.player, "playing_card"), "the cabinet lost something")


func test_hotel_stories_jigsaw_and_cleaning() -> void:
	await _room(24)
	var jigsaw := _prop("2404_jigsaw") as HotelJigsaw
	Hands.of(game.player).take(HotelJigsaw.make_piece())
	await _stand(jigsaw, Vector3(0, 0, 1.0))
	await use(jigsaw.find_children("*", "PropStation", true, false)[0] as PropStation, "the jigsaw")
	for i: int in 20:
		if jigsaw._loose.is_empty():
			break
		var slot := jigsaw._loose[0]
		jigsaw.cursor = Vector2i(slot % 5, slot / 5)
		jigsaw._try()
	check(jigsaw.is_done(), "the jigsaw is not finished")
	await press(&"leave")
	var cart := _prop("2406_cart") as HotelHousekeeping
	for kind: int in 3:
		for i: int in int(HotelHousekeeping.STOCK[kind][1]):
			cart._fill(kind)
			await wait_until(func() -> bool: return not cart._busy, 2.0, "the stock")
	for i: int in HotelHousekeeping.TOWELS:
		cart._fold_one()
		await wait_until(func() -> bool: return not cart._busy, 2.0, "the towels")
	_handle(cart, "Straighten the picture").use(game.player)
	for i: int in range(1, 6):
		check(cart.done(i), "not ticked off: %d" % i)


func test_hotel_stories_clocks_stop_and_go() -> void:
	await _room(25)
	var clocks := _prop("2502_clocks") as HotelOrielClocks
	equal(clocks.size_of_collection(), 40, "clocks")
	check(clocks.running, "they should run while nobody is in")
	await _stand(_prop("2502_winder"), Vector3(0, 0, 0.95))
	await wait_until(func() -> bool: return clocks.inside, 3.0, "the clocks to notice")
	check(not clocks.running, "they did not stop")
	await use(_handle(_prop("2502_winder"), "Wind the clock"), "the clock on the bench")
	await wait_until(func() -> bool: return clocks.running, 4.0, "the clocks to go on")
	var sheet := _prop("2503_lamp_post") as HotelCovered
	sheet.pull()
	check(sheet.pulled, "the sheet is still on")
	var pen := _prop("2505_pen") as HotelSleepPen
	pen.still = 30.0
	for i: int in 400:
		pen._clock += 0.05
		pen.still = 30.0 if not pen.kept.get("deep", false) else 0.0
		pen.push(0.0)
	check(pen.kept.get("deep", false), "the pen drew nothing")


func test_hotel_stories_pictures_are_taken_and_kept() -> void:
	await _room(24)
	var room := _prop("2403_darkroom") as HotelDarkroom
	var shot := Image.create_empty(80, 60, false, Image.FORMAT_RGB8)
	shot.fill(Color.GRAY)
	room.add_negative(shot, "The bar")
	equal(room.film().size(), 1, "pictures on the roll")
	await _stand(room, Vector3(0.1, 0, 0.75))
	await use(room.find_children("*", "PropStation", true, false)[0] as PropStation, "the trays")
	await wait_until(func() -> bool: return room._tray == 0 and not room._busy, 4.0, "the first tray")
	room._bath = 1.15
	room._show_bath()
	check(room._image.albedo_color.r > 0.99, "the print darkens as soon as it is ready")
	for i: int in 3:
		await room._next_tray()
	equal((room.kept.prints as Array).size(), 1, "prints on the line")
	var restored := HotelDarkroom._unpack((room.kept.prints as Array)[0].picture)
	check(restored != null and restored.get_width() == 80, "the print did not keep its picture")
