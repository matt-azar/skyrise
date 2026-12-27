extends FinaleSuite
## The route of the finale: when it opens, what is locked, and what a save keeps.
## What each level asks for is in test_inferno, test_purgatorio and test_paradiso.


func test_finale_opens_when_everything_was_seen() -> void:
	await start_game()
	var stops := Building.stops()
	for level: int in Finale.levels():
		check(game.elevator.get_node_or_null("Panel/Stop%d" % level) != null and not _works(level), "the button for %d before anything was seen" % level)
	# One storey of each floor is enough.
	for stop: Dictionary in stops:
		if int(stop.level) != 12 and int(stop.get("storey", 0)) == 0:
			Facts.put("floor_entered:%d" % int(stop.level), 1, ["floor_entered"])
	check(not Finale.is_open(), "open before the last floor")
	await ride_to(12)
	await settle()
	check(Finale.is_open(), "not open after the last floor")
	check(not _works(Finale.FIRST), "the button for B10 works before the first visit")
	game.player.place(game.elevator.global_position + Vector3(0.2, 0.02, -0.1))
	await physics_frames(2)
	await use(game.elevator.get_node(^"Panel/QuestionButton") as Interactable, "the question mark")
	equal(game.elevator.destination, Finale.FIRST, "where the question mark goes")
	await wait_until(func() -> bool: return game.elevator.destination == 0, 60.0, "the ride to B10")
	equal(game.floors.level, Finale.FIRST, "level")
	for level: int in Finale.levels():
		equal(_works(level), level == Finale.FIRST, "whether the button for %d works after B10" % level)
	await end_finale()


func _works(level: int) -> bool:
	return ElevatorPanel.can_choose(Building.stop_at(level))


func test_finale_keeps_nothing_of_the_penthouse() -> void:
	equal(String(Building.stop_at(80).floor), "purgatorio_1", "what is on 80")
	check(Building.stops().all(func(stop: Dictionary) -> bool: return not stop.has("up") and stop.floor != "penthouse"), "a level of the finale, or the penthouse, among the stops")
	await start_game()
	# A save from before, made in the penthouse.
	Facts.put("floor_entered:80", 3, ["floor_entered"])
	Facts.put("floor_entered:81", 2, ["floor_entered"])
	Facts.put("floor_entered:12", 1, ["floor_entered"])
	Save.data["player"] = {"level": 80, "in_elevator": false, "at": [3.0, 0.0, 9.0], "yaw": 0.0, "pitch": 0.0}
	Save.data["floors"] = {"80": {"Clock": {"stopped": true}}, "12": {"Clock": {"stopped": true}}}
	(Save.data["moved"] as Array).erase("penthouse")
	Save.write()
	await start_game(false)
	equal(game.floors.level, 1, "the level after starting again")
	check(not Visited.has(80) and not Visited.has(81), "80 and 81 seem visited")
	check(Visited.has(12) and Save.section("floors").has("12") and not Save.section("floors").has("80"), "the wrong things are forgotten")
	await end_finale()


func test_finale_elevator_shuts_behind_the_player() -> void:
	await start_game()
	Facts.put(Finale.OPEN, true, ["finale"])
	await ride_to(Finale.FIRST)
	check(game.elevator.is_open(), "the doors on B10 are shut")
	game.player.place(game.elevator.global_position + Vector3(0, 0.03, 3.4), PI, 0.0)
	await wait_until(func() -> bool: return game.elevator.is_shut(), 10.0, "the doors to shut")
	game.elevator.call_to(Finale.FIRST)
	await physics_frames(120)
	check(game.elevator.is_shut(), "the doors opened again")
	await end_finale()


func parts(test: String) -> Array[String]:
	var result: Array[String] = []
	if test == "test_finale_gates_open_with_the_act":
		result.assign(["inferno", "purgatorio", "paradiso"])
	return result


## Walks through every gate, on and back. The acts have tests of their own.
func test_finale_gates_open_with_the_act(realm: String) -> void:
	var order := Finale.levels().filter(func(level: int) -> bool: return Finale.realm_of(level) == realm)
	await start_finale(order[0])
	for i: int in order.size() - 1:
		var gate := gate_to(order[i + 1])
		check(not gate.is_open(), "the way on from %d is open before its act" % order[i])
		check(finale().focus() != Vector3.INF, "nothing to turn to on %d" % order[i])
		finale().finish(order[i])
		check(gate.is_open(), "the way on from %d is shut after its act" % order[i])
		await walk_through(gate)
		await wait_until(func() -> bool: return game.player.is_on_floor(), 1.0, "the player to stand on %d" % order[i + 1]) # The ground there can be a step lower.
	await end_finale()


func test_finale_ascent_and_lobby() -> void:
	await start_finale(Finale.BOTTOM)
	check(not game.elevator.is_open(), "the elevator at the bottom is open before the act")
	finale().finish(Finale.BOTTOM)
	await wait_until(func() -> bool: return game.elevator.is_open(), 6.0, "the elevator at the bottom")
	game.player.place(game.elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	await physics_frames(2)
	_keep(Finale.SHORE)
	await use(game.elevator.get_node(^"Panel/Single/Stop80") as Interactable, "the only button")
	await wait_until(func() -> bool: return game.floors.level == Finale.SHORE and game.elevator.is_open(), 60.0, "the ride to 80")
	equal(Finale.marks(), 7, "marks on the hand")
	check(game.player.pace < 0.7, "the first terrace isn't heavy")
	for level: int in range(80, 87):
		finale().finish(level)
	equal(Finale.marks(), 0, "marks at the top")
	check(game.player.pace > 1.0, "the player isn't light at the top")
	await go_to(Finale.LAST)
	finale().finish(Finale.LAST)
	finale().end()
	await wait_until(func() -> bool: return game.elevator.is_open(), 6.0, "the elevator at the top")
	await ride_to(1)
	equal(game.player.pace, 1.0, "walking after the finale")
	equal(game.player.hop, 0.0, "jumping after the finale")
	for level: int in Finale.levels():
		equal(_works(level), level in [Finale.FIRST, Finale.SHORE, Finale.MOON], "whether the button for %d works afterward" % level)
	await end_finale()


func test_finale_is_saved() -> void:
	await start_finale(-12)
	finale().finish(-12)
	Finale.give_up("arcade")
	game.store()
	await start_game(false)
	equal(game.floors.level, -12, "the level after starting again")
	check(Finale.act_is_done(-12) and Finale.is_open(), "what was done is forgotten")
	equal(Finale.given_up(), "arcade", "the floor given up")
	check(not game.elevator.visible, "an elevator on a level without one")
	await end_finale()


func _lamp() -> FinaleLamp:
	return finale()._lamp


## The lamp is put down with Q and picked up again, and nobody can leave it behind for good.
func test_finale_lamp_is_put_down() -> void:
	await start_finale(-12)
	var player := game.player
	check(not _lamp().is_down(), "the lamp isn't in the hand at first")
	player.pitch = -0.4
	await physics_frames(3)
	await press(&"extra")
	check(_lamp().is_down(), "Q doesn't put the lamp down")
	check(player.station == null, "putting it down began something else")
	await physics_frames(40)
	var off := _lamp().global_position - player.global_position
	check(absf(off.y - FinaleLamp.FOOT) < 0.5, "the lamp stands %.2f m from the player's feet" % off.y)
	check(Vector2(off.x, off.z).length() < 1.2, "the lamp is out of reach")
	await look_at_point(_lamp().global_position)
	equal(player.target, _lamp().get_node(^"PickUp"), "what can be picked up")
	await use(player.target, "the lamp")
	await physics_frames(3)
	check(not _lamp().is_down(), "the lamp isn't in the hand again")
	# What the hands carry goes first.
	var ice := Held.new()
	ice.title = "Ice"
	Hands.of(player).take(ice)
	await press(&"extra")
	check(Hands.of(player).item == null and not _lamp().is_down(), "Q put down the lamp before what was carried")
	# Doing the act far from it, or going on, brings it back.
	await press(&"extra")
	check(_lamp().is_down(), "the lamp can't be put down again")
	await go_to(-13)
	check(is_instance_valid(_lamp()) and not _lamp().is_down(), "the lamp stayed on the level before")
	await go_to(81)
	await press(&"extra")
	check(not _lamp().is_down(), "on 81 Q is for the eyes")
	await end_finale()
