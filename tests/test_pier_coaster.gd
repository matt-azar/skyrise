extends PierSuite
## The Nor'easter: a whole ride, getting off on the lift, and trips with nobody aboard.

const FRONT := Vector3(3.2, 0.54, 7.85) # Where people wait, from the ride's origin.
const BACK := Vector3(3.2, 0.54, 3.3)


func test_front_row_ride() -> void:
	var ride := await _ride()
	await stand(ride, FRONT)
	ride.front_seat.use(game.player)
	check(ride.front_seat.in_use(), "could not sit down")
	var clock := Clock.new()
	add_child(clock)
	Engine.time_scale = 4.0
	var highest := 0.0
	var fastest := 0.0
	var worst := 1.0
	var farthest := 0.0
	while ride.state != PierCoasterRide.State.READY and clock.seconds < 120.0:
		await get_tree().process_frame
		highest = maxf(highest, ride.cars[0].position.y)
		fastest = maxf(fastest, ride.speed)
		worst = maxf(worst, ride.line.press(ride.distance, ride.speed))
		farthest = maxf(farthest, game.player.camera.global_position.distance_to(ride.front_seat.view.global_position)) if clock.seconds > 3.0 else 0.0
	Engine.time_scale = 1.0
	check(clock.seconds > 55.0 and clock.seconds < 90.0, "the ride took %.0f seconds" % clock.seconds)
	check(highest > 13.8, "only %.1f m high" % highest)
	check(fastest > 11.0 and fastest < 15.0, "the fastest was %.1f m/s" % fastest)
	check(worst < 4.4, "%.1f g is too much" % worst)
	check(farthest < 0.1, "the rider's eyes were %.1f m behind" % farthest)
	check(ride.front_seat.in_use(), "thrown off")
	check(pier().has_ridden("coaster"), "the card was not punched")
	check(ride.cars[0].position.distance_to(ride.line.frame(0.0).origin) < 0.2, "it stopped in the wrong place")
	ride.front_seat.leave()
	await settle()
	check(game.player.global_position.distance_to(ride.to_global(FRONT)) < 0.4, "not back on the platform")
	check(ride.front_seat.enabled and ride.back_seat.enabled, "nobody can ride again")


func test_getting_off_on_the_lift() -> void:
	var ride := await _ride()
	await stand(ride, BACK)
	ride.back_seat.use(game.player)
	Engine.time_scale = 4.0
	await _until(ride.is_on_lift, 30.0)
	check(ride.is_on_lift(), "never got to the lift")
	check(not ride.front_seat.enabled, "somebody could board a train that is out")
	Engine.time_scale = 1.0
	ride.back_seat.leave()
	await settle()
	check(game.player.station == null, "still aboard")
	check(game.player.global_position.distance_to(ride.to_global(BACK)) < 0.4, "not on the platform")
	Engine.time_scale = 4.0
	await _until(func() -> bool: return ride.state == PierCoasterRide.State.READY, 80.0)
	Engine.time_scale = 1.0
	equal(ride.state, PierCoasterRide.State.READY, "the train after coming home empty")
	check(not pier().has_ridden("coaster"), "a punch for half a lift hill")
	ride.front_seat.use(game.player)
	check(ride.front_seat.in_use() and ride.state == PierCoasterRide.State.BOARDING, "it would not go again")
	ride.front_seat.leave()


func test_levers() -> void:
	var ride := await _ride()
	var levers := await enter("CoasterLevers")
	var booth := await enter("CoasterPhoto") as PierCoasterPhoto
	await stand(ride, Vector3(3.6, 0.54, 5.0))
	equal(levers.send.prompt, "Send the train", "the lever at rest")
	levers.brake.use(game.player)
	check(not ride.brake_on, "the brake is still on")
	levers.send.use(game.player)
	equal(ride.state, PierCoasterRide.State.BOARDING, "the train after the lever")
	Engine.time_scale = 4.0
	await _until(ride.is_on_lift, 30.0)
	levers.send.use(game.player)
	check(ride.chain_held, "the chain runs on")
	await _until(func() -> bool: return ride.speed < 0.01, 4.0)
	check(ride.speed < 0.01, "the train climbs on")
	levers.send.use(game.player)
	await _until(func() -> bool: return ride.laps == 1, 90.0)
	equal(ride.laps, 1, "laps with the brake off")
	equal(booth.number, 1, "pictures taken")
	levers.brake.use(game.player)
	await _until(func() -> bool: return ride.state == PierCoasterRide.State.READY, 90.0)
	Engine.time_scale = 1.0
	equal(ride.state, PierCoasterRide.State.READY, "the train with the brake on")
	equal(booth.number, 2, "pictures taken")
	await get_tree().create_timer(2.0).timeout
	check(not ride.is_processing(), "a parked train still costs time")
	booth.find_children("*", "Interactable", false, false)[0].use(game.player)
	check(Hands.has(self, "coaster_picture"), "no picture to hold")
	Hands.of(game.player).item.on_use.call(game.player)
	Hands.of(game.player).discard()
	await game.floors.load_floor(1)
	await game.floors.load_floor(35)
	equal((await enter("CoasterPhoto") as PierCoasterPhoto).number, 2, "trips after coming back")


func test_it_goes_by_itself() -> void:
	var ride := await _ride()
	ride._go_alone()
	equal(ride.state, PierCoasterRide.State.READY, "a trip by itself before anybody has ridden")
	Pier.punch(ride, "coaster")
	ride._go_alone()
	Engine.time_scale = 4.0
	await _until(ride.is_on_lift, 30.0)
	Engine.time_scale = 1.0
	check(ride.is_alone, "somebody sent it")
	equal(ride._bars_down.count(true), 1, "lap bars down")
	check(absf(ride._bars[0].rotation.x) < 0.01 and ride._bars[1].rotation.x < -1.0, "the wrong bar is down")


func test_nothing_in_the_way() -> void:
	var ride := await _ride()
	var space := ride.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var body := BoxShape3D.new()
	body.size = Vector3(1.15, 1.5, 1.8)
	query.shape = body
	query.collision_mask = 1
	query.exclude = [game.player.get_rid()]
	var place := 0.0
	while place < ride.line.length:
		query.transform = ride.global_transform * ride.line.frame(place).translated_local(Vector3.UP * 0.95)
		var hits := space.intersect_shape(query, 2)
		check(hits.is_empty(), "the train hits %s at %.1f m" % [hits[0].collider.name if not hits.is_empty() else "", place])
		place += 0.5


func _ride() -> PierCoasterRide:
	return await enter("CoasterRide") as PierCoasterRide


## Waits for something, at most this many of the game's seconds.
func _until(done: Callable, most: float) -> void:
	var clock := Clock.new()
	add_child(clock)
	while not done.call() and clock.seconds < most:
		await get_tree().process_frame
	clock.queue_free()


class Clock extends Node:
	var seconds := 0.0

	func _process(delta: float) -> void:
		seconds += delta
