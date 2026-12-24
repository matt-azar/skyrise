extends PierSuite
## The Grand Carousel, its band organ and the Captive Airships.


func _ride() -> PierCarouselRide:
	return await enter("CarouselRide") as PierCarouselRide


## Lets a ride run on without waiting for it, in steps of a twentieth of a second.
func _run(ride: PierCarouselTurner, seconds: float) -> void:
	for i: int in roundi(seconds * 20.0):
		ride._process(0.05)


func test_a_ride_from_the_gate() -> void:
	var ride := await _ride()
	await stand(ride, Vector3(0, 0, -5.3))
	await use(ride.seat, "the gate")
	equal(ride.seat_name(), "Duchess", "nearest animal")
	check(ride.seat.in_use(), "nobody is on the carousel")
	check(ride.can_reach_ring(), "the gate gives an outer animal")
	var was := ride.chosen
	await press(&"right")
	check(ride.chosen != was and ride.parked, "no other animal")
	await press(&"left")
	equal(ride.chosen, was, "back to the first animal")
	await press(&"fire")
	check(not ride.parked, "it does not start")
	_run(ride, 20.0)
	check(ride.power() > 0.95, "it never gets up to speed")
	var low := 99.0
	var high := -99.0
	var from := ride.seat.view.global_position
	for i: int in 80:
		_run(ride, 0.05)
		low = minf(low, ride.seat.view.global_position.y)
		high = maxf(high, ride.seat.view.global_position.y)
	check(high - low > 0.25, "the horse does not rise and fall: %.2f" % (high - low))
	check(from.distance_to(ride.seat.view.global_position) > 2.0, "the rider stays in one place")
	await get_tree().create_timer(0.7).timeout
	check(game.player.camera.global_position.distance_to(ride.seat.view.global_position) < 1.2, "the camera is not on the horse")
	_run(ride, 90.0)
	check(ride.parked and not ride.seat.in_use(), "the ride never ends")
	check(pier().has_ridden("carousel"), "the card is not punched")
	check(game.player.global_position.distance_to(ride.to_global(Vector3(0, 0, -5.3))) < 0.5, "the player is not back at the gate")


func test_the_brass_ring() -> void:
	var ride := await _ride()
	await stand(ride, Vector3(0, 0, -5.3))
	ride.seat.use(game.player)
	await press(&"fire")
	var before := pier().tickets()
	var caught := 0
	var tried_early := false
	for i: int in 1700:
		ride._process(0.05)
		if not ride.seat.in_use():
			break
		if ride._ring_there and not ride._missed:
			if not tried_early and ride.past_ring() > -0.4 and ride.past_ring() < -0.25:
				tried_early = true
				ride._grab()
				check(ride._ring_there and pier().tickets() == before, "a ring caught too soon")
			elif absf(ride.past_ring()) < 0.05:
				ride._grab()
				caught += 1
	check(tried_early and caught >= 3, "only %d rings" % caught)
	check(ride.rings >= 1, "no brass ring")
	equal(pier().tickets() - before, (caught - ride.rings) + ride.rings * 5, "tickets")
	var saved: Variant = ride.capture()
	var kept := ride.rings
	ride.rings = 0
	ride.restore(saved)
	equal(ride.rings, kept, "rings after loading")
	check(ride._trophies[0].visible, "the ring is not on its hook")
	ride.seat.leave()


func test_leaving_halfway() -> void:
	var ride := await _ride()
	await stand(ride, Vector3(0, 0, -5.3))
	ride.seat.use(game.player)
	await press(&"fire")
	_run(ride, 30.0)
	await press(&"leave")
	check(game.player.station == null and not ride.seat.in_use(), "cannot get off")
	check(not ride.parked, "it stops dead")
	# On again while it turns
	ride.seat.use(game.player)
	check(ride.seat.in_use(), "cannot get on a moving carousel")
	await press(&"leave")
	_run(ride, 100.0)
	check(ride.parked, "an empty carousel never stops")
	ride.seat.use(game.player)
	await press(&"fire")
	check(not ride.parked, "it does not start again")
	ride.seat.leave()


func test_on_foot() -> void:
	var ride := await _ride()
	await stand(ride, Vector3(2.5, 0, -5.4))
	await use(ride._gate_handle, "the gate in the fence")
	await get_tree().create_timer(0.9).timeout
	game.player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y > 0.26 + ride.global_position.y, 6.0, "the walk up the ramp")
	await physics_frames(12)
	Input.action_release(&"forward")
	await physics_frames(20)
	var at := ride.to_local(game.player.global_position)
	check(absf(at.y - 0.3) < 0.06 and Vector2(at.x, at.z).length() < 4.2, "not on the deck: %s" % at)
	ride._pull(game.player)
	for i: int in 60:
		_run(ride, 0.1)
		await physics_frames(1)
	var now := ride.to_local(game.player.global_position)
	check(now.distance_to(at) > 0.8, "the deck leaves the player behind")
	check(absf(Vector2(now.x, now.z).length() - Vector2(at.x, at.z).length()) < 0.25, "the player slides off")
	# From the deck to a chariot, and up again
	ride._climb(game.player, 17)
	equal(ride.seat_name(), "A chariot", "seat")
	_run(ride, 120.0)
	check(ride.parked and game.player.station == null, "still sitting")
	ride._climb(game.player, 9)
	equal(ride.seat_name(), "Kittiwake", "animal")
	await press(&"leave")


func test_the_organ() -> void:
	var organ := await enter("CarouselOrgan") as PierCarouselOrgan
	await stand(organ, Vector3(-0.8, 0, 1.5))
	var book := organ.find_children("*", "Area3D", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt == "Change the tune")[0] as Interactable
	await use(book, "the music")
	equal(organ.tune, 1, "tune")
	check(Captions.showing(organ).begins_with("After the Ball"), "no name for the tune")
	equal(organ.capture(), 1, "saved tune")
	await stand(organ, Vector3(0.9, 0, 1.5))
	await use(organ._valve, "the wheel")
	await wait_until(organ.is_playing, 3.0, "music")
	await use(organ._valve, "the wheel again")
	await wait_until(func() -> bool: return not organ.is_playing() and not organ.is_processing(), 6.0, "silence")
	var ride := await _ride()
	ride.set_off()
	_run(ride, 8.0)
	await wait_until(organ.is_playing, 3.0, "music from the carousel")
	_run(ride, 120.0)
	await wait_until(func() -> bool: return not organ.is_playing(), 6.0, "the organ to run down")
	for tune: Array in PierCarouselOrgan.TUNES:
		check(ResourceLoader.exists("res://art/sounds/loop_pier_carousel_%s.ogg" % tune[0]), "no recording of %s" % tune[0])


func test_the_gray_horse() -> void:
	var ride := await _ride()
	await stand(ride, Vector3(0, 0, -6.6))
	game.player.yaw = 0.0 # Looking away
	await physics_frames(5)
	var places: Dictionary[float, bool] = {}
	for i: int in 60:
		ride._behind_back()
		places[snappedf(ride._mounts[PierCarouselRide.GRAY].position.y, 0.01)] = true
	check(places.size() >= 3, "it stays where it is")
	ride._climb(game.player, 8)
	await press(&"leave")


func test_the_airships() -> void:
	var ships := await enter("CarouselAirships") as PierCarouselAirships
	await stand(ships, Vector3(0, 0, 5.6))
	await use(ships.seat, "the airships' gate")
	check(ships.seat.in_use() and not ships.parked, "they do not start")
	var low := 99.0
	var high := -99.0
	for i: int in 1100:
		ships._process(0.05)
		for ship: Node3D in ships._ships:
			var at := ships.to_local(ship.global_position)
			for corner: Vector3 in [Vector3(0.8, 0.4, 0.1), Vector3(0.48, 1.8, 0.4), Vector3(0.48, 1.8, -0.4), Vector3(0.05, 1.8, 1.35), Vector3(0.05, 1.8, -1.25)]:
				var tip := ships.to_local(ship.to_global(corner))
				if absf(tip.z) > 4.6 or absf(tip.x) > 5.5:
					check(false, "a ship leaves the well at %s" % tip)
					return
			low = minf(low, at.y)
			high = maxf(high, at.y)
	check(low > -1.6 and low < -0.4, "lowest %.2f" % low)
	check(high > 2.3 and high < 3.6, "highest %.2f" % high)
	await press(&"fire") # The horn
	await press(&"leave")
	check(game.player.station == null, "cannot get off")
	check(pier().has_ridden("airships"), "the card is not punched")
	_run(ships, 60.0)
	check(ships.parked, "they never come down")
	var nearest := 99.0
	for ship: Node3D in ships._ships:
		nearest = minf(nearest, ships.to_local(ship.global_position).distance_to(Vector3(0, 0, PierCarouselAirships.ARM)))
	check(nearest < 0.1, "no ship waits at the bridge: %.2f" % nearest)
	await use(ships._lever_handle, "the lever")
	check(not ships.parked, "the lever does nothing")
