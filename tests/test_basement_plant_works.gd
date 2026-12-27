extends TestSuite
## Work to do in the machine halls: setting the safety valves on the boilers, bringing
## coal with the bucket, and sliding ice in the cold water hall.


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _enter(level: int) -> void:
	await start_on(level)
	await settle()


func _use_from(prop: Prop, at: Vector3, station: PropStation, what: String) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02, 0.0, 0.0)
	await physics_frames(3)
	await use(station, what)
	check(station.in_use(), what + " can't be used")
	await get_tree().create_timer(0.3).timeout


func _leave(station: PropStation, what: String) -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return not station.in_use(), 3.0, "leaving " + what)
	await get_tree().create_timer(0.8).timeout


func _reload(level: int) -> void:
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	await settle()


func test_basement_plant_safety_valve_is_set_by_its_lift() -> void:
	await _enter(-4)
	var valve := _prop("SafetyValve2") as PlantSafetyValve
	await _use_from(valve, Vector3(0.05, 0, 0.85), valve._station, "a safety valve")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return valve.blowing, 20.0, "the valve lifting")
	Input.action_release(&"fire")
	check(absf(valve.lifted - 161.0) < 1.0 and not valve.sealed, "it lifted at %s" % valve.lifted)
	await wait_until(func() -> bool: return not valve.blowing, 10.0, "the valve shutting")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return valve.lifts_at >= 169.6, 10.0, "the spring tightening")
	Input.action_release(&"right")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return valve.blowing, 20.0, "the valve lifting again")
	Input.action_release(&"fire")
	check(valve.sealed, "no seal at %s" % valve.lifted)
	await _leave(valve._station, "the valve")
	await _reload(-4)
	valve = _prop("SafetyValve2") as PlantSafetyValve
	check(valve.sealed and valve._seal.visible and absf(valve.lifts_at - 170.0) < 1.0, "the setting was forgotten")


func test_basement_plant_safety_valves_lift_by_themselves() -> void:
	await _enter(-4)
	var works := _prop("Works") as PlantWorks
	var second := _prop("SafetyValve2") as PlantSafetyValve
	var third := _prop("SafetyValve3") as PlantSafetyValve
	check(not second.blowing, "a valve blows at rest")
	works.pressure = 0.84
	await wait_until(func() -> bool: return second.blowing, 5.0, "the loose valve lifting")
	check(not third.blowing, "the tight valve lifted too")
	# What is thrown into the steam goes up.
	var coal := Held.new(&"plant_coal", "Lump of coal")
	Hands.of(game.player).take(coal)
	var thrown := Hands.of(game.player).put_down()
	thrown.global_position = second.to_global(PlantSafetyValve.VENT + Vector3(0.1, 0.3, 0))
	thrown.linear_velocity = Vector3.ZERO
	var high := thrown.global_position.y
	await wait_until(func() -> bool: return thrown.global_position.y > high + 0.8, 3.0, "the coal going up")
	await wait_until(func() -> bool: return not second.blowing, 20.0, "the valve shutting")
	check(works.pressure < 0.8, "it let no steam out")


func test_basement_plant_coal_bucket_feeds_the_boilers() -> void:
	await _enter(-4)
	var bucket := _prop("CoalBucket") as PlantCoalBucket
	var works := _prop("Works") as PlantWorks
	works.pressure = 0.6
	var fire := (_prop("Boiler5") as PlantBoiler).fires[0]
	await _use_from(bucket, Vector3(0, 0, 0.9), bucket._station, "the coal bucket")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bucket.load_now >= 1.0, 6.0, "the bucket filling")
	Input.action_release(&"fire")
	await physics_frames(4)
	# Careful in the bends and quick between them.
	var limit := Time.get_ticks_msec() + 60000
	while not bucket.at_hopper() and Time.get_ticks_msec() < limit:
		var most := 4.0
		for far: float in [0.0, 1.0, 2.0, 3.0, 4.0]:
			if bucket._bends[mini(int((bucket.along + far) / PlantCoalBucket.STEP), bucket._bends.size() - 1)] != 0.0:
				most = 1.9
		most = minf(most, 0.6 + (bucket._end - bucket.along) * 0.45)
		Input.action_release(&"forward")
		Input.action_release(&"back")
		if bucket.speed < most:
			Input.action_press(&"forward")
		elif bucket.speed > most + 0.6:
			Input.action_press(&"back")
		await get_tree().process_frame
	Input.action_release(&"forward")
	Input.action_release(&"back")
	check(bucket.at_hopper(), "it stopped at %s of %s" % [bucket.along, bucket._end])
	check(bucket.load_now > 0.95, "coal was lost: %s" % bucket.load_now)
	await press(&"fire")
	await wait_until(func() -> bool: return bucket.total > 1.8, 6.0, "the coal tipped out")
	check(bucket.best > 5.0, "no time was written down")
	await wait_until(func() -> bool: return _prop("CoalFeed").get(&"fed") == 5, 25.0, "the coal reaching the last boiler")
	check(works.pressure > 0.67, "the coal made no steam: %s" % works.pressure)
	check((_prop("Boiler5") as PlantBoiler).fires[0] > fire, "the last fire is no better")
	# Too fast into the first bend spills.
	bucket.along = PlantCoalBucket.START
	bucket.load_now = 1.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return bucket.along > 24.0, 15.0, "driving hard")
	Input.action_release(&"forward")
	check(bucket.load_now < 0.95, "nothing was spilled: %s" % bucket.load_now)
	await _leave(bucket._station, "the bucket")
	var total := bucket.total
	await _reload(-4)
	bucket = _prop("CoalBucket") as PlantCoalBucket
	check(absf(bucket.total - total) < 0.01 and bucket.best > 5.0, "the slate was wiped")


func test_basement_plant_ice_slides_and_counts() -> void:
	await _enter(-5)
	var lane := _prop("IceLane") as PlantIceLane
	await _use_from(lane, Vector3(-1.4, 0, 1.8), lane._station, "the ice")
	for turn: int in PlantIceLane.CANS:
		await wait_until(func() -> bool: return lane.step == PlantIceLane.Step.AIMING, 14.0, "block %d" % (turn + 1))
		if turn == 1:
			Input.action_press(&"right")
			await get_tree().create_timer(0.4).timeout
			Input.action_release(&"right")
			check(lane.aim > 0.01, "the pole doesn't turn")
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return lane.drawn > 0.64, 4.0, "drawing back")
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return lane.step == PlantIceLane.Step.SLIDING, 2.0, "the shove")
		await wait_until(func() -> bool: return lane.step != PlantIceLane.Step.SLIDING, 25.0, "the ice coming to rest")
		if turn == 0:
			var gap := absf(lane._set[0].position.x - PlantIceLane.TARGET)
			check(gap < 3.0 and absf(lane._set[0].position.z) < 0.3, "the first block lies at %s" % lane._set[0].position)
			check(lane._rider.visible and absf(lane._rider.position.x + 0.43 + 0.6 * 0.64) < 0.06, "the strip shows %s" % lane._rider.position)
			var scored := lane.points(lane._set[0]) > 0
			check(scored != Captions.showing(lane).contains("The block stopped"), "said: " + Captions.showing(lane))
			check(lane.frozen.has(0.0) or lane.frozen.min() < 1.0, "the can is still full")
	check(lane.last == lane.set_points() and lane.best == lane.last, "the set was not written down")
	await _leave(lane._station, "the ice")
	# A block can be pushed along by walking into it.
	var block := lane._blocks[0]
	block.global_position = lane.to_global(Vector3(8, 0.02, 0))
	block.linear_velocity = Vector3.ZERO
	game.player.place(lane.to_global(Vector3(6.6, 0.02, 0)), -PI / 2.0, 0.0)
	await physics_frames(5)
	Input.action_press(&"forward")
	await get_tree().create_timer(1.2).timeout
	Input.action_release(&"forward")
	check(block.position.x > 8.5, "the block doesn't move when walked into: %s" % block.position)
	var best := lane.best
	await _reload(-5)
	lane = _prop("IceLane") as PlantIceLane
	equal(lane.best, best, "the best set after coming back")
	# Without power nothing freezes.
	lane._basement.set_power(false)
	lane.frozen.assign([0.5, 0.0, 0.0, 0.0])
	await get_tree().create_timer(1.0).timeout
	equal(lane.frozen[0], 0.5, "ice made without power")
	lane._basement.set_power(true)
