extends TestSuite
## The Eye and the print room, inside the security floor's tower.


# At real speed: the stills are unpacked in the background.
func test_security_eye_shows_any_camera() -> void:
	await _go(Vector3(0, 8.02, -2.4))
	var net := SecurityNet.of(game)
	var watch := _prop("EyeDesk").get_node(^"Station") as SecurityWatch
	await wait_until(func() -> bool: return net.is_loaded, 90.0, "the stills")
	await use(watch, "the watch desk")
	check(watch.player != null, "nobody is at the desk")
	var lobby := net.index_of("lobby/hall")
	watch.show_camera(lobby)
	check(watch.picture.has_signal_now(), "the lobby has no picture")
	check(not net.is_live(lobby), "the lobby is not a live picture")
	watch.step(-1)
	equal(watch.chosen, posmod(lobby - 1, net.cameras.size()), "the camera before")
	watch.show_camera(net.cameras.size() - 1)
	check(net.is_live(watch.chosen) and watch.picture.has_signal_now(), "the elevator's camera is not live")
	watch.show_camera(lobby)
	watch.print_picture()
	check(Hands.has(game, "security_printout"), "no print")
	watch.leave()


# At real speed: the stills are unpacked in the background.
func test_security_print_is_pinned_and_kept() -> void:
	await _go(Vector3(0, 4.02, -2.8))
	var net := SecurityNet.of(game)
	await wait_until(func() -> bool: return net.is_loaded, 90.0, "the stills")
	var hands := Hands.of(game.player)
	hands.discard()
	hands.take(SecurityPrintout.from_data(SecurityPrintout.of_camera(net, net.index_of("lobby/hall"))))
	var cork := _prop("EyeCork")
	cork.call(&"_use", game.player)
	check(hands.item == null, "the print is still in hand")
	var state: Dictionary = cork.call(&"capture")
	equal((state.pins as Array).size(), 1, "prints on the board")
	cork.call(&"_use", game.player)
	check(Hands.has(game, "security_printout"), "the print didn't come down")
	hands.discard()
	cork.call(&"restore", JSON.parse_string(JSON.stringify(state)))
	equal((cork.call(&"capture").pins as Array).size(), 1, "prints after a save")


func test_security_switches_darken_a_tier() -> void:
	await _go(Vector3(0, 8.02, -2.4))
	var net := SecurityNet.of(game)
	await use(_prop("EyeSwitches").get_node(^"Tier2") as Interactable, "the second switch")
	check(not net.tiers_on[1], "the second tier is still on")
	await use(_prop("EyeSwitches").get_node(^"Tier2") as Interactable, "the second switch")
	check(net.tiers_on[1], "the second tier is still off")


func _go(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(49)
	game.elevator.place_at(49)
	game.player.place(game.floors.floor_root.global_transform * at)
	await settle()


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop
