extends CasinoSuite
## The Tail Light Lounge on level 61 and the Chuck Wagon on level 62.

const HELD := &"fire"


## Holds down or lets go of the button that works a station.
func hold(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = HELD
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func upstairs(prop: String) -> Node3D:
	var found := await enter(prop)
	return found


## Points at a bottle and holds until this much has run.
func pour(bar: CasinoLoungeBar, id: String, ounces: float) -> void:
	bar._point_at(bar.find(id))
	await hold(true)
	var into := bar.drink if id == "soda" else bar.tin
	await wait_until(func() -> bool: return into.parts.get(id, 0.0) >= ounces - 0.12, 8.0, "the " + id)
	await hold(false)
	await wait_until(func() -> bool: return bar._busy == null, 2.0, "the bottle to go back")


func test_casino_lounge_recipes_can_be_made() -> void:
	for recipe: Dictionary in CasinoLoungeDrink.data().recipes:
		var made := CasinoLoungeDrink.new()
		for id: String in recipe.parts:
			made.parts[id] = float(recipe.parts[id])
		made.method = recipe.method
		made.glass = recipe.glass
		made.ice = recipe.ice
		made.garnish = recipe.garnish
		check(made.volume() <= float(CasinoLoungeDrink.data().glasses[recipe.glass].ounces), "%s runs over" % recipe.name)
		equal(made.recipe().get("id"), recipe.id, "the recipe found")
		equal(made.verdict(true).comets, 5, "comets for a perfect " + String(recipe.name))
		equal(CasinoLoungeDrink.unpack(JSON.parse_string(JSON.stringify(made.pack()))).verdict(true).comets, 5, "comets after saving")
	var odd := CasinoLoungeDrink.new()
	odd.parts["lime"] = 3.0
	check(int(odd.verdict(false).comets) >= 1 and not String(odd.verdict(false).line).is_empty(), "nothing kind to say about lime juice")


func test_casino_lounge_perihelion_lights_the_star() -> void:
	var bar := await enter("LoungeBar") as CasinoLoungeBar
	for piece: String in ["A", "B", "C"]:
		var coaster := await enter("LoungeCoaster" + piece)
		(coaster.get_node(^"Document") as Document).use(game.player)
		await get_tree().process_frame
		game.player.station.leave()
	bar.card = 7
	bar._show_card()
	check("Coupe" in bar._card.text and "gin" in bar._card.text and "Shake" in bar._card.text, "the pieces are not on the card: " + bar._card.text)
	await stand(bar, Vector3(0, 0, -0.85))
	await use(bar._station, "the bar")
	equal(game.player.station, bar._station, "station in use")
	await hold(false)
	await physics_frames(3)
	bar._point_at(bar.find("coupe"))
	await press(HELD)
	check(bar._has_glass, "no glass was taken")
	await pour(bar, "gin", 1.5)
	await pour(bar, "apricot", 1.0)
	await pour(bar, "lemon", 0.75)
	await pour(bar, "grenadine", 0.25)
	bar._point_at(bar.find("tin"))
	await press(HELD)
	equal(bar.tin.method, "", "shaken without ice")
	bar._point_at(bar.find("ice"))
	await press(HELD)
	check(bar.tin.ice, "no ice in the shaker")
	bar._point_at(bar.find("tin"))
	await hold(true)
	await wait_until(func() -> bool: return bar.tin.method == "shaken", 6.0, "the shaking")
	await hold(false)
	await wait_until(func() -> bool: return bar._busy == null, 3.0, "the shaker to go down")
	for id: String in ["strainer", "peel", "serving"]:
		bar._point_at(bar.find(id))
		await press(HELD)
	equal(game.player.station, null, "station after serving")
	var held := Hands.of(game.player).item
	check(held != null and held.id == &"casino_drink" and held.title == "Perihelion", "no Perihelion in hand")
	check(Casino.has_star(bar, "cocktail"), "the star is dark")
	check(int(bar.best.perihelion.comets) >= 3, "too few comets")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(bar.capture()))
	bar.restore({"best": {}})
	bar.restore(kept)
	check(bar.best.has("perihelion"), "the record was lost")
	if held == null:
		return
	for i: int in 4:
		held.on_use.call(game.player)
	equal(held.verb, "", "verb of an empty glass")
	Hands.of(game.player).discard()
	# The same again waits at the end of the bar, laid while nobody looks.
	var place := await enter("LoungeUsualDrink") as CasinoLoungeUsual
	game.player.place(place.global_position + Vector3(-1.0, 0.02 - 1.09, 1.0), PI)
	await physics_frames(3)
	place.look_in(10.0)
	check(not place.there, "laid with the player beside it")
	game.player.place(Vector3(9.6, 0.02 + Building.elevation(61), -6.4), PI)
	await physics_frames(3)
	place.look_in(10.0)
	check(place.there, "the usual was not laid")
	place._use(game.player)
	equal(Hands.of(game.player).item.title, "Perihelion", "the usual")
	Hands.of(game.player).discard()


func test_casino_lounge_bottles_are_tossed_and_caught() -> void:
	var bar := await enter("LoungeBar") as CasinoLoungeBar
	await stand(bar, Vector3(0, 0, -0.85))
	bar._station.use(game.player)
	await physics_frames(3)
	bar._point_at(bar.find("rye"))
	await key(KEY_R)
	check(bar._air >= 0.0, "the bottle was not tossed")
	await wait_until(func() -> bool: return bar._air > CasinoLoungeBar.CATCH + 0.05, 3.0, "the bottle to come down")
	await hold(true)
	equal(bar.show, 1, "tosses caught")
	await wait_until(func() -> bool: return bar.tin.parts.get("rye", 0.0) > 0.3, 3.0, "the pour out of the catch")
	await hold(false)
	await wait_until(func() -> bool: return bar._busy == null, 2.0, "the bottle to go back")
	bar.toss()
	await wait_until(func() -> bool: return bar._busy == null, 3.0, "the bottle to land")
	equal(bar.show, 1, "tosses caught after one was missed")
	bar._station.leave()


# At real speed: the tape plays in real time, and the players follow it.
func test_casino_lounge_trio_leaves_room() -> void:
	var band := await enter("LoungeBandBox") as CasinoLoungeBand
	await stand(band, Vector3(0, 0, 0.9))
	await use(band._button, "the trio's box")
	check(band.is_playing(), "no music")
	equal(band._band.size(), 3, "instruments on the stage")
	await wait_until(func() -> bool: return band._next["drums"] > 3, 6.0, "the drums to move")
	var vibes := band._band["vibes"]
	vibes.played.use(game.player)
	check(band.is_taken("vibes"), "the tape kept the vibraphone")
	equal(band._mix.get_sync_stream_volume(0), CasinoLoungeBand.SILENT, "loudness of the tape's vibraphone")
	await key(KEY_T)
	vibes.played.leave()
	equal(band._mix.get_sync_stream_volume(0), CasinoLoungeBand.LOUD[0], "loudness after the player left")
	band.next()
	check(not band.is_playing(), "the music went on")
	band.restore(JSON.parse_string(JSON.stringify({"at": 2})))
	equal(band.at, 2, "the next tune")
	var chips := Casino.chips(band)
	var jar := await enter("LoungeTips")
	await stand(jar, Vector3(0, -0.645, 0.8))
	jar.call(&"_tip", game.player)
	equal(Casino.chips(band), chips - 1, "chips after a tip")
	band.stop()
	var mic := await enter("LoungeMic")
	mic.call(&"speak")
	mic.call(&"speak")
	await get_tree().create_timer(2.6).timeout


func test_casino_lounge_poker_dice() -> void:
	equal(CasinoLoungeDice.rank([3, 3, 3, 3, 3]), 0, "five of a kind")
	equal(CasinoLoungeDice.rank([1, 2, 3, 4, 5]), 3, "straight")
	equal(CasinoLoungeDice.rank([0, 1, 2, 3, 5]), 7, "nothing")
	equal(CasinoLoungeDice.rank([2, 2, 4, 4, 4]), 2, "full house")
	equal(CasinoLoungeDice.rank([2, 2, 4, 4, 1]), 5, "two pair")
	var dice := await enter("LoungeDice") as CasinoLoungeDice
	await stand(dice, Vector3(0, -1.09, 0.75))
	dice._station.use(game.player)
	await physics_frames(3)
	var before := Casino.chips(dice)
	await press(HELD)
	await wait_until(func() -> bool: return dice.throws == 1, 4.0, "the first throw")
	var first := dice.faces[2]
	await key(KEY_3)
	check(dice.kept[2], "the die was not kept")
	await press(HELD)
	await wait_until(func() -> bool: return dice.played == 1, 4.0, "the second throw")
	equal(dice.faces[2], first, "the die that was kept")
	equal(Casino.chips(dice), before - 1 + int(CasinoLoungeDice.HANDS[CasinoLoungeDice.rank(dice.faces)][1]), "chips after the game")
	dice._station.leave()
	var faces := dice.faces.duplicate()
	dice.restore(JSON.parse_string(JSON.stringify(dice.capture())))
	equal(dice.faces, faces, "the dice after loading")


func test_casino_lounge_small_things() -> void:
	var machine := await enter("LoungeSmokes")
	await stand(machine, Vector3(0, 0, 0.9))
	var chips := Casino.chips(machine)
	machine.call(&"pull", 1)
	await wait_until(func() -> bool: return int(machine.get(&"_waiting")) == 1, 3.0, "the pack")
	equal(Casino.chips(machine), chips - 1, "chips after a pack")
	machine.restore(JSON.parse_string(JSON.stringify(machine.capture())))
	for thing: Node in machine.get_children():
		if thing is Interactable and (thing as Interactable).prompt == "Take the pack":
			await use(thing as Interactable, "the tray")
	var held := Hands.of(game.player).item
	check(held != null and String(held.id).begins_with("candy_smokes"), "no candy cigarettes")
	if held != null:
		held.on_use.call(game.player)
	Hands.of(game.player).discard()
	var book := CasinoLoungeMatches.give(game.player)
	book.on_use.call(game.player)
	check(book.has_node(^"Match"), "the match did not light")
	Hands.of(game.player).discard()
	var phone := await enter("LoungePhone")
	await stand(phone, Vector3(0, -1.2, 0.75))
	(phone.get_node(^"Station") as PropStation).use(game.player)
	await physics_frames(2)
	check(Captions.is_asking(phone), "no numbers to dial")
	await key(KEY_3)
	await wait_until(func() -> bool: return int((phone.get(&"calls") as Array)[2]) == 1, 6.0, "somebody to pick up")
	game.player.station.leave()
	var lamp := await enter("LoungeLampSouth")
	(lamp.get_children().filter(func(n: Node) -> bool: return n is Interactable)[0] as Interactable).use(game.player)
	check(not lamp.get(&"on"), "the lamp stayed on")


func test_casino_lounge_tall_plate_beats_ivy() -> void:
	var tall: Array[String] = ["mash", "pie", "jello", "corn", "steak", "beans", "rolls", "cornbread", "eggs", "rib", "chicken"]
	check(CasinoLoungePlate.inches(tall) > float(CasinoLoungeGauge.FAME[0][1]), "that plate is too short: %.2f" % CasinoLoungePlate.inches(tall))
	var wagon := await enter("LoungeWagon") as CasinoLoungeBuffet
	await stand(wagon, Vector3(0, 0, 1.1))
	for thing: Node in wagon.get_children():
		if thing is Interactable and (thing as Interactable).prompt.ends_with("macaroni"):
			await use(thing as Interactable, "the macaroni")
	equal(CasinoLoungePlate.in_hand(game.player), null, "a helping without a plate")
	var held := CasinoLoungePlate.hold(game.player)
	var plate := CasinoLoungePlate.plate_of(held)
	for id: String in tall:
		check(CasinoLoungePlate.add(game.player, id, wagon), "it fell at the " + id)
	equal(plate.pile.size(), tall.size(), "helpings on the plate")
	check(not CasinoLoungePlate.add(game.player, "mash", wagon), "two helpings of one thing")
	var gauge := await enter("LoungeGauge") as CasinoLoungeGauge
	await stand(gauge, Vector3(0, 0, 1.3))
	await use(gauge._use, "the gauge")
	await wait_until(func() -> bool: return gauge.beaten, 4.0, "the record")
	check(gauge._rows.text.begins_with("1  YOU"), "the wall says " + gauge._rows.text)
	await wait_until(func() -> bool: return CasinoLoungePlate.in_hand(game.player) != null, 5.0, "the plate to come back")
	gauge.restore(JSON.parse_string(JSON.stringify(gauge.capture())))
	check(gauge.beaten and gauge.best > 14.25, "the record was lost")
	# Round things on round things don't last.
	var fell := CasinoLoungePlate.hold(game.player, ["corn", "chicken", "meatballs"])
	check(not CasinoLoungePlate.add(game.player, "rolls", wagon), "four round things stood up")
	check(CasinoLoungePlate.plate_of(fell).pile.size() < 3, "nothing fell off")
	Hands.of(game.player).discard()


func test_casino_lounge_plate_is_eaten_at_a_table() -> void:
	var table := await enter("LoungeTable1")
	CasinoLoungePlate.hold(game.player, ["mash", "steak"])
	await stand(table, Vector3(0, 0, 1.25))
	var place: Interactable = table.get(&"_place")
	place.use(game.player)
	check(table.get(&"laid"), "the plate was not set down")
	equal(CasinoLoungePlate.in_hand(game.player), null, "the plate is still in hand")
	(table.get_node(^"Seat1") as Seat).use(game.player)
	await get_tree().create_timer(0.8).timeout
	table.restore(JSON.parse_string(JSON.stringify(table.capture())))
	place.use(game.player)
	equal((table.get(&"pile") as Array).size(), 1, "helpings left")
	place.use(game.player)
	equal(place.prompt, "Take the empty plate", "prompt over an empty plate")
	place.use(game.player)
	check(CasinoLoungePlate.in_hand(game.player) != null, "no empty plate to carry")
	game.player.stand()
	await get_tree().create_timer(0.8).timeout
	# Which goes to the dish pit.
	var pit := await enter("LoungeDishPit") as CasinoLoungeDishPit
	await stand(pit, Vector3(0, 0, 0.8))
	await use(pit._station, "the dish pit")
	equal(CasinoLoungePlate.in_hand(game.player), null, "the plate was not left")
	await get_tree().process_frame
	pit._down = true
	for sweep: int in 60:
		for x: int in 8:
			pit.aim(Vector2(-0.49 + x * 0.14, -0.12 if sweep % 2 == 0 else 0.13), 0.05, true)
	equal(pit.washed, CasinoLoungeDishPit.PLATES, "plates washed")
	pit._station.leave()
	pit.restore(JSON.parse_string(JSON.stringify(pit.capture())))
	equal(pit.dirt.max(), 0.0, "dirt after loading")


func test_casino_lounge_eggs_to_order() -> void:
	var stove := await enter("LoungeGriddle") as CasinoLoungeGriddle
	await stand(stove, Vector3(0, 0, 0.8))
	stove.ring()
	stove.order = 1 # Over easy.
	var results: Array[bool] = []
	stove.put_up.connect(func(right: bool) -> void: results.append(right))
	await use(stove._handles[1], "the griddle")
	check(not stove.eggs[1].is_empty(), "no eggs on the heat")
	await wait_until(func() -> bool: return float(stove.eggs[1].done) > 0.6, 12.0, "the first side")
	stove.work(1, game.player)
	check(stove.eggs[1].turned, "they were not turned")
	stove.restore(JSON.parse_string(JSON.stringify(stove.capture())))
	await wait_until(func() -> bool: return float(stove.eggs[1].over) > 0.4, 8.0, "the other side")
	stove.work(1, game.player)
	equal(results, [true] as Array[bool], "orders put up")
	equal(stove.filled, 1, "orders filled")


func test_casino_lounge_wagon_extras() -> void:
	var machine := await enter("LoungeSoftServe") as CasinoLoungeSoftServe
	await stand(machine, Vector3(0, -0.92, 0.9))
	machine._station.use(game.player)
	await get_tree().process_frame
	for i: int in 500: # Follow it.
		machine.run(0.02, true, clampf((machine._drift - machine._x) * 60.0, -1.0, 1.0))
		if machine._done:
			break
	check(machine.best >= CasinoLoungeSoftServe.MOST - 1.0, "only %.1f turns with a steady hand" % machine.best)
	check(Hands.of(game.player).item != null and Hands.of(game.player).item.id == &"soft_serve", "no cone")
	Hands.of(game.player).discard()
	var cooler := await enter("LoungeCooler")
	cooler.call(&"swing", true)
	await get_tree().create_timer(1.1).timeout
	check(cooler.get(&"open"), "the cooler is shut")
	cooler.restore({"open": false})
	check(not cooler.get(&"open"), "the cooler is open")
	var pies := await enter("LoungePies")
	await stand(pies, Vector3(0, -0.92, 1.0))
	pies.call(&"_give", game.player)
	equal(Hands.of(game.player).item.id, &"pie", "a slice of pie")
	Hands.of(game.player).discard()
	var urn := await enter("LoungeUrn")
	urn.call(&"_draw", game.player)
	await wait_until(func() -> bool: return Hands.of(game.player).item != null, 4.0, "the coffee")
	Hands.of(game.player).discard()
	var jello := await enter("LoungeJello")
	(jello.get_node(^"Serve") as Interactable).use(game.player)
	await get_tree().create_timer(3.0).timeout
	check(not jello.is_processing(), "the jello never settles")
