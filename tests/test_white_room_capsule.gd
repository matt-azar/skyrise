extends TestSuite
## The capsule in the white room and its suit, used the way a visitor would.

const HERE := "Generated/Props/"


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(21)
	game.elevator.place_at(21)
	await _stand(Vector3(3.4, 0, 9.6))


func _stand(at: Vector3) -> void:
	game.player.place(Vector3(at.x, Building.elevation(21) + 0.03, at.z))
	await physics_frames(5)


func _thing(path: String) -> Node:
	return game.floors.floor_root.get_node(NodePath(HERE + path))


func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


## Uses a control from the seat, by looking at it.
func _press(capsule: WhiteRoomCapsule, control: StringName) -> void:
	var thing := capsule.panel.controls[control]
	var way := (thing.global_position - game.player.camera.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()
	equal(game.player.target, thing, "looking at " + control)
	await press(&"interact")


func test_white_room_capsule_ride_nowhere() -> void:
	await _enter()
	var capsule := _thing("Capsule") as WhiteRoomCapsule
	var door := capsule.to_global(Vector3(1.6, 0, 0))
	await _stand(Vector3(door.x, 0, door.z))
	await use(capsule._outside, "the hatch")
	check(capsule.hatch, "the hatch did not open")
	await wait_until(func() -> bool: return capsule._open > 0.99, 3.0, "the hatch to swing")
	await use(_find(capsule, "Climb in"), "the opening")
	equal(game.player.seat, capsule.seat, "sitting inside")
	await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(capsule.seat.eye()) < 0.02, 3.0, "sitting down")
	for control: StringName in capsule.panel.controls:
		await _press(capsule, control)
	check(capsule.flood and not capsule.cabin and not capsule.hatch, "lamps and hatch did not follow the panel")
	equal(capsule.asked, 1, "contacts asked for")
	capsule.tuned = WhiteRoomCapsule.TABLE - 1
	await _press(capsule, &"tune_up")
	await wait_until(func() -> bool: return capsule._table.playing, 2.0, "the table on the radio")
	var before := capsule.air
	await _press(capsule, &"air_down")
	check(capsule.air < before, "no air went out")
	var clock := capsule._clock()
	await wait_until(func() -> bool: return capsule._clock() != clock, 3.0, "the clock")
	check(not capsule.hatch, "the hatch should be shut")
	await get_tree().create_timer(0.6).timeout
	Input.action_press(&"back")
	await physics_frames(6)
	Input.action_release(&"back")
	equal(game.player.seat, null, "walking should get out of a shut capsule")
	await wait_until(func() -> bool: return capsule.hatch, 2.0, "the hatch to open behind them")


func test_white_room_capsule_song() -> void:
	await _enter()
	var capsule := _thing("Capsule") as WhiteRoomCapsule
	capsule.seat.use(game.player)
	await physics_frames(3)
	capsule.song.start(1.0)
	equal(capsule.song.band(), 4, "the whole band")
	capsule.battery = 0.25
	await wait_until(func() -> bool: return capsule.song.band() == 2, 4.0, "half the band to go home")
	capsule.battery = 0.001
	await wait_until(func() -> bool: return not capsule.song.playing, 4.0, "the song to end")
	capsule._on_used(&"wind")
	check(capsule.battery > 0.2, "winding does nothing")
	game.player.stand()
	await physics_frames(3)


func test_white_room_capsule_moves_unseen() -> void:
	await _enter()
	var capsule := _thing("Capsule") as WhiteRoomCapsule
	var copy := _thing("CapsuleCopy") as WhiteRoomCapsule
	check(capsule.here and not copy.here, "the capsule should begin in the suite")
	capsule.flood = true
	capsule._save()
	capsule.seat.use(game.player)
	await physics_frames(3)
	WhiteRoom.of(capsule).set_age(WhiteRoom.ABED)
	await get_tree().create_timer(1.0).timeout
	check(capsule.here, "it went with somebody inside")
	game.player.stand()
	await _stand(Vector3(3.4, 0, 8.6))
	await look_at_point(capsule.to_global(Vector3(0, 1.3, 0)))
	await get_tree().create_timer(1.0).timeout
	check(capsule.here, "it went while watched")
	await _stand(Vector3(0, 0, 3))
	await wait_until(func() -> bool: return not capsule.here and copy.here, 4.0, "the capsule to move to the stores")
	check(copy.flood, "the copy forgot the lamps")
	var suit := _thing("CapsuleSuitHung") as WhiteRoomSuit
	check(suit.here and not (_thing("CapsuleSuit") as WhiteRoomSuit).here, "the suit should hang in the wardrobe")


func test_white_room_capsule_suit() -> void:
	await _enter()
	var suit := _thing("CapsuleSuit") as WhiteRoomSuit
	var front := suit.to_global(Vector3(0, 0, 1.0))
	await _stand(Vector3(front.x, 0, front.z))
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	var effects := AudioServer.get_bus_effect_count(bus)
	for key: StringName in [Hands.USE, &"extra"]:
		await use(_find(suit, "Put on the helmet"), "the helmet")
		check(suit.helmet != null and AudioServer.get_bus_effect_count(bus) == effects + 1, "the helmet is not on")
		await press(key)
		await settle()
		check(suit.helmet == null and AudioServer.get_bus_effect_count(bus) == effects, "%s should take it off" % key)
	await use(_find(suit, "Try on the gloves"), "the gloves")
	check(Hands.has(suit, "white_room_gloves"), "no gloves on")
	await press(Hands.USE)
	await use(_find(suit, "Put the gloves back"), "the empty sleeves")
	check(not Hands.has(suit, "white_room_gloves"), "gloves still on")
	await use(_find(suit, "Stand the boot up"), "the boot")
	await wait_until(func() -> bool: return suit.boot_up == false and suit.tries == 1, 5.0, "the boot to lie down again")
	suit._put_on(game.player)
	await physics_frames(2)
	await game.floors.load_floor(30)
	await settle()
	equal(AudioServer.get_bus_effect_count(bus), effects, "the helmet stayed on after leaving")
	check(game.find_children("*", "WhiteRoomHelmet", true, false).is_empty(), "the visor stayed")
