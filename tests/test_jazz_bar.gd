extends TestSuite
## The Lull's bar: mixing, waiting on tables, the raid and the soda fountain, and every small thing on the bar.

const PROPS := "res://game/props/generated/%s.tscn"


func _enter(prop: String) -> Node3D:
	if game == null:
		await start_game()
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await wait_until(func() -> bool: return game.floors.is_complete, 60.0, "the floor")
		await physics_frames(5)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func _stand(at: Vector3) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	game.player.place(game.floors.floor_root.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


func _club() -> Lull:
	return get_tree().get_first_node_in_group(Lull.GROUP) as Lull


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return Interactable.new()


func _saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


## Puts a finished drink in the player's hands.
func _carry(id: String) -> void:
	var entry := LullBarDrinks.recipe(id)
	var mix := {"parts": entry.parts, "method": entry.method, "glass": entry.glass, "garnish": entry.garnish, "ice": entry.ice, "order": (entry.parts as Dictionary).keys()}
	var glass := BarGlass.make(entry.glass)
	for part: String in entry.parts:
		glass.pour(Color(String(LullBarDrinks.bottle(part).tint)), 0.3, entry.parts[part])
	LullBarDrinks.serve(game.player, {"glass": glass, "id": id, "name": entry.name, "taste": entry.taste, "tastes": LullBarDrinks.tastes(mix), "sips": 0})


## Drinks what a place was served, behind the player's back.
func _drink_up(service: LullBarService, place: Object) -> void:
	var there := (place.get(&"spot") as Node3D).global_position
	var away := game.player.global_position - there
	game.player.place(game.player.global_position, atan2(-away.x, -away.z), 0.0)
	place.set(&"waited", LullBarService.DRINK)
	await wait_until(func() -> bool: return place.get(&"state") == "finished", 4.0, "the drink to be finished unseen")
	check(service.served > 0, "nothing was served")


func test_jazz_bar_recipes() -> void:
	for list: Array in [["jazz_bar/recipes", "recipes", "glasses", false], ["jazz_bar/fountain", "fountain_recipes", "fountain_glasses", true]]:
		var cards: Array = Document.find(list[0]).pages
		var entries: Array = LullBarDrinks.data()[list[1]]
		equal(cards.size(), entries.size(), "cards in " + String(list[0]))
		for i: int in entries.size():
			var entry: Dictionary = entries[i]
			equal(cards[i][0].title, entry.name, "card")
			check((LullBarDrinks.data()[list[2]] as Dictionary).has(entry.glass), "no glass for " + String(entry.name))
			var mix := {"parts": entry.parts, "method": entry.method, "glass": entry.glass, "garnish": entry.garnish, "ice": entry.ice, "order": (entry.parts as Dictionary).keys()}
			equal(LullBarDrinks.judge(mix, list[3]).id, entry.id, "right " + String(entry.name))
			var wrong := mix.duplicate()
			wrong.method = "build" if entry.method != "build" else "shake"
			var found := LullBarDrinks.judge(wrong, list[3])
			equal(found.id, "", String(entry.name) + " made the wrong way")
			if (entry.parts as Dictionary).size() > 1:
				check(String(found.note).begins_with("Almost"), "no hint for " + String(entry.name))
			var ounces := 0.0
			for id: String in entry.parts:
				check(not LullBarDrinks.bottle(id).is_empty(), "no bottle called " + id)
				ounces += float(entry.parts[id])
			check(ounces < BarGlass.room_in(entry.glass), "%s runs over" % entry.name)


func test_jazz_bar_every_mixture_and_order_has_words() -> void:
	var all := LullBarDrinks.data()
	for list: String in ["bottles", "fountain_bottles"]:
		for first: Dictionary in all[list]:
			for second: Dictionary in all[list]:
				if first.id == second.id:
					continue
				var found := LullBarDrinks.judge({"parts": {first.id: 2.0, second.id: 1.0}, "method": "stir", "glass": "rocks", "garnish": {}, "ice": true}, list != "bottles")
				check(String(found.name).length() > 4 and not String(found.name).contains("%") and not String(found.taste).is_empty(), "%s and %s make '%s'" % [first.id, second.id, found.name])
	for pair: Array in [["bottles", "garnishes"], ["fountain_bottles", "toppings"]]:
		for bottle: Dictionary in all[pair[0]]: # One name for two things and one of them can't be used.
			check(not (all[pair[1]] as Dictionary).has(bottle.id), "a bottle and a garnish are both called " + String(bottle.id))
	for order: Dictionary in (all.orders as Array) + [all.nine, all.sergeant]:
		for id: String in order.drinks:
			check(id in ["beer", "soft"] or not LullBarDrinks.recipe(id).is_empty(), "%s asks for %s, which nobody can make" % [order.id, id])
			equal(LullBarDrinks.answers(order, id, {"ounces": 3.0}), 2, "answer to " + String(order.id))
		equal(LullBarDrinks.answers(order, "", {"ounces": 0.0}), 0, "an empty glass for " + String(order.id))


func test_jazz_bar_mix_and_serve_at_the_bar() -> void:
	var bar := await _enter("BarMixing") as LullBarMixing
	var service := await _enter("BarSpike") as LullBarService
	await _stand(Vector3(-18.7, 0, 8.63))
	await use(bar.station_view, "the mat")
	equal(game.player.station, bar.station_view, "station")
	await wait_until(func() -> bool: return not Input.is_action_pressed(&"fire"), 1.0, "the key to be let go")
	bar.choose("highball")
	await press(&"fire")
	for i: int in 3:
		bar.choose("ice")
		await press(&"fire")
	for part: Array in [["gin", 1.9], ["lime_juice", 0.45], ["seltzer", 3.9]]:
		bar.choose(part[0])
		Input.action_press(&"fire")
		bar.call(&"_act")
		await wait_until(func() -> bool: return float((bar.mix.parts as Dictionary).get(part[0], 0.0)) >= part[1], 6.0, "pouring " + String(part[0]))
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return String(bar.get(&"_pouring")).is_empty(), 3.0, "the bottle to go back")
	bar.choose("lime")
	bar.call(&"_act")
	await physics_frames(2)
	await press(&"leave")
	var tray := Hands.of(game.player).item as LullBarTray
	check(tray != null, "nothing on a tray")
	if tray == null:
		return
	equal(tray.drinks[0].id, "rickey", "made %s: %s" % [tray.drinks[0].name, tray.drinks[0].taste])
	check(_club().has_marked("drink"), "the board has no drink")
	check("rickey" in (LullBarDrinks.memory(bar).made as Array), "the card is not ticked")
	var before := (tray.drinks[0].glass as BarGlass).total()
	tray.sip(game.player)
	check((tray.drinks[0].glass as BarGlass).total() < before, "sipping took nothing")
	# Somebody at the end of the bar wanted exactly that.
	service.open.clear()
	service.open.append({"table": 101, "order": "bites", "says": "Something cold that bites back."})
	await _stand(Vector3(-16.6, 0, 11.0))
	await _stand(Vector3(-16.7, 0, 9.65 + 0.7))
	await get_tree().create_timer(0.8).timeout
	var place: Object = (service.get(&"_places") as Dictionary)[101]
	await use(place.get(&"handle") as Interactable, "the coaster")
	equal(place.get(&"state"), "served", "place")
	equal(place.get(&"grade"), 2, "grade")
	equal(Hands.of(game.player).item, null, "in hand after serving")
	check(service.open.is_empty(), "the slip is still on the spike")
	await _drink_up(service, place)
	var state: Variant = _saved(service)
	service.restore(state)
	equal(place.get(&"state"), "finished", "after loading")
	(place.get(&"handle") as Interactable).use(game.player)
	equal(int(LullBarDrinks.memory(service).cents), int(place.get(&"tip")), "in the jar")
	equal(place.get(&"state"), "", "place after the tip")


func test_jazz_bar_tables_in_the_hall() -> void:
	var service := await _enter("BarSpike") as LullBarService
	var props := service.get_parent()
	for number: int in [4, 9]:
		if props.has_node("HallTable%d" % number):
			continue
		var table := StaticBody3D.new()
		table.name = "HallTable%d" % number
		var top := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.7, 0.74, 0.7)
		top.shape = shape
		top.position.y = 0.37
		table.add_child(top)
		props.add_child(table)
		table.global_position = game.floors.floor_root.to_global(Vector3(-14.0 + number * 0.3, 0, 8.0 + (number - 4) * 0.5))
	await physics_frames(3)
	service.find_tables()
	var places := service.get(&"_places") as Dictionary
	check(places.has(4) and places.has(9), "the tables were not found")
	service.open.clear()
	for i: int in 5:
		service.call(&"_take_order", 9)
		check(service.open.back().order == "nine", "table nine wants something else")
		var place: Object = places[9]
		check((place.get(&"spot") as Node3D).position.y > 0.5, "a place under the table")
		_carry("aviation")
		service.call(&"_prompt", place)
		check((place.get(&"handle") as Interactable).prompt.begins_with("Set down the"), "cannot serve table nine")
		(place.get(&"handle") as Interactable).use(game.player)
		equal(place.get(&"grade"), 2, "the violet one")
		check(not String(place.get(&"note")).is_empty(), "no note")
		service.call(&"_finish", place)
		service.call(&"_use", place, game.player)
	check(_club().has_marked("tables"), "five drinks did not count")
	# A wrong one gets a remark and something in the jar all the same.
	service.open.append({"table": 4, "order": "bites", "says": "Something cold that bites back."})
	_carry("egg_cream")
	service.call(&"_use", places[4], game.player)
	equal(places[4].get(&"grade"), 0, "an egg cream does not bite")
	check(int(places[4].get(&"tip")) > 0 and not String(places[4].get(&"note")).is_empty(), "no word about it")


func test_jazz_bar_raid() -> void:
	var lever := await _enter("BarLever") as LullBarLever
	var back := await _enter("BarBack") as LullBarBack
	var mixing := await _enter("BarMixing") as LullBarMixing
	var soda := await _enter("BarSoda") as LullBarSoda
	var service := await _enter("BarSpike") as LullBarService
	check(back.count_bottles() >= 60, "only %d bottles" % back.count_bottles())
	check(mixing.visible and not soda.visible, "the wrong bar is out")
	await _stand(Vector3(-18.9, 0, 7.3))
	await use(_handle(lever, "Pull the coat hook"), "the hook")
	await wait_until(func() -> bool: return back.tipped > 0.5, 6.0, "the shelves to tip")
	await wait_until(func() -> bool: return _club().hiding, 6.0, "the club to hide")
	check(soda.visible and not mixing.visible and is_equal_approx(back.tipped, 1.0), "the bar is still a bar")
	equal(service.top_slip().place, "Reading room", "slip in a raid")
	await wait_until(func() -> bool: return _club().has_marked("raid"), 60.0, "the Sergeant to go")
	# Make him something at the fountain.
	_carry("lemon_phosphate")
	var place: Object = (service.get(&"_places") as Dictionary)[101]
	service.call(&"_prompt", place)
	(place.get(&"handle") as Interactable).use(game.player)
	equal(place.get(&"grade"), 2, "a phosphate")
	await _stand(Vector3(-18.7, 0, 8.63))
	await use(soda.station_view, "the fountain")
	equal(game.player.station, soda.station_view, "at the fountain")
	await press(&"leave")
	await _stand(Vector3(-18.9, 0, 7.3))
	await wait_until(func() -> bool: return not _club().get(&"_throwing"), 6.0, "the lights")
	await use(_handle(lever, "Put the coat hook back"), "the hook")
	await wait_until(func() -> bool: return not _club().hiding, 6.0, "the bar to come back")
	check(mixing.visible and not soda.visible and is_zero_approx(back.tipped), "the bar did not come back")
	await wait_until(func() -> bool: return not _club().get(&"_throwing"), 6.0, "the lights")


func test_jazz_bar_loads_in_the_middle_of_a_raid() -> void:
	var back := await _enter("BarBack") as LullBarBack
	var soda := await _enter("BarSoda") as LullBarSoda
	var front := await _enter("BarFront") as LullBarFront
	var club := _club()
	var state: Dictionary = JSON.parse_string(JSON.stringify(club.capture()))
	state.hiding = true
	club.restore(state)
	check(soda.visible and is_equal_approx(back.tipped, 1.0) and is_equal_approx(float(front.get(&"_turn")), 1.0), "not hidden after loading")
	check(is_equal_approx((back.get(&"_board") as Node3D).rotation.x, PI), "the sign still says the wrong thing")
	state.hiding = false
	club.restore(state)
	check(not soda.visible and is_zero_approx(back.tipped) and is_zero_approx(float(front.get(&"_turn"))), "still hidden after loading")


func test_jazz_bar_pours_the_cellar_gin() -> void:
	var bar := await _enter("BarMixing") as LullBarMixing
	_club().memory["cellar"] = {"bottle": {"name": "Number Nine", "color": "c8d8a0", "botanicals": ["juniper", "rose"]}}
	_club().tell(&"gin")
	check((bar.get(&"_things") as Array).any(func(thing: Dictionary) -> bool: return thing.id == "own" and thing.title == "Number Nine"), "the bottle is not on the bar")
	equal(LullBarDrinks.judge({"parts": {"own": 2.0, "cordial": 0.75}, "method": "shake", "glass": "coupe", "garnish": {"lime": 1}, "ice": true, "order": []}).id, "gimlet", "with the player's own gin")
	_club().memory.erase("cellar")


func test_jazz_bar_small_things() -> void:
	var player := (await _enter("BarBack") as Node3D).get_tree().get_first_node_in_group(&"player") as Player
	for thing: Array in [["BarMatches", "Take a matchbook", &"matchbook"], ["BarCoasters", "Take a coaster", &"coaster"], ["BarOlives", "Take an olive", &"olive"], ["BarTrays", "Take a tray", &"tray"]]:
		_handle(await _enter(thing[0]), thing[1]).use(player)
		var item := Hands.of(player).item
		check(item != null and item.id == thing[2], "%s gave nothing" % thing[0])
		if item != null and item.on_use.is_valid():
			item.on_use.call(player)
			if thing[2] == &"matchbook":
				item.on_use.call(player)
				equal(int(item.data.left), 8, "matches left")
	Hands.of(player).discard()
	for quick: Array in [["BarTipJar", "Rattle"], ["BarDice", "Roll"], ["BarNuts", "Have some"], ["BarRag", "Wipe"], ["BarSiphonA", "Squirt"], ["BarIceWell", "Take some ice"], ["BarSink", "Turn on"], ["BarPicture1", "Look at"], ["BarLamp", "Pull"], ["BarRegister", "Ring"]]:
		_handle(await _enter(quick[0]), quick[1]).use(player)
	await get_tree().create_timer(2.0).timeout
	check(not (await _enter("BarDice")).get(&"_busy"), "the dice are still rolling")
	var light := await _enter("BarLamp")
	var state: Variant = _saved(light)
	equal(state, false, "lamp after the chain")
	light.call(&"_light", true)
	light.call(&"restore", state)
	equal(light.get(&"on"), false, "lamp after loading")
	var back := await _enter("BarBack")
	_handle(back, "Open the drawer").use(player)
	_handle(back, "Open the cupboard").use(player)
	state = _saved(back)
	equal((state.open as Array).count(true), 2, "open in the back bar")
	back.call(&"restore", state)
	equal((_saved(back).open as Array).count(true), 2, "open after loading")


func test_jazz_bar_draws_a_beer() -> void:
	var taps := await _enter("BarTaps")
	await _stand(Vector3(-18.65, 0, 9.95))
	await use(taps.get(&"station_view") as PropStation, "the taps")
	if game.player.station == null:
		return
	Input.action_press(&"back")
	await get_tree().create_timer(0.5).timeout
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return (taps.get(&"_glass") as BarGlass).total() > 12.0, 8.0, "the pint to fill")
	Input.action_release(&"fire")
	Input.action_release(&"back")
	await physics_frames(5)
	await press(&"leave")
	var tray := Hands.of(game.player).item as LullBarTray
	check(tray != null and tray.drinks[0].name == "Lull Lager" and tray.drinks[0].id == "beer", "no beer on the tray")


func test_jazz_bar_telephone() -> void:
	var phone := await _enter("BarPhone")
	await _stand(Vector3(-18.85, 0, 12.45))
	await use(phone.get(&"station_view") as Interactable, "the phone")
	for digit: String in "2740147":
		phone.call(&"dial", int(digit))
		await wait_until(func() -> bool: return not phone.get(&"_turning"), 2.0, "the dial")
	check(Captions.showing(self).begins_with("Busy"), "its own number should be busy")
	await press(&"leave")
