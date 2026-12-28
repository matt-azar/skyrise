extends FinaleSuite
## The new Inferno's first and last level: the lobby of B10 and the same one frozen on B18.


func _start(level: int, with_lamp: bool) -> void:
	Building.with_next = true
	await start_game()
	for stop: Dictionary in Building.stops():
		Facts.put("floor_entered:%d" % int(stop.level), 1, ["floor_entered"])
	Facts.put(Finale.OPEN, true, ["finale"])
	if with_lamp:
		Facts.put(Finale.LAMP, true, ["finale"])
	for before: int in Finale.levels():
		if before == level:
			break
		Facts.put("finale:act:%d" % before, true, ["finale"])
	await go_to(level)


func _end() -> void:
	await end_finale()
	Building.with_next = false


## Walks straight to places on the plan, one after another.
func _walk_by(places: Array[Vector2], what: String) -> void:
	var player := game.player
	var y := player.global_position.y
	for place: Vector2 in places:
		Input.action_press(&"forward")
		var left := 14 * Engine.physics_ticks_per_second
		while Vector2(player.global_position.x, player.global_position.z).distance_to(place) > 0.35:
			var way := place - Vector2(player.global_position.x, player.global_position.z)
			player.yaw = atan2(-way.x, -way.y)
			await get_tree().physics_frame
			left -= 1
			if left <= 0:
				Input.action_release(&"forward")
				check(false, "%s: stuck at %s on the way to %s" % [what, player.global_position, place])
				return
	Input.action_release(&"forward")
	check(absf(player.global_position.y - y) < 0.3, "%s: the floor isn't level" % what)


func _stand(level: int, x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(level) + 0.05, z), 0.0, 0.0)
	await physics_frames(5)


func _named(id: String) -> Node3D:
	var found := game.floors.floor_root.find_child(id.to_pascal_case(), true, false) as Node3D
	check(found != null, "no prop called " + id)
	return found


func test_the_lamp_waits_on_the_desk() -> void:
	await _start(-10, false)
	var lamp := _named("b10_lamp")
	check(lamp.call(&"is_waiting"), "no lamp on the desk")
	await _stand(-10, -4.6, 4.6)
	await use(lamp.find_child("Take", true, false) as Interactable, "the lamp")
	await physics_frames(5)
	check(Facts.has(Finale.LAMP), "the lamp wasn't taken")
	check(not lamp.call(&"is_waiting"), "the lamp is still on the desk")
	await _end()


func test_limbo_is_open_all_round() -> void:
	await _start(-10, true)
	check(not _named("b10_lamp").call(&"is_waiting"), "there are two lamps")
	await _stand(-10, 0.0, 4.4)
	await _walk_by([Vector2(-9.6, 5.0), Vector2(-9.6, 25.2), Vector2(9.6, 25.2), Vector2(9.6, 5.0), Vector2(0, 4.4)], "round the shaft of B10")
	await _stand(-10, -10.4, 3.0)
	await _walk_by([Vector2(-10.6, -.8)], "into the music")
	await _stand(-10, 10.4, 3.4)
	await _walk_by([Vector2(10.6, -2.6)], "into the library")
	var seats := 0
	var chair := _named("b10_seat_1_a")
	for node: Node in chair.find_children("*", "Interactable", true, false):
		if node is Seat:
			seats += 1
			(node as Seat).use(game.player)
			await physics_frames(40)
			check(game.player.seat == node, "the armchair can't be sat on")
			game.player.stand()
	check(seats > 0, "the armchair has no seat")
	await _end()


func test_treachery_is_open_all_round() -> void:
	await _start(-18, true)
	await _stand(-18, 8.2, 21.6)
	await _walk_by([Vector2(9.8, 25.4), Vector2(0.6, 25.0), Vector2(0.6, 21.5)], "before the giant")
	await _stand(-18, 9.8, 23.0)
	await _walk_by([Vector2(10.6, 5.0), Vector2(0, 4.4), Vector2(-10.6, 5.0), Vector2(-10.6, 26.8), Vector2(-7.9, 27.4), Vector2(-1.2, 26.4), Vector2(0.6, 25.0)], "round the giant")
	check(game.elevator.is_open(), "the elevator has shut")
	await _stand(-18, 0.0, 4.4)
	await _walk_by([Vector2(0, 0.1)], "into the elevator")
	await _end()
