extends TestSuite
## The guards' break room on the security floor.


func _arrive() -> void:
	await start_game()
	await game.floors.load_floor(47)
	game.elevator.place_at(47)
	await settle()


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _stand(x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(47) + 0.02, z))
	await physics_frames(2)


func _held() -> Held:
	return Hands.of(game.player).item


func _again(prop: Prop) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func test_security_break_vending() -> void:
	await _arrive()
	for id: String in ["BreakSnacks", "BreakDrinks"]:
		var machine := _prop(id)
		await _stand(machine.global_position.x, 13.2)
		for slot: int in (machine.get(&"stock") as Array).size():
			await use(machine.get_node("Slot%d" % (slot + 1)) as Interactable, "slot %d" % (slot + 1))
			await wait_until(func() -> bool: return machine.get(&"tray") == slot, 4.0, "it to fall")
			await use(machine.get_node(^"Take") as Interactable, "the tray")
			check(_held() != null, "nothing came out")
			while _held() != null: # Eat or drink all of it.
				_held().on_use.call(game.player)
		equal((_again(machine).stock as Array)[0], 3.0, "what is left")
		machine.call(&"restore", {"stock": [0, 1], "tray": 1})
		equal(machine.get(&"stock")[0], 0, "sold out")
		equal(machine.get(&"tray"), 1, "left in the tray")
		machine.call(&"vend", 0)
		equal(machine.get(&"tray"), 1, "one at a time")


func test_security_break_kitchen() -> void:
	await _arrive()
	var kettle := _prop("BreakKettle")
	await _stand(18.6, 7.4)
	await use(kettle.get_node(^"Kettle") as Interactable, "the kettle")
	equal(_held().id, &"kettle", "the kettle")
	_held().data["water"] = 0.0
	await _stand(18.6, 8.35)
	var tap := _prop("BreakTap")
	await use(tap.find_children("*", "Interactable", true, false)[0] as Interactable, "the tap")
	equal(_held().data.water, 1.0, "water in the kettle")
	await _stand(18.6, 7.4)
	await settle()
	await use(kettle.get_node(^"Kettle") as Interactable, "putting the kettle back")
	equal(_held(), null, "hands")
	await use(kettle.get_node(^"Switch") as Interactable, "the kettle's switch")
	check(kettle.get(&"on"), "the kettle is off")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return not kettle.get(&"on"), 8.0, "the kettle to boil")
	Engine.time_scale = 1.0
	await _stand(18.6, 8.75)
	var mugs := _prop("BreakMugs")
	await use((mugs.get(&"things") as SecurityShelf).get_node(^"Thing4") as Interactable, "Vance's mug")
	check(_held() is SecurityMug, "that is not a mug")
	kettle.get_node(^"Kettle").call(&"use", game.player)
	equal(_held().title, "Mug of tea", "the mug")
	_held().on_use.call(game.player)
	# The microwave takes it, and gives it back hot.
	var oven := _prop("BreakMicrowave")
	oven.call(&"_swing", true, true)
	await _stand(18.6, 9.85)
	await settle()
	await use(oven.get_node(^"Plate") as Interactable, "the microwave's plate")
	check(oven.get(&"inside") != null, "the microwave is empty")
	oven.call(&"start")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return not oven.get(&"running"), 6.0, "the microwave")
	Engine.time_scale = 1.0
	check((oven.get(&"inside") as Held).data.get("hot", false), "it is not hot")
	oven.call(&"_swing", true, true)
	oven.get_node(^"Plate").call(&"use", game.player)
	check(_held() is SecurityMug, "the mug did not come back")
	mugs.call(&"restore", _again(mugs))
	equal((mugs.get(&"things") as SecurityShelf).here[4], false, "the empty place on the shelf")


func test_security_break_cupboards_and_radio() -> void:
	await _arrive()
	var fridge := _prop("BreakFridge")
	await _stand(18.5, 6.3)
	await use(fridge.find_child("Door", true, false) as Interactable, "the refrigerator")
	check(fridge.get(&"is_open"), "it is shut")
	await get_tree().create_timer(0.6).timeout
	await _stand(18.7, 6.45)
	await use((fridge.get(&"things") as SecurityShelf).get_node(^"Thing1") as Interactable, "the stew")
	equal(_held().title, "Tub marked OKORO", "lunch")
	var saved: Variant = _again(fridge)
	fridge.call(&"restore", {})
	fridge.call(&"restore", saved)
	check(fridge.get(&"is_open") and not (fridge.get(&"things") as SecurityShelf).here[1], "the refrigerator forgot")
	for id: String in ["BreakHigh1", "BreakHigh2", "BreakLow1", "BreakLow2"]:
		var cupboard := _prop(id)
		await _stand(18.4, cupboard.global_position.z)
		await use(cupboard.find_child("Door", true, false) as Interactable, id)
		check(cupboard.get(&"is_open"), id + " is shut")
	var radio := _prop("BreakRadio")
	await _stand(18.6, 10.67)
	for i: int in 5:
		await use(radio.get_node(^"Dial") as Interactable, "the radio")
	equal(radio.get(&"tuned"), 0, "round the dial")
	radio.call(&"restore", 3.0)
	equal(radio.get(&"tuned"), 3, "the station")


func test_security_break_rota_and_checkers() -> void:
	await _arrive()
	var rota := _prop("BreakRota")
	await _stand(13.2, 13.2)
	await use(rota.get_node(^"Sign") as Interactable, "the rota")
	equal(rota.get(&"taken")["0"], 1, "the empty watch")
	await use(rota.get_node(^"Turn") as Interactable, "next week")
	await use(rota.get_node(^"Turn") as Interactable, "the week after")
	equal(rota.get(&"taken")["1"], 2, "the watch nobody took")
	var saved: Variant = _again(rota)
	rota.call(&"restore", {})
	rota.call(&"restore", saved)
	equal([rota.get(&"week"), rota.get(&"taken")["0"]], [2, 1], "the rota")
	var game_board := _prop("BreakCheckers")
	await _stand(9.0, 12.8)
	var station := game_board.get_node(^"Station") as PropStation
	await use(station, "checkers")
	check(station.in_use(), "nobody is playing")
	game_board.set(&"_picked", 42)
	check(game_board.call(&"move_to", 33), "a first move")
	check(not game_board.get(&"my_turn"), "it is still the player's turn")
