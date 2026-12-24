extends TestSuite
## Being processed on the security floor: number, form, bag, arch, face, fingers, badge.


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


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _again(prop: Prop) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func test_security_intake_number_and_form() -> void:
	await _arrive()
	var intake := _prop("IntakeBoard") as SecurityIntake
	await _stand(-18.6, 0.0)
	await use(_prop("IntakeTicket").get_node(^"Tongue") as Interactable, "the ticket machine")
	equal(_held().id, &"ticket:48", "the ticket")
	equal(intake.done, [&"ticket"] as Array[StringName], "steps done")
	Engine.time_scale = 8.0
	await wait_until(func() -> bool: return intake.serving == 48, 12.0, "the number to come up")
	Engine.time_scale = 1.0
	await _stand(-18.6, 8.75)
	var counter := _prop("IntakeCounter")
	var station := counter.get_node(^"Station") as PropStation
	await use(station, "the form")
	for i: int in 6:
		await press(&"right")
		await press(&"back")
	check(counter.call(&"is_filled"), "the form has gaps")
	check(&"form" not in intake.done, "a form without a stamp was accepted")
	await _key(KEY_3)
	await wait_until(func() -> bool: return &"form" in intake.done, 4.0, "the stamp")
	equal(intake.answers.name, "You", "the name")
	var saved: Variant = _again(counter)
	await wait_until(func() -> bool: return not counter.get(&"_busy"), 3.0, "the stamp to go back")
	await _key(KEY_F)
	equal(_held().id, &"form_copy", "the pink copy")
	check(not counter.call(&"is_filled"), "the next form is not blank")
	counter.call(&"restore", saved)
	check(counter.call(&"is_filled") and (counter.get(&"marks") as Array).size() == 1, "the form was forgotten")


func test_security_intake_bags_and_arch() -> void:
	await _arrive()
	var intake := _prop("IntakeBoard") as SecurityIntake
	var machine := _prop("IntakeXray")
	Engine.time_scale = 5.0
	await _stand(-18.45, -2.0)
	await use(machine.get_node(^"Bag2") as Interactable, "a bag on the shelf")
	await wait_until(func() -> bool: return &"bag" in intake.done, 15.0, "the bag to go through")
	await wait_until(func() -> bool: return not machine.get(&"running"), 10.0, "the bag to go back")
	await _stand(-18.2, -5.0)
	await use(machine.get_node(^"Station") as PropStation, "the X-ray's screen")
	check((machine.get_node(^"Station") as PropStation).in_use(), "nobody is at the screen")
	for bag: int in [6, 7]:
		machine.call(&"send", bag)
		await wait_until(func() -> bool: return machine.get(&"seen")[bag], 15.0, "an odd bag")
		await _key(KEY_F)
		check(machine.get(&"flagged")[bag], "the bag was not marked")
		await wait_until(func() -> bool: return not machine.get(&"running"), 10.0, "the bag to go back")
	check(Facts.has("device_used:security_odd_bags"), "both odd bags were marked and nobody noticed")
	(machine.get_node(^"Station") as PropStation).leave()
	# Something of the player's own.
	Hands.of(game.player).take(SecurityThings.held("intake/watch"))
	await _stand(-18.2, -3.75)
	await settle()
	await use(machine.get_node(^"Tray") as Interactable, "the belt")
	equal(_held(), null, "hands while it goes through")
	await wait_until(func() -> bool: return not machine.get(&"running"), 15.0, "the watch to go through")
	Engine.time_scale = 1.0
	await _stand(-18.2, -6.2)
	await settle()
	await use(machine.get_node(^"Tray") as Interactable, "the watch")
	equal(_held().id, &"watch", "what came out")
	var saved: Variant = _again(machine)
	machine.call(&"restore", saved)
	equal((machine.get(&"flagged") as Array).count(true), 2, "marks after coming back")
	# Through the arch with it, and then without.
	var arch := _prop("IntakeArch")
	await _stand(-17.3, -3.3)
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return arch.get(&"passes") == 1, 4.0, "walking through the arch")
	Input.action_release(&"forward")
	equal((arch.get(&"_reading") as Label3D).text, "POCKET WATCH", "what the arch minds")
	check(&"arch" in intake.done, "the arch did not report")
	await _stand(-16.1, -3.0)
	await settle()
	await use(_prop("IntakeDish").get_node(^"Dish") as Interactable, "the dish")
	equal(_held(), null, "the watch in the dish")
	arch.call(&"walked")
	equal((arch.get(&"_reading") as Label3D).text, "NOTHING ON YOU", "with empty hands")
	equal(int(_again(arch).passes), 2, "passes kept")


func test_security_intake_face_fingers_badge() -> void:
	await _arrive()
	var intake := _prop("IntakeBoard") as SecurityIntake
	var badge := _prop("IntakeBadge")
	await _stand(-17.35, -11.1)
	var camera := _prop("IntakeCamera")
	await use(camera.get_node(^"Shutter") as Interactable, "the camera's timer")
	await wait_until(func() -> bool: return camera.get(&"waiting") == 0, 12.0, "the photograph")
	await _stand(-17.6, -11.0)
	await use(camera.get_node(^"Take") as Interactable, "the photograph")
	equal(_held().id, &"photograph", "the photograph")
	Hands.of(game.player).discard()
	await _stand(-18.6, -8.6)
	var desk := _prop("IntakeFingers")
	await use(desk.get_node(^"Station") as PropStation, "the fingerprint desk")
	for finger: int in 10:
		await wait_until(func() -> bool: return not desk.get(&"_busy"), 3.0, "the roller")
		desk.call(&"roll", finger)
	await wait_until(func() -> bool: return &"fingers" in intake.done, 4.0, "ten fingers")
	equal((_again(desk) as Array).count(true), 10, "fingers kept")
	await _key(KEY_F)
	equal(_held().id, &"fingerprint_card", "the card")
	(desk.get_node(^"Station") as PropStation).leave()
	await get_tree().create_timer(1.0).timeout
	Hands.of(game.player).discard()
	# Half processed, and then wholly.
	for whole: bool in [false, true]:
		if whole:
			for step: StringName in SecurityIntake.STEPS:
				intake.finish(step)
		var at := badge.global_transform * Vector3(0.1, 0, 0.95)
		await _stand(at.x, at.z)
		await settle()
		await use(badge.get_node(^"Lever") as Interactable, "the lever")
		await wait_until(func() -> bool: return not (badge.get(&"_about") as Dictionary).is_empty(), 6.0, "the badge")
		badge.call(&"restore", _again(badge))
		await use(badge.get_node(^"Take") as Interactable, "the badge")
		equal(_held().id, &"security_badge", "the badge")
		equal(_held().data.badge.whole, whole, "fully processed")
		_held().on_use.call(game.player)
		equal(_held(), null, "the badge once pinned on")
	check(bool(Facts.value("security.badge").whole), "the badge is not worn")


func test_security_intake_lost_property() -> void:
	await _arrive()
	var hatch := _prop("IntakeHatch")
	await _stand(-17.0, 13.1)
	await use(hatch.get_node(^"Bell") as Interactable, "the bell")
	await wait_until(func() -> bool: return hatch.get(&"is_open"), 5.0, "the shutter")
	var shelf := hatch.get(&"things") as SecurityShelf
	for i: int in shelf.here.size():
		var thing := shelf.get_node("Thing%d" % i) as Interactable
		await _stand(thing.global_position.x, 13.15)
		await use(thing, thing.prompt)
		check(_held() != null, "nothing was taken")
		for turn: int in 3:
			if _held() != null and _held().on_use.is_valid():
				_held().on_use.call(game.player)
		equal(shelf.here[i], false, "it is still there")
		await settle()
		await use(thing, "putting it back")
		equal(shelf.here[i], true, "it was not put back")
	(shelf.get_node(^"Thing0") as Interactable).use(game.player)
	var saved: Variant = _again(hatch)
	shelf.fill()
	hatch.call(&"restore", saved)
	equal(shelf.here[0], false, "what was taken")
	var drawers := _prop("IntakeFiles1")
	await _stand(-13.0, -13.3)
	await use(drawers.find_child("Drawer1", true, false) as Interactable, "a drawer")
	equal((_again(drawers) as Array)[0], true, "an open drawer")
