extends FinaleSuite
## The burning tombs: the player lies down in the dark one, and stands up at the head of a stair.


func test_inferno_burial() -> void:
	await start_finale(-15)
	var burial := act() as B15Burial
	check(burial != null, "no dark tomb")
	gate_to(-14).receive(game.player)
	await physics_frames(30)
	check(game.player.is_on_floor(), "the player isn't on the ledge")
	check(not gate_to(-16).is_open(), "the way on is open too early")
	# On foot from the gate, between the tombs.
	for place: Vector3 in [Vector3(0, 0, 27), Vector3(1.6, 0, 21), Vector3(0.6, 0, 14), Vector3(3.4, 0, 6.5), Vector3(2.6, 0, 0.5), Vector3(-1.2, 0, -4), Vector3(1.0, 0, -9.7)]:
		await _walk_to(burial, place, 9.0)
	var station := burial.get("_station") as B15Station
	_look_at(burial, B15Burial.TOMB + Vector3(0, 0.4, 1.7))
	await physics_frames(10)
	check(game.player.target == station, "the tomb can't be used from its steps")
	# Lie down, think again, and get up.
	station.use(game.player)
	await wait_until(func() -> bool: return burial.state == B15Burial.LYING, 12.0, "lying down")
	check(game.player.camera.global_position.y < burial.global_position.y + 0.6, "the player isn't lying low")
	station._station_input(_press(&"back"))
	check(game.player.station == null, "the player can't get up")
	await physics_frames(400)
	equal(burial.state, B15Burial.OPEN, "the tomb after getting up")
	equal(burial.lid, 0.0, "the lid moved without anybody there")
	# Again, and stay.
	station.use(game.player)
	await wait_until(func() -> bool: return burial.state == B15Burial.CLOSING, 20.0, "the lid to move")
	station._station_input(_press(&"back"))
	check(game.player.station == station, "the player got up through the lid")
	await wait_until(func() -> bool: return burial.state == B15Burial.DARK, 20.0, "the lid to close")
	equal(burial.lid, 1.0, "the lid")
	check(not gate_to(-16).is_open(), "the way on is open in the dark")
	await wait_until(func() -> bool: return burial.is_done(), 40.0, "the beams to sink")
	check(game.player.station == null, "the player is still held")
	await physics_frames(20)
	check(game.player.is_on_floor(), "the player doesn't stand on the stair")
	check(burial.player_at().y < -1.8 and burial.player_at().y > -3.4, "the player stands at %s" % burial.player_at())
	# Down, and all the way up and out.
	await _walk_to(burial, Vector3(1.0, 0, -30.0), 20.0)
	check(burial.player_at().y < -6.5, "the stair doesn't lead down")
	await wait_until(func() -> bool: return burial.lid == 0.0, 12.0, "the tomb to stand open")
	await _walk_to(burial, Vector3(1.0, 0, -8.6), 25.0)
	check(burial.player_at().y > -0.4, "the stair can't be climbed: %s" % burial.player_at())
	await _walk_to(burial, Vector3(1.0, 0, -30.0), 25.0)
	check(burial.player_at().y < -6.5, "the stair can't be walked down again")
	await walk_through(gate_to(-16))
	await end_finale()


func test_inferno_burial_brings_back_who_falls() -> void:
	await start_finale(-15)
	game.player.place(act().to_global(Vector3(20, -20, 3)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
	check(absf(act().player_at().y) < 1.0, "the player came down at %s" % act().player_at())
	# Whoever walks into the tomb can walk out of it.
	await _walk_to(act(), Vector3(1.0, 0, -9.0), 9.0)
	await _walk_to(act(), Vector3(1.0, 0, -13.0), 9.0)
	await _walk_to(act(), Vector3(1.0, 0, -9.0), 9.0)
	await end_finale()


func test_inferno_burial_stays_open() -> void:
	Building.with_finale = true
	await start_finale(-15)
	Facts.put("finale:act:-15", true, ["finale"])
	await go_to(-14)
	await go_to(-15)
	var burial := act() as B15Burial
	check(gate_to(-16).is_open(), "the way on is shut again")
	equal(burial.lid, 0.0, "the lid")
	game.player.place(burial.to_global(Vector3(1.0, 0.1, -9.0)))
	await _walk_to(burial, Vector3(1.0, 0, -30.0), 25.0)
	check(burial.player_at().y < -6.5, "the stair is shut again")
	# From below, the player comes in at the foot of it.
	await go_to(-16)
	await go_to(-15)
	check((act() as B15Burial).player_at().y < -6.5, "coming back from below ends somewhere else")
	await end_finale()


func test_inferno_burial_things_to_find() -> void:
	await start_finale(-15)
	var player := game.player
	var burial := act()
	var pushed := prop("pushed") as B15Pushed
	pushed.push()
	await wait_until(func() -> bool: return pushed.open == 0.0, 10.0, "the lid to shut the fire in")
	await physics_frames(30)
	pushed.push()
	await wait_until(func() -> bool: return pushed.open == 1.0, 10.0, "the lid to go back")
	var writing := prop("writing") as B15Writing
	player.place(burial.to_global(Vector3(-1.9, 0.1, -8.2)))
	await physics_frames(20)
	_look_at(burial, burial.to_local((writing.get("_handle") as Node3D).global_position))
	await physics_frames(10)
	check(player.target == writing.get("_handle"), "the writing can't be reached")
	player.target.use(player)
	await wait_until(func() -> bool: return writing.wiped == 1.0, 8.0, "the ash to be wiped off")
	# Farinata turns to whoever comes, and the other falls back.
	var tall := prop("farinata") as B15Farinata
	equal(tall.turned, 0.0, "Farinata before anybody comes")
	player.place(burial.to_global(Vector3(5.6, 0.1, 4.4)))
	await wait_until(func() -> bool: return tall.get("_down") == 1.0, 30.0, "Cavalcante to fall back")
	check(tall.turned != 0.0, "Farinata didn't turn")
	player.place(burial.to_global(Vector3(0, 0.6, 26)))
	await wait_until(func() -> bool: return tall.get("_down") == 0.0 and tall.turned == 0.0, 30.0, "both to be as before")
	await end_finale()


func _press(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _look_at(from: FinaleAct, place: Vector3) -> void:
	var way := from.to_global(place) - game.player.camera.global_position
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = atan2(way.y, Vector2(way.x, way.z).length())


## Walks straight to a place.
func _walk_to(from: FinaleAct, place: Vector3, seconds: float) -> void:
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		var way := place - from.player_at()
		way.y = 0.0
		game.player.yaw = atan2(-way.x, -way.z)
		return way.length() < 0.4, seconds, "walking to %s, from %s" % [place, from.player_at()])
	Input.action_release(&"forward")
	await physics_frames(20)
