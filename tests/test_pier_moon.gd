extends PierSuite
## A Trip to the Moon: the whole ride, leaving halfway, empty boats, and what is remembered.

const FAST := 12.0

var _ride: PierMoonRide


func _start() -> void:
	_ride = await enter("MoonRide") as PierMoonRide
	await stand(_ride, Vector3(0.4, 0, -7.4))
	game.player.yaw = 0.0
	game.player.pitch = -0.6
	await settle()


## Runs time faster, so that a whole trip takes seconds.
func _hurry() -> void:
	Engine.time_scale = FAST


func _calm() -> void:
	Engine.time_scale = 1.0


func test_pier_moon_whole_trip() -> void:
	await _start()
	equal(game.player.target, _ride.seat, "looking at the gate")
	await press(&"interact")
	equal(game.player.station, _ride.seat, "station in use")
	equal(_ride.trips, 0, "trips before")
	var heard: Array[String] = []
	var lit: Array[String] = []
	var most := 0
	var was := Vector3.INF
	var began := _ride.clock
	_hurry()
	var deadline := Time.get_ticks_msec() + 90000
	while game.player.station != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if game.player.station == null:
			break
		var eye := _ride.to_local(_ride.seat.view.global_position)
		check(eye.y > 1.0 and eye.y < 1.6, "the rider's eyes are at %s" % eye)
		if was != Vector3.INF:
			check(eye.distance_to(was) < 1.6, "the boat jumped from %s to %s" % [was, eye])
		was = eye
		var said := _ride._voice.line
		if not said.is_empty() and said not in heard:
			heard.append(said)
		var drawn := 0
		for scene: PierMoonScene in _ride.scenes:
			drawn += int(scene.visible)
			if scene.is_lit() and String(scene.name) not in lit:
				lit.append(String(scene.name))
		most = maxi(most, drawn)
	_calm()
	equal(heard, ["pier_moon/pier", "pier_moon/roofs", "pier_moon/clouds", "pier_moon/stars", "pier_moon/ground", "pier_moon/queen", "pier_moon/earth", "pier_moon/dawn"] as Array[String], "what the horn said")
	equal(lit, ["Pier", "Roofs", "Clouds", "Stars", "Ground", "Queen", "Earth", "Dawn"] as Array[String], "scenes lit")
	check(most <= 4, "%d scenes drawn at once" % most)
	check(game.player.station == null, "the trip never ended")
	equal(_ride.trips, 1, "trips after")
	check(absf(_ride.clock - began) < 0.01 or absf(_ride.clock - began - PierMoonRide.BOATS) < 0.01, "the clock went from %s to %s" % [began, _ride.clock])
	check(pier().has_ridden("moon"), "the card was not punched")
	await settle()
	check(not _ride.scenes.any(func(scene: PierMoonScene) -> bool: return scene.is_lit()), "lamps left on")
	check(game.player.global_position.distance_to(_ride.to_global(Vector3(0.4, 0, -7.4))) < 0.3, "the rider's body moved")
	check(PierMoonRide.LAP >= 90.0 and PierMoonRide.LAP <= 120.0, "a trip takes %s s" % PierMoonRide.LAP)


func test_pier_moon_leaving_halfway() -> void:
	await _start()
	await press(&"interact")
	_hurry()
	await wait_until(func() -> bool: return _ride.scenes[1].is_lit(), 30.0, "the rooftops")
	_calm()
	_ride.seat.leave()
	await settle()
	check(game.player.station == null, "still riding")
	equal(_ride.rider, -1, "rider")
	equal(_ride.trips, 0, "a short trip counted")
	check(not pier().has_ridden("moon"), "the card was punched for a short trip")
	check(not _ride._voice.is_speaking(), "the horn still talks")
	check(_ride.is_running(), "the boats stopped where they were")
	# Getting straight into the next boat works while they are still moving.
	_ride.seat.use(game.player)
	check(_ride.rider >= 0, "nobody got in")
	_ride.seat.leave()
	_hurry()
	await wait_until(func() -> bool: return not _ride.is_running(), 20.0, "the boats to come to rest")
	_calm()
	check(is_equal_approx(_ride.clock, roundf(_ride.clock)), "the boats rest at %s" % _ride.clock)
	var docked := _ride.boats.filter(func(boat: PierMoonBoat) -> bool: return boat.position.distance_to(Vector3(0.4, 0.3, -8.8)) < 0.1)
	equal(docked.size(), 1, "boats at the dock")


func test_pier_moon_lever_and_oil() -> void:
	var lever := await enter("MoonLever") as Prop
	_ride = PierMoonRide.of(lever)
	await stand(lever, Vector3(0, 0, 0.8))
	var clock := _ride.clock
	await use(lever.get_node(^"Lever") as Interactable, "the lever")
	check(_ride.is_running(), "the boats did not go")
	_hurry()
	await wait_until(func() -> bool: return not _ride.is_running(), 20.0, "the next boat")
	_calm()
	check(is_equal_approx(_ride.clock, clock + 1.0), "the clock went from %s to %s" % [clock, _ride.clock])
	var works := await enter("MoonWorks")
	await stand(works, Vector3(-7.0, 0, -13.7))
	await use(works.find_child("OilCan", true, false) as Interactable, "the oil can")
	check(works.call(&"is_oiled"), "nothing was oiled")


func test_pier_moon_nobody_near_costs_nothing() -> void:
	await _start()
	await get_tree().create_timer(0.8).timeout
	check(_ride.is_processing(), "asleep with somebody at the gate")
	game.player.place(Vector3(0, game.player.global_position.y, 13.6))
	await get_tree().create_timer(1.2).timeout
	check(not _ride.is_processing(), "awake with nobody near")
	check(not _ride.scenes.any(func(scene: PierMoonScene) -> bool: return scene.visible), "scenes drawn for nobody")


## The girl in the yellow coat is in one place at a time, and one scene further each trip.
func test_pier_moon_remembers() -> void:
	await _start()
	for trip: int in 9:
		_ride.restore({"trips": trip, "clock": 2.0})
		_ride.seat.use(game.player)
		var places: Array[int] = []
		for i: int in _ride.scenes.size():
			if _ride.scenes[i].has_her():
				places.append(i)
		equal(places, [trip % 7] as Array[int], "where she is on trip %d" % trip)
		_ride.seat.leave()
	var state: Dictionary = _ride.capture()
	equal(state.trips, 8, "trips saved")
	_ride.restore(state)
	equal(_ride.trips, 8, "trips restored")
