extends FinaleSuite
## The Empyrean and the end of the game, done the way a player does it.


func _return() -> D95Return:
	return act() as D95Return


func _city() -> City:
	return game.get_node(^"City") as City


## From the gate to the point, and into it.
func _touch_the_point() -> void:
	game.player.place(_return().to_global(Vector3(0, 0.05, 92)), 0.0, 0.0) # Where the gate puts them.
	await physics_frames(3)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return _return().touched >= 0.0, 30.0, "walking into the point")
	Input.action_release(&"forward")


## Time passes. Nothing the player does would make it quicker.
func _skip_to_rose() -> void:
	_return().touched = D95Return.ROSE_AT + 1.0
	await physics_frames(5)


func _sit() -> void:
	game.player.place(_return().to_global(D95Window.SEAT + Vector3(0, -0.4, 1.7)), 0.0, -0.45)
	await physics_frames(3)
	await use(_return().room.seat, "the empty seat")
	check(game.player.seat != null, "the player isn't sitting")


func test_paradiso_return() -> void:
	await start_finale(95)
	Finale.give_up("arcade")
	var place := _return()
	check(place != null, "no act")
	check(game.player.is_on_floor(), "the player isn't standing")
	check(not _city().visible, "the city is there too early")
	check(not game.elevator.is_open(), "the elevator is open too early")
	check(not place.room.visible, "the window is there too early")
	check(finale().focus().distance_to(place.to_global(D95Rose.TOUCH)) < 0.1, "the place doesn't lean to the point")
	await _touch_the_point()
	await _skip_to_rose()
	check(place.room.seat.enabled, "the seat can't be taken")
	await _sit()
	# Standing up early only turns it back.
	await wait_until(func() -> bool: return place.seated > 1.5, 5.0, "the vision to begin")
	game.player.stand()
	await wait_until(func() -> bool: return place.seated == 0.0, 5.0, "the vision to go back")
	await _sit()
	place.seated = D95Return.WINDOW_AT - 0.3
	await wait_until(func() -> bool: return place.room.visible, 3.0, "the window")
	await get_tree().process_frame
	await get_tree().process_frame
	check(_city().visible, "no city behind the window")
	equal(_city().woken, 0.0, "windows that are lit too early")
	for id: String in FinaleTower.route():
		check(not place.room.tower.is_lit(id), "%s is lit too early" % id)
	check(not Finale.act_is_done(95), "the act is done too early")
	place.seated = D95Return.LAST_LIGHT_AT - 0.2
	await physics_frames(30)
	check(place.room.tower.is_lit("arcade"), "the dark window doesn't come back")
	for id: String in FinaleTower.route():
		check(id == "arcade" or not place.room.tower.is_lit(id), "%s is lit beside the last window" % id)
	equal(_city().woken, 0.0, "the city's windows beside the last one")
	place.seated = D95Return.CITY_AT - 0.1
	await physics_frames(20)
	place.seated = D95Return.CITY_AT + 9.0
	await physics_frames(5)
	check(_city().woken > 100.0 and _city().woken < City.EDGE, "the city's windows don't come on one after another")
	place.seated = D95Return.END_AT - 0.2
	await wait_until(func() -> bool: return Finale.is_done(), 3.0, "the end")
	check(Finale.act_is_done(95), "the act isn't done")
	await wait_until(func() -> bool: return game.elevator.is_open(), 6.0, "the elevator to the lobby")
	await wait_until(func() -> bool: return _city().woken == City.EDGE, 12.0, "the whole city")
	await wait_until(func() -> bool: return FinaleTower.route().all(place.room.tower.is_lit), 14.0, "all windows of the small building")
	# The player stands up in front of the window and can walk to the elevator.
	await walk(0.6, &"left")
	check(game.player.seat == null, "the player can't stand up")
	check(game.player.is_on_floor(), "the player isn't standing at the window")
	game.player.place(place.to_global(Vector3(-2.2, 0.12, 6.4)), 0.0, 0.0)
	await physics_frames(700)
	check(game.elevator.is_open(), "the elevator doesn't stay open")
	await ride_to(1)
	check(_city().visible, "no city in the lobby")
	equal(_city().woken, City.EDGE, "the city's windows in the lobby")
	await end_finale()


func test_paradiso_return_with_nothing_given_up() -> void:
	await start_finale(95)
	equal(Finale.given_up(), "", "a floor given up")
	equal(D95Window.last_floor(), "paradiso_9", "the last window")
	_return().touch()
	await _skip_to_rose()
	await _sit()
	_return().seated = D95Return.LAST_LIGHT_AT - 0.2
	await physics_frames(30)
	check(_return().room.tower.is_lit("paradiso_9"), "the last window doesn't light")
	game.player.stand()
	await end_finale()


## Quitting halfway starts it again from the dark.
func test_paradiso_return_interrupted() -> void:
	await start_finale(95)
	_return().touch()
	await _skip_to_rose()
	await _sit()
	_return().seated = D95Return.CITY_AT + 5.0
	await physics_frames(5)
	game.player.stand()
	game.store()
	await start_game(false)
	equal(game.floors.level, 95, "the level after starting again")
	check(not Finale.is_done() and not Finale.act_is_done(95), "half an act counts")
	check(_return().touched < 0.0 and not _return().room.visible, "it doesn't start again")
	check(not _city().visible, "the city is there after starting again")
	equal(_city().woken, 0.0, "the city's windows after starting again")
	await physics_frames(10)
	check(game.player.is_on_floor(), "the player isn't standing after starting again")
	await end_finale()


func test_paradiso_city_stays_lit() -> void:
	await start_finale(95)
	finale().finish(95)
	finale().end()
	game.store()
	await start_game(false)
	check(_return().is_after, "the act isn't done after starting again")
	check(_return().room.visible, "no window after starting again")
	equal(_city().woken, City.EDGE, "the city's windows after starting again")
	# Back to 94, where nothing of the city may be seen, and up again.
	await go_to(94)
	check(not _city().visible, "the city is seen from 94")
	await go_to(95)
	check(_return().is_after, "the rose isn't there for who comes back")
	game.player.place(_return().to_global(Vector3(-1.9, 0.12, 6.2)), PI, 0.0)
	await physics_frames(3)
	await get_tree().process_frame
	check(_city().visible, "no city in the window for who comes back")
	await end_finale()


func test_paradiso_window_things() -> void:
	await start_finale(95)
	finale().finish(95)
	finale().end()
	await go_to(94)
	await go_to(95)
	var room := _return().room
	check(not room.is_open, "the window is open")
	room.open_window(true)
	check(room.is_open, "the window doesn't open")
	check(room.hear() > -12.0, "the city isn't louder with the window open")
	# Nobody falls off the light.
	game.player.place(_return().to_global(Vector3(0, -9, 50)))
	await wait_until(func() -> bool: return _return().player_at().y > -0.5 and game.player.is_on_floor(), 5.0, "to be put back")
	await end_finale()
