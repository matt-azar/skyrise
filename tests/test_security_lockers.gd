extends TestSuite
## The guards' locker room on the security floor.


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


func test_security_lockers_open_and_differ() -> void:
	await _arrive()
	var notes := {}
	for id: String in ["Okoro", "Bell", "Finch", "Marsh", "Dunn", "Vance", "Vacant", "You", "Spare", "Ivy"]:
		var locker := _prop("Lockers" + id)
		await _stand(18.6, locker.global_position.z)
		await use(locker.find_child("Door", true, false) as Interactable, "the locker of " + id)
		check(locker.get(&"is_open"), id + " is shut")
		await get_tree().create_timer(0.55).timeout
		await use(locker.get_node(^"Look") as Interactable, "the inside of " + id)
		notes[Captions.showing(game.player)] = true
		var shelf := locker.get(&"things") as SecurityShelf
		for i: int in shelf.here.size():
			await use(shelf.get_node("Thing%d" % i) as Interactable, "a thing in " + id)
			equal(shelf.here[i], false, "taken from " + id)
			Hands.of(game.player).discard()
		locker.call(&"restore", _again(locker))
		check(locker.get(&"is_open") and true not in shelf.here, id + " was forgotten")
		locker.call(&"swing", false, true)
	equal(notes.size(), 10, "different lockers")
	var ivy := _prop("LockersIvy")
	var before: int = ivy.get(&"_changing")
	ivy.call(&"swing", true, true)
	ivy.call(&"swing", false)
	ivy.call(&"swing", true)
	equal(ivy.get(&"_changing"), before, "changed during a visit")
	ivy.call(&"restore", _again(ivy))
	check(ivy.get(&"_changing") != before, "the same on the next visit")


func test_security_lockers_flashlight() -> void:
	await _arrive()
	var rack := _prop("LockersLights")
	var at := rack.global_transform * Vector3(0, 0, 0.9)
	await _stand(at.x, at.z)
	await use((rack.get(&"things") as SecurityShelf).get_node(^"Thing1") as Interactable, "a flashlight")
	var light := _held() as SecurityFlashlight
	check(light != null, "that is not a flashlight")
	await press(Hands.USE)
	check(light.on and (light.get(&"_beam") as SpotLight3D).visible, "it does not light")
	check(SecurityThings.is_metal(light), "the arch would not mind it")
	var dropped := Hands.of(game.player).put_down()
	await settle()
	check(dropped.item == light and light.on, "it went out when put down")
	rack.call(&"restore", _again(rack))
	equal((rack.get(&"things") as SecurityShelf).here, [true, false, true, true], "the rack")


func test_security_lockers_uniform_and_keys() -> void:
	await _arrive()
	var rail := _prop("LockersRail")
	var shelf := rail.get(&"things") as SecurityShelf
	for i: int in shelf.here.size():
		var thing := shelf.get_node("Thing%d" % i) as Interactable
		await _stand(thing.global_position.x, -13.7)
		await use(thing, thing.prompt)
		check(_held() != null and _held().on_use.is_valid(), "nothing to wear")
		_held().on_use.call(game.player)
		await settle()
		await use(thing, "hanging it up")
		equal(shelf.here[i], true, "it was not hung up")
	var keys := _prop("LockersKeys")
	var at := keys.global_transform * Vector3(0.1, 0, 0.9)
	await _stand(at.x, at.z)
	await use(keys.find_child("Door", true, false) as Interactable, "the key cabinet")
	await get_tree().create_timer(0.55).timeout
	await use((keys.get(&"things") as SecurityShelf).get_node(^"Thing2") as Interactable, "keys")
	equal(_held().title, "Keys to the Eye", "the keys")


func test_security_lockers_boots_and_clock() -> void:
	await _arrive()
	var polisher := _prop("LockersPolisher")
	await _stand(17.0, -13.6)
	await use(polisher.get_node(^"Station") as PropStation, "the boot polisher")
	await wait_until(func() -> bool: return bool(polisher.get_node(^"Station").get(&"_armed")), 2.0, "the key to be let go")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return float(polisher.get(&"shine")) > 0.05, 3.0, "the brushes")
	Input.action_release(&"fire")
	polisher.call(&"brush", 20.0)
	(polisher.get_node(^"Station") as PropStation).leave()
	await wait_until(func() -> bool: return not polisher.is_processing(), 5.0, "the brushes to stop")
	equal(polisher.get(&"shine"), 4.0, "the shine")
	polisher.call(&"restore", _again(polisher))
	equal(polisher.get(&"shine"), 4.0, "the shine, remembered")
	var clock := _prop("LockersClock")
	await _stand(17.5, -6.0)
	await use(clock.get_node(^"Lever") as Interactable, "the time clock")
	check(clock.call(&"is_in"), "not on duty")
	var saved: Variant = _again(clock)
	clock.call(&"punch")
	check(not clock.call(&"is_in"), "still on duty")
	clock.call(&"restore", saved)
	check(clock.call(&"is_in"), "the card was forgotten")
