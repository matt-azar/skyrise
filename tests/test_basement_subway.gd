extends TestSuite
## The abandoned subway: its train, signals and clocks, and everything left behind.

const FLOOR := -7


func clean_up() -> void:
	Engine.time_scale = 1.0
	await super()


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(FLOOR)
	game.elevator.place_at(FLOOR)
	await physics_frames(4)


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id.to_pascal_case()) as Node3D
	check(found != null, "no prop called " + id)
	return found


## The floor's own coordinates in the world.
func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, Building.elevation(FLOOR) + y, z)


func _find(prop: Node, prompt: String, number := 0) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(prompt):
			if number == 0:
				return thing as Interactable
			number -= 1
	check(false, "nothing to \"%s\" on %s" % [prompt, prop.name])
	return null


## Stands in front of a prop, at a place given from its origin, and uses part of it.
func _act(prop: Node3D, prompt: String, from: Vector3, number := 0) -> Interactable:
	var thing := _find(prop, prompt, number)
	if thing != null:
		game.player.place(prop.to_global(from) + Vector3.UP * 0.02)
		await physics_frames(3)
		await use(thing, prompt)
	return thing


func _leave(station: Interactable) -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return (station as ActivityStation).player == null, 5.0, "leaving " + station.name)
	await _wait(Player.STATION_SECONDS + 0.1) # Until the eyes are back.


func _key(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait(length: float) -> void:
	await get_tree().create_timer(length).timeout


func _load_again() -> void:
	game.store()
	await start_game(false)
	await physics_frames(4)


# The train

func test_basement_subway_track_matches_the_line() -> void:
	await _enter()
	for id: StringName in SubwayLine.STOPS:
		var point := SubwayLine.point(SubwayLine.STOPS[id])
		var query := PhysicsRayQueryParameters3D.create(_at(point.x, 1.0, point.z - 1.9), _at(point.x, -5.0, point.z - 1.9))
		var hit := game.player.get_world_3d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and absf(hit.position.y - _at(0, -3, 0).y) < 0.05, "no platform beside " + id)


func test_basement_subway_ride_to_the_end_and_back() -> void:
	await _enter()
	var train := SubwayTrain.current
	var player := game.player
	check(train.doors_open, "the doors are open")
	# On foot, through the door.
	player.place(_at(train.s - 50.0, -3, 21.8), PI)
	await physics_frames(4)
	_key(&"forward", true)
	await wait_until(func() -> bool: return player.global_position.z > 23.9, 6.0, "stepping aboard")
	_key(&"forward", false)
	await physics_frames(10)
	check(train.holds(player.global_position), "the player is in the car")
	player.place(train.to_global(Vector3(-2.3, 1.12, 0.1)))
	await physics_frames(3)
	await use(_find(train, "Pull the bell cord"), "the cord")
	Engine.time_scale = 3.0
	await wait_until(func() -> bool: return train.speed > 6.0, 20.0, "speed")
	check(not train.doors_open, "the doors are shut")
	var fastest := 0.0
	var passed := [false]
	var out := [0]
	var deadline := Time.get_ticks_msec() + 60000
	while train.is_moving() and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
		fastest = maxf(fastest, train.speed)
		if absf(train.s - SubwayLine.STOPS[SubwayLine.GHOST]) < 5.0 and train.speed > 4.0:
			passed[0] = true
		if not train.holds(player.global_position):
			out[0] += 1
	Engine.time_scale = 1.0
	equal(out[0], 0, "frames outside the car")
	check(passed[0], "it went by Tallow Street")
	check(fastest <= SubwayTrain.TOP_SPEED + 0.01, "too fast")
	equal(train.stop_here(), SubwayLine.FAR, "where it stopped")
	await wait_until(func() -> bool: return train._door >= 1.0, 5.0, "the doors")
	# Off again on foot, and back by the button.
	player.place(train.to_global(Vector3(0, 1.12, -0.6)), 0.0)
	await physics_frames(3)
	_key(&"forward", true)
	await wait_until(func() -> bool: return player.global_position.z < SubwayLine.point(325.0).z - 2.0, 6.0, "stepping off")
	_key(&"forward", false)
	await physics_frames(5)
	check(absf(player.global_position.y - _at(0, -3, 0).y) < 0.06, "not on the platform")
	train.send(SubwayLine.HOME)
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return train.s < 200.0, 60.0, "the car leaving")
	check(train.call_to(SubwayLine.FAR), "calling it back")
	await wait_until(func() -> bool: return train.stop_here() == SubwayLine.FAR and train.mode == SubwayTrain.Mode.PARKED, 60.0, "its return")


func test_basement_subway_call_button() -> void:
	await _enter()
	var train := SubwayTrain.current
	train.s = 90.0
	train._place(false)
	await _act(_prop("call_home"), "Call the train", Vector3(0, -1.45, 0.8))
	equal(train.target, SubwayLine.HOME, "where it goes")
	Engine.time_scale = 3.0
	await wait_until(func() -> bool: return train.mode == SubwayTrain.Mode.PARKED, 40.0, "the train")
	equal(train.stop_here(), SubwayLine.HOME, "where it is")


func test_basement_subway_stops_for_a_person() -> void:
	await _enter()
	var train := SubwayTrain.current
	var player := game.player
	player.place(_at(56, -4.08, 24.45))
	train.send(SubwayLine.FAR)
	Engine.time_scale = 2.0
	await wait_until(func() -> bool: return train.speed > 2.0, 20.0, "it to start")
	await wait_until(func() -> bool: return not train.is_moving(), 30.0, "it to stop")
	equal(train.held_by, "person", "why it stopped")
	check(train.s + 7.8 < 105.0, "too close")
	player.place(_at(56, -4.08, 28.4))
	await wait_until(func() -> bool: return train.speed > 2.0, 20.0, "it to go on")


func test_basement_subway_drive_from_the_cab() -> void:
	await _enter()
	var train := SubwayTrain.current
	var cab := train.find_child("CabEast", true, false) as PropStation
	game.player.place(train.to_global(Vector3(6.6, 1.12, 0.3)))
	await physics_frames(3)
	await use(cab, "the cab")
	equal(train.mode, SubwayTrain.Mode.DRIVEN, "mode")
	for i: int in 3:
		await press(&"forward")
	equal(train.notch, 3, "notch")
	Engine.time_scale = 2.0
	await wait_until(func() -> bool: return train.speed > 5.0, 20.0, "speed")
	check(train.holds(game.player.global_position), "the driver is in the car")
	await press(&"extra")
	_key(&"fire", true)
	await wait_until(func() -> bool: return not train.is_moving(), 20.0, "the brakes")
	_key(&"fire", false)
	Engine.time_scale = 1.0
	await press(&"left")
	check(train.doors_open, "the doors")
	await _leave(cab)
	check(train.holds(game.player.global_position), "the driver is still in the car")
	# Leaving the cab at speed: it stops by itself.
	await use(cab, "the cab again")
	for i: int in 3:
		await press(&"forward")
	await wait_until(func() -> bool: return train.speed > 3.0, 20.0, "speed")
	await _leave(cab)
	await wait_until(func() -> bool: return train.mode == SubwayTrain.Mode.PARKED and train._door >= 1.0, 20.0, "it to stop")


func test_basement_subway_red_signal_trips_the_driver() -> void:
	await _enter()
	var train := SubwayTrain.current
	SubwaySignals.current.move(0)
	var cab := train.find_child("CabEast", true, false) as PropStation
	game.player.place(train.to_global(Vector3(6.6, 1.12, 0.3)))
	await physics_frames(3)
	await use(cab, "the cab")
	for i: int in 3:
		await press(&"forward")
	Engine.time_scale = 2.0
	await wait_until(func() -> bool: return train.speed > 2.0, 20.0, "speed")
	await wait_until(func() -> bool: return not train.is_moving(), 20.0, "the trip")
	check(train.s + 7.8 > 80.0 and train.s + 7.8 < 94.0, "stopped at %s" % train.s)
	await press(&"forward")
	await wait_until(func() -> bool: return train.speed > 1.0, 20.0, "going on after stopping")


func test_basement_subway_red_signal_never_strands_it() -> void:
	await _enter()
	var train := SubwayTrain.current
	SubwaySignals.current.move(0)
	train.send(SubwayLine.FAR)
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return train.held_by == "signal" and absf(train.speed) < 0.05, 40.0, "waiting at red")
	await wait_until(func() -> bool: return train.s > 95.0, 40.0, "the levers to set themselves")


func test_basement_subway_saved_between_stations() -> void:
	await _enter()
	var train := SubwayTrain.current
	train.s = 170.0
	train.doors_open = true
	train._place(false)
	game.player.place(train.to_global(Vector3(1.5, 1.12, 0)))
	await physics_frames(5)
	await _load_again()
	train = SubwayTrain.current
	check(absf(train.s - 170.0) < 0.1, "the car is at %s" % train.s)
	check(train.holds(game.player.global_position), "the player is at %s" % game.player.global_position)
	check(train.doors_open, "the doors are open")
	await physics_frames(30)
	check(train.holds(game.player.global_position), "the player fell out")


func test_basement_subway_power_cut_on_the_way() -> void:
	await _enter()
	var train := SubwayTrain.current
	game.player.place(train.to_global(Vector3(1.5, 1.12, 0)))
	await physics_frames(3)
	train.send(SubwayLine.FAR)
	Engine.time_scale = 3.0
	await wait_until(func() -> bool: return train.s > 125.0, 40.0, "the bend")
	Basement.of(train).set_power(false)
	await wait_until(func() -> bool: return train.mode == SubwayTrain.Mode.PARKED and train.doors_open, 20.0, "stopping without current")
	check(not train._lights[0].visible, "lights without current")
	Basement.of(train).set_power(true)
	check(train._lights[0].visible, "lights again")


func test_basement_subway_roll_sign() -> void:
	await _enter()
	var train := SubwayTrain.current
	var seen: Array[String] = []
	train.sign_changed.connect(func(shown: String) -> void: seen.append(shown))
	game.player.place(train.to_global(Vector3(5.9, 1.12, -0.4)))
	await physics_frames(3)
	await use(_find(train, "Turn the destination roll"), "the roll")
	await _wait(0.8)
	equal(seen, ["NOT IN SERVICE"], "the next name")
	train.roll_on()
	await _wait(0.8)
	train.roll_on()
	await _wait(1.4)
	equal(seen.slice(-2), [SubwayTrain.UNLISTED, "LARKSPUR PLACE"], "past the end")


func test_basement_subway_handcar() -> void:
	await _enter()
	var car := _prop("handcar") as SubwayHandcar
	var start := car.position.x
	game.player.place(_at(start, -3, 29.9))
	await physics_frames(3)
	var station := _find(car, "Ride the handcar")
	await use(station, "the handcar")
	await _wait(0.8)
	for i: int in 8:
		await press(&"fire")
		await _wait(0.2)
	check(car.position.x > start + 1.0, "it moved %s" % (car.position.x - start))
	await _wait(0.5)
	check(absf(game.player.global_position.x - car.global_position.x) < 1.5, "the player rides along")
	await _leave(station)
	await physics_frames(20)
	check(absf(game.player.global_position.y - _at(0, -3, 0).y) < 0.1, "off at %s" % game.player.global_position)
	var there := car.position.x
	await _load_again()
	check(absf(_prop("handcar").position.x - there) < 1.5, "where it was left")


func test_basement_subway_climb_out_everywhere() -> void:
	await _enter()
	var count := 0
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(node.name).begins_with("Rungs"):
			continue
		count += 1
		var rungs := node as Node3D
		await _act(rungs, "Climb up", Vector3(0, 0, 0.6))
		await physics_frames(6)
		check(absf(game.player.global_position.y - _at(0, -3, 0).y) < 0.12, "%s leads to %s" % [node.name, game.player.global_position])
	check(count > 14, "only %d" % count)


# Signals, clocks and messages

func test_basement_subway_levers_hold_each_other() -> void:
	await _enter()
	var signals := _prop("signals") as SubwaySignals
	check(not signals.move(1), "the crossover is locked")
	check(not signals.move(2), "the lock is held by the signals")
	for lever: int in [3, 6, 2, 1]:
		check(signals.move(lever), "lever %d" % (lever + 1))
	check(not signals.move(3), "no green over a set crossover")
	var station := await _act(signals, "Work the levers", Vector3(0, 0, 1.2))
	await press(&"right")
	equal(signals.chosen, 1, "the chosen lever")
	await press(&"fire")
	check(not signals.pulled[1], "lever 2 went back")
	await _leave(station)
	await _load_again()
	signals = _prop("signals") as SubwaySignals
	check(not signals.pulled[3] and not signals.pulled[1], "levers after loading")


func test_basement_subway_ghost_lamps() -> void:
	await _enter()
	var signals := _prop("signals") as SubwaySignals
	var keeper := _prop("keeper") as SubwayKeeper
	await physics_frames(2)
	signals.move(7)
	check(keeper._ghost[0].visible, "lever 8 lights Tallow Street")
	signals.move(7)
	check(not keeper._ghost[0].visible, "and puts it out")


func test_basement_subway_wind_the_clock() -> void:
	await _enter()
	var station := await _act(_prop("regulator"), "Wind the clock", Vector3(0, 0, 1.0))
	for i: int in SubwayClock.TURNS:
		await press(&"fire")
	check(SubwayClock.wound, "it goes")
	await _leave(station)
	await _load_again()
	check(SubwayClock.wound, "it goes after loading")


func test_basement_subway_ticket() -> void:
	await _enter()
	await _act(_prop("booth"), "Buy a ticket", Vector3(0, 0, 1.6))
	await wait_until(func() -> bool: return Hands.has(game.player, "subway_ticket"), 5.0, "a ticket")
	await _act(_prop("chopper_a"), "Chop", Vector3(0, 0, 0.9))
	check(not Hands.has(game.player, "subway_ticket"), "the ticket is gone")
	equal(_prop("chopper_a").get("eaten"), 417, "tickets eaten")


func test_basement_subway_telegraph() -> void:
	await _enter()
	var telegraph := _prop("telegraph")
	var station := await _act(telegraph, "Use the telegraph key", Vector3(0, 0, 1.1))
	await _wait(0.6)
	for i: int in 3: # S
		_key(&"fire", true)
		await _wait(0.06)
		_key(&"fire", false)
		await _wait(0.1)
	await wait_until(func() -> bool: return "S" in String(telegraph.get("tape")), 4.0, "the letter")
	await wait_until(func() -> bool: return "EIVED" in String(telegraph.get("tape")), 12.0, "an answer")
	await _leave(station)


func test_basement_subway_telephones() -> void:
	await _enter()
	var train := SubwayTrain.current
	train.s = 100.0
	train._place(false)
	var station := await _act(_prop("platform_phone"), "Use the telephone", Vector3(0, -1.65, 0.9))
	await wait_until(func() -> bool: return "Dispatcher" in Captions.showing(game.player), 5.0, "an answer")
	var event := InputEventKey.new()
	event.keycode = KEY_2
	event.physical_keycode = KEY_2
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	equal(train.target, SubwayLine.HOME, "the train was sent")
	await _leave(station)
	for id: String in ["dispatch_phone", "tower_phone", "waiting_phone", "ghost_phone", "end_phone"]:
		var phone := _prop(id)
		var drop := 1.65 if id in ["ghost_phone", "end_phone"] else 1.6
		var other := await _act(phone, "Use the telephone", Vector3(0, -drop, 0.9))
		check((other as PropStation).in_use(), id + " in use")
		await _leave(other)


func test_basement_subway_boards() -> void:
	await _enter()
	var board := _prop("departures")
	await _act(board, "Turn the board", Vector3(1.2, -1.75, 1.0))
	check(int(board.get("first")) != 0, "the next page")


# What was left behind

func test_basement_subway_five_gloves() -> void:
	await _enter()
	var rack := _prop("glove_rack")
	for id: String in ["glove_brown", "glove_wool", "glove_driver", "glove_child", "glove_white"]:
		_find(_prop(id), "Pick up").use(game.player)
		check(Hands.has(game.player, "subway_glove"), id)
		_find(rack, "Hang up").use(game.player)
	equal((rack.get("home") as Array).size(), 5, "gloves at home")
	await _load_again()
	equal((_prop("glove_rack").get("home") as Array).size(), 5, "after loading")


func test_basement_subway_mosaic() -> void:
	await _enter()
	_find(_prop("tile"), "Pick up").use(game.player)
	var mosaic := _prop("mosaic")
	await _act(mosaic, "", Vector3(0.0, -2.1, 1.1))
	check(bool(mosaic.get("mended")), "the tile fits")
	await _load_again()
	check(bool(_prop("mosaic").get("mended")), "after loading")


func test_basement_subway_machines() -> void:
	await _enter()
	var scale := await _act(_prop("scale"), "Step on", Vector3(0, 0, 0.95))
	await wait_until(func() -> bool: return "pounds" in Captions.showing(game.player), 5.0, "a weight")
	await _leave(scale)
	await _act(_prop("sweets"), "Push for", Vector3(0, 0, 0.9))
	await wait_until(func() -> bool: return Hands.has(game.player, "subway_sweet"), 5.0, "something sweet")
	var shoes := await _act(_prop("shoeshine"), "Shine", Vector3(0, 0, 1.6))
	for i: int in 3:
		await press(&"fire")
	await _leave(shoes)
	var pictures := await _act(_prop("mutoscope"), "Look into", Vector3(0, 0, 0.95))
	_key(&"fire", true)
	await wait_until(func() -> bool: return bool(_prop("mutoscope").get("_ended")), 8.0, "the last card")
	_key(&"fire", false)
	await _leave(pictures)
	await _act(_prop("urn"), "Pour", Vector3(0, 0, 0.9))
	await wait_until(func() -> bool: return Hands.has(game.player, "subway_coffee"), 5.0, "coffee")


func test_basement_subway_workshop() -> void:
	await _enter()
	var car := _prop("dead_car")
	for i: int in 8:
		_find(car, "Tap", i).use(game.player)
	equal((car.get("tapped") as Array).size(), 8, "wheels")
	var hoist := _prop("hoist")
	await _act(hoist, "Haul", Vector3(0.9, 0, 1.4))
	check(bool(hoist.get("up")), "the wheels go up")
	_find(_prop("lantern_0"), "Take").use(game.player)
	check(Hands.has(game.player, "subway_lantern"), "a lantern")
	await _load_again()
	equal((_prop("dead_car").get("tapped") as Array).size(), 8, "wheels after loading")
	check(bool(_prop("hoist").get("up")), "hoist after loading")


func test_basement_subway_barber_and_carriage() -> void:
	await _enter()
	await _act(_prop("barber_chair_a"), "Pump", Vector3(1.1, 0, 0.3))
	await _wait(0.6)
	check(float(_prop("barber_chair_a").get("raised")) > 0.0, "the chair goes up")
	for prompt: String in ["Strop", "Try the hair", "Take a towel"]:
		_find(_prop("barber_shelf_a"), prompt).use(game.player)
	await _wait(0.5)
	_find(_prop("brougham"), "Ring").use(game.player)
	_find(_prop("megaphone"), "Call").use(game.player)
	await _act(_prop("toilet_0"), "Pull the chain", Vector3(0, 0, 1.0))
	await _wait(1.0)
	var seat := _prop("brougham").find_children("*", "Seat", true, false)[0] as Seat
	seat.use(game.player)
	await _wait(0.8)
	check(game.player.seat == seat, "sitting in the carriage")
	game.player.stand()


func test_basement_subway_saved_on_a_platform() -> void:
	await _enter()
	game.player.place(_at(-20, -2.98, 20))
	await physics_frames(4)
	await _load_again()
	check(game.player.global_position.distance_to(_at(-20, -3, 20)) < 0.3, "the player is at %s" % game.player.global_position)
