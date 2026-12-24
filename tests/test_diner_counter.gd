extends TestSuite
## The Comet Diner's dining room: counter, stools, booths, soda fountain, coffee, pie and register.

const LEVEL := 57


func _arrive() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await settle()


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _hands() -> Hands:
	return Hands.of(game.player)


func _stand(x: float, z: float) -> void:
	game.player.place(game.floors.floor_root.to_global(Vector3(x, 0.02, z)), 0.0, 0.0)
	await settle()


## The usable part of a prop whose prompt starts with some words.
func _find(prop: Node, starts: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.enabled and thing.prompt.begins_with(starts):
			return thing
	for node: Node in prop.find_children("*", "Area3D", true, false):
		var thing := node as Interactable
		if thing != null and thing.enabled and thing.prompt.begins_with(starts):
			return thing
	check(false, "nothing to '%s' on %s" % [starts, prop.name])
	return null


func _use(id: String, starts: String) -> void:
	var prop := _prop(id)
	await get_tree().create_timer(0.35).timeout # Prompts follow the hands a few times a second.
	var thing := _find(prop, starts)
	if thing != null:
		await use(thing, "%s (%s)" % [starts, id])


func test_diner_counter_stools_spin_with_whoever_sits() -> void:
	await _arrive()
	await _stand(7.6, 5.4)
	var stool := _prop("CounterStool1") as DinerCounterStool
	await _use("CounterStool1", "Sit down")
	check(game.player.seat != null, "sitting on the stool")
	var before := game.player.yaw
	await get_tree().create_timer(0.8).timeout
	stool.spin()
	await get_tree().create_timer(0.5).timeout
	check(absf(game.player.yaw - before) > 0.5, "the sitter goes around")
	game.player.stand()
	await wait_until(func() -> bool: return not stool.is_spinning(), 30.0, "the stool to stop")


func test_diner_counter_table_things() -> void:
	await _arrive()
	await _stand(7.0, 9.4)
	var caddy := _prop("CounterTableCaddy3") as DinerCounterCaddy
	await _use("CounterTableCaddy3", "Take a napkin")
	equal(_hands().item.id if _hands().item != null else &"", &"diner_napkin", "a napkin in the hands")
	_hands().discard()
	caddy.station_view.use(game.player)
	check(game.player.station == caddy.station_view, "reading the menu")
	await press(&"left")
	check(game.player.station == null, "the menu goes back")
	_hands().take(DinerDish.new({"item": "fries"}))
	_find(caddy, "Ketchup").use(game.player)
	check(_hands().item.data.get("ketchup", false), "ketchup on the fries")
	_hands().discard()


func test_diner_counter_fountain_makes_the_menu() -> void:
	await _arrive()
	await _stand(10.4, 11.3)
	var fountain := _prop("CounterFountain") as DinerCounterFountain
	fountain.station_view.use(game.player)
	await _steps(fountain, ["bell", "ice", "ice", "cola", "cola"])
	await _pour(fountain, "soda", 2.2)
	await _steps(fountain, ["glass"])
	_expect("cola", 0.8)
	fountain.station_view.use(game.player)
	await _steps(fountain, ["bell", "ice", "ice", "cola", "cola", "cherry", "cherries"])
	await _pour(fountain, "soda", 2.0)
	await _steps(fountain, ["glass"])
	_expect("cherry_cola", 0.75)
	fountain.station_view.use(game.player)
	await _steps(fountain, ["tall", "root_beer", "root_beer"])
	await _pour(fountain, "soda", 1.9)
	await _steps(fountain, ["dip_vanilla", "straw", "glass"])
	_expect("root_beer_float", 0.75)
	fountain.station_view.use(game.player)
	await _steps(fountain, ["boat", "banana", "dip_vanilla", "dip_chocolate", "dip_strawberry", "strawberry", "fudge", "cream", "cherries", "nuts", "glass"])
	_expect("banana_split", 0.9)
	fountain.station_view.use(game.player)
	await _steps(fountain, ["tulip", "dip_vanilla", "dip_vanilla", "fudge", "cream", "nuts", "cherries", "glass"])
	_expect("sundae", 0.9)


func test_diner_counter_shakes_need_the_mixer() -> void:
	await _arrive()
	await _stand(10.4, 11.3)
	var fountain := _prop("CounterFountain") as DinerCounterFountain
	fountain.station_view.use(game.player)
	await _steps(fountain, ["can", "chocolate", "chocolate", "dip_vanilla", "dip_vanilla"])
	await _pour(fountain, "milk", 1.1)
	fountain.choose("mixer")
	fountain.act()
	equal(fountain._mixing, "aim", "setting the can on its spindle")
	fountain._clock = 0.0
	fountain._seat_can()
	equal(fountain._mixing, "aim", "a crooked can does not start")
	await wait_until(func() -> bool: return absf(fountain._offset()) < DinerCounterFountain.RIGHT * 0.6, 6.0, "the can to come under the spindle")
	fountain.act()
	equal(fountain._mixing, "spin", "the mixer runs")
	await get_tree().create_timer(5.0).timeout
	fountain.act()
	await _steps(fountain, ["tall"])
	await wait_until(func() -> bool: return not fountain._busy, 5.0, "the shake to be poured")
	await _steps(fountain, ["cream", "cherries", "straw", "glass"])
	_expect("chocolate_shake", 0.8)


func test_diner_counter_odd_mixtures_have_names() -> void:
	var log_ := DinerCounterRecipes.empty_log("tall")
	check(DinerCounterRecipes.is_empty(log_), "a clean glass is empty")
	log_.soda = 0.6
	equal(DinerCounterRecipes.judge(log_).title, "Two cents plain", "only soda")
	log_.milk = 0.15
	log_.syrup = {"chocolate": 2}
	equal(DinerCounterRecipes.judge(log_).title, "Egg cream", "chocolate, milk and soda")
	log_.syrup = {"chocolate": 1, "cola": 1, "cherry": 1, "vanilla": 1}
	equal(DinerCounterRecipes.judge(log_).item, "house_mix", "everything")
	check(DinerFood.is_drink("house_mix"), "a mixture can be drunk")


func test_diner_counter_orders_are_served_and_tipped() -> void:
	await _arrive()
	var place := _prop("CounterPlace3") as DinerCounterPlace
	var diner := Diner.of(place)
	equal(place.place, "stool:3", "the place's name")
	await _stand(7.7, 7.54)
	diner.order("stool:3", ["coffee", "cherry_pie"] as Array[String])
	check(not place.order().is_empty(), "the place waits")
	_hands().take(DinerDish.new({"item": "cherry_pie", "quality": 1.0}))
	await _use("CounterPlace3", "Set it down")
	check(not place.order().is_empty(), "it still waits for coffee")
	_hands().take(DinerCounterCoffee.pot(3))
	await _use("CounterPlace3", "Pour coffee")
	check(place.order().is_empty(), "all of it is there")
	check(place.is_eating, "somebody eats")
	_hands().discard()
	# Nobody eats while they are watched.
	await look_at_point(place.global_position)
	await get_tree().create_timer(8.0).timeout
	equal(int(place.dishes[0].get("bites", 0)), 0, "bites while watched")
	await _stand(7.7, 14.0)
	game.player.yaw = PI
	await wait_until(func() -> bool: return not place.is_eating, 60.0, "the plates to be emptied")
	check(place.tip >= 5, "a tip under the saucer")
	var kept: Variant = JSON.parse_string(JSON.stringify(place.capture()))
	place.restore(kept)
	equal(place.dishes.size(), 2, "dishes after a save")
	await _stand(7.7, 7.54)
	await _use("CounterPlace3", "Take the tip")
	equal(place.tip, 0, "the tip is taken")
	check(DinerHop.count(place, "pocket") > 0, "it is in the pocket")
	await _use("CounterPlace3", "Clear the")
	equal(place.dishes.size(), 1, "one plate less")
	_hands().discard()


func test_diner_counter_guests_ask_for_things() -> void:
	await _arrive()
	await _stand(7.7, 14.0)
	var guests := _prop("CounterGuests") as DinerCounterGuests
	game.player.yaw = PI
	await settle()
	check(guests.ask(), "somebody orders")
	var found := 0
	for place: DinerCounterPlace in get_tree().get_nodes_in_group(DinerCounterPlace.GROUP):
		found += int(not place.order().is_empty())
	equal(found, 1, "places that wait")


func test_diner_counter_coffee_and_pie() -> void:
	await _arrive()
	await _stand(10.5, 9.9)
	await _use("CounterCoffee", "Draw a coffee")
	await get_tree().create_timer(2.2).timeout
	await _use("CounterCoffee", "Take the coffee")
	_expect("coffee", 0.9)
	await _use("CounterCoffee", "Take the pot")
	equal(_hands().item.id if _hands().item != null else &"", DinerCounterCoffee.POT, "the pot in the hands")
	await _use("CounterCoffee", "Put the pot back")
	await _stand(10.5, 12.78)
	var pies := _prop("CounterPies") as DinerCounterPies
	await _use("CounterPies", "Open the pie case")
	check(pies.is_open, "the case is open")
	await get_tree().create_timer(0.7).timeout
	await _use("CounterPies", "Cut a slice of cherry pie")
	_expect("cherry_pie", 0.9)
	equal(int(pies.slices[2]), 7, "cherry slices left")
	pies.restore(JSON.parse_string(JSON.stringify(pies.capture())))
	equal(int(pies.slices[2]), 7, "after a save")


func test_diner_counter_register_rings() -> void:
	await _arrive()
	await _stand(10.2, 4.7)
	var till := _prop("CounterRegister")
	till.call(&"press_key", 0)
	till.call(&"press_key", 11)
	equal(till.get(&"total"), 105, "five cents and a dollar")
	till.call(&"press_key", 14)
	check(till.get(&"is_open"), "the drawer opens")
	equal(till.get(&"till"), 105, "money in the drawer")
	DinerHop.add(till, "pocket", 35)
	till.call(&"press_key", 13)
	equal(till.get(&"till"), 140, "the tips are paid in")
	equal(DinerHop.count(till, "pocket"), 0, "the pocket is empty")
	await use(_find(till, "Ring it up"), "the register")
	check(game.player.station != null, "standing at the register")
	game.player.station.leave()


func test_diner_counter_small_things() -> void:
	await _arrive()
	await _stand(7.7, 9.14)
	await _use("CounterDoughnuts", "Lift the dome")
	await get_tree().create_timer(0.7).timeout
	await _use("CounterDoughnuts", "Take a doughnut")
	_expect("doughnut", 0.9)
	await _stand(7.7, 7.0)
	await _use("CounterStraws1", "Take a straw")
	equal(_hands().item.id if _hands().item != null else &"", &"diner_straw", "a straw")
	_hands().discard()
	await _stand(6.3, 4.3)
	await _use("CounterGumballs", "Turn the crank")
	await get_tree().create_timer(1.1).timeout
	await _use("CounterGumballs", "Take the gumball")
	equal(_hands().item.id if _hands().item != null else &"", &"diner_gumball", "a gumball")
	_hands().discard()
	await _stand(7.5, 4.8)
	await _use("CounterHook1", "Take the hat")
	await _stand(7.5, 6.44)
	await _use("CounterHook2", "Hang it up")
	equal(_prop("CounterHook2").call(&"capture"), "hat", "the hat on another hook")
	await _stand(7.7, 13.0)
	var cup := _prop("CounterFullCup")
	await _use("CounterFullCup", "Drink the coffee")
	check(not bool(cup.call(&"is_full")), "some of it is gone")
	await _stand(7.7, 6.0)
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return cup.call(&"is_full"), 5.0, "the cup to be full again")
	await _stand(10.2, 5.4)
	var checks := _prop("CounterChecks")
	(checks.get(&"_station") as PropStation).use(game.player)
	await press(&"fire")
	await press(&"back")
	await press(&"fire")
	equal((checks.get(&"written") as Array).size(), 2, "lines on the check")
	await press(&"extra")
	equal(_hands().item.id if _hands().item != null else &"", &"diner_check", "the check in the hands")
	await _use("CounterChecks", "Put the check")
	equal(int(checks.get(&"spiked")), 4, "checks on the spike")


func _expect(item: String, least: float) -> void:
	var dish := _hands().item as DinerDish
	check(dish != null, "a dish in the hands: " + item)
	if dish == null:
		return
	equal(dish.data.item, item, "what was made")
	check(float(dish.data.quality) >= least, "%s is good enough: %.2f of %.2f" % [item, dish.data.quality, least])
	_hands().discard()


func _steps(fountain: DinerCounterFountain, ids: Array[String]) -> void:
	for id: String in ids:
		await wait_until(func() -> bool: return not fountain._busy, 5.0, "the fountain to be ready for " + id)
		fountain.choose(id)
		fountain.act()
	await wait_until(func() -> bool: return not fountain._busy, 5.0, "the fountain to finish")


func _pour(fountain: DinerCounterFountain, what: String, seconds: float) -> void:
	fountain.choose(what)
	await settle()
	Input.action_press(&"fire")
	fountain.act()
	await get_tree().create_timer(seconds).timeout
	Input.action_release(&"fire")
	await settle()
