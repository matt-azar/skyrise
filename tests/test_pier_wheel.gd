extends PierSuite
## The Skyline Wheel and the Lighthouse Slide.


func _run(thing: Node, seconds: float) -> void:
	for i: int in ceili(seconds * 30.0):
		thing._process(1.0 / 30.0)


## Runs a ride quickly until something is true.
func _run_until(thing: Node, condition: Callable, most: float, what: String) -> void:
	var spent := 0.0
	while not condition.call():
		thing._process(1.0 / 30.0)
		spent += 1.0 / 30.0
		if spent > most:
			check(false, "waited too long for " + what)
			return


func _wheel() -> PierWheelRide:
	return await enter("WheelRide") as PierWheelRide


func _board(ride: PierWheelRide) -> void:
	await stand(ride, Vector3(-3.4, 0, 0))
	await use(ride.seat, "the wheel's gate")
	check(ride.seat.in_use(), "did not board")
	_run_until(ride, func() -> bool: return ride.stage == PierWheelRide.Stage.RIDING, 60.0, "a car to board")


func test_a_whole_ride() -> void:
	var ride := await _wheel()
	await _board(ride)
	equal(ride.car_at_gate(), ride.riding, "the player's car is not at the gate")
	var car := ride.riding
	var tops := 0
	for i: int in 2:
		_run_until(ride, func() -> bool: return ride.stage == PierWheelRide.Stage.HOLDING, 60.0, "a stop")
		if absf(ride.angle_of(car) - PI) < 0.01:
			tops += 1
		_run_until(ride, func() -> bool: return ride.stage != PierWheelRide.Stage.HOLDING, 30.0, "going on")
	equal(tops, 2, "stops at the top")
	check(ride._rider.global_position.y > 11.0, "the rider is not up there with the car")
	_run_until(ride, func() -> bool: return not ride.seat.in_use(), 120.0, "the end of the ride")
	equal(ride.car_at_gate(), car, "the ride did not end at the gate")
	check(pier().has_ridden("wheel"), "the card was not punched")
	await settle()
	check(game.player.station == null, "the player is still on the wheel")
	check(game.player.global_position.y < 0.3 + Building.elevation(35), "the player was left up in the air")


func test_the_view_from_the_top() -> void:
	var ride := await _wheel()
	await _board(ride)
	_run_until(ride, func() -> bool: return ride.stage == PierWheelRide.Stage.HOLDING, 60.0, "the top")
	await get_tree().create_timer(0.7).timeout
	var eye := game.player.camera.global_position
	check(absf(eye.y - Building.elevation(35) - 13.5) < 0.5, "eyes at %.1f m" % (eye.y - Building.elevation(35)))
	# Getting off here puts the player back at the gate, and the empty car comes down.
	var car := ride.riding
	await press(&"leave")
	check(not ride.seat.in_use(), "could not get off at the top")
	await settle()
	check(ride.to_local(game.player.global_position).distance_to(Vector3(-3.4, 0, 0)) < 0.4, "not back at the gate")
	check(pier().has_ridden("wheel"), "half a ride should count once the car has been to the top")
	_run_until(ride, func() -> bool: return ride.car_at_gate() >= 0, 60.0, "the empty car")
	equal(ride.car_at_gate(), car, "another car came down")


func test_rocking_and_the_cord() -> void:
	var ride := await _wheel()
	await _board(ride)
	_run(ride, 2.0)
	var quiet := absf(ride.sway[ride.riding])
	var most := 0.0
	for i: int in 260: # Throw weight in time with the swing, as on any swing.
		var action := &"forward" if ride._swinging[ride.riding] < 0.0 else &"back"
		Input.action_press(action)
		ride._process(1.0 / 30.0)
		Input.action_release(action)
		most = maxf(most, absf(ride.sway[ride.riding]))
	check(quiet < 0.12, "the car swings by itself: %.2f" % quiet)
	check(most > 0.25 and most < 1.0, "rocking went to %.2f" % most)
	for i: int in 3: # The key that boarded has to be let go before it counts.
		await get_tree().process_frame
	await press(&"fire")
	_run(ride, 6.0)
	equal(ride.speed, 0.0, "the cord did not stop the wheel")
	await press(&"fire")
	_run(ride, 3.0)
	check(ride.speed > 0.1, "the cord did not start the wheel again")
	ride.seat.leave()


func test_lever_and_saving() -> void:
	var ride := await _wheel()
	_run_until(ride, func() -> bool: return ride.speed == 0.0, 120.0, "the wheel to rest")
	equal(ride.car_at_gate(), PierWheelRide.ODD, "the car it rests with")
	_run(ride, 3.0)
	equal(ride._bars[PierWheelRide.ODD], 0.0, "car 9's bar")
	equal(ride._bars[0], 1.0, "another car's bar")
	await stand(ride, Vector3(-3.7, 0, 1.0))
	await use(ride._lever_handle, "the lever")
	_run(ride, 8.0)
	check(absf(ride.speed - PierWheelRide.SPEEDS[1]) < 0.01, "slow is %.2f" % ride.speed)
	await use(ride._lever_handle, "the lever")
	_run(ride, 8.0)
	check(absf(ride.speed - PierWheelRide.SPEEDS[2]) < 0.01, "fast is %.2f" % ride.speed)
	await use(ride._light_handle, "the light switch")
	check(not ride.lit, "the lights are still on")
	await game.floors.load_floor(1)
	ride = await _wheel()
	equal([ride.lever, ride.lit], [2, false], "after coming back")
	await stand(ride, Vector3(-3.7, 0, 1.0))
	await use(ride._lever_handle, "the lever")
	_run_until(ride, func() -> bool: return ride.speed == 0.0, 30.0, "the wheel to stop")
	check(ride.car_at_gate() >= 0, "it stopped between two cars")
	# Boarding while it turns by itself.
	ride._wander()
	_run(ride, 4.0)
	await _board(ride)
	ride.seat.leave()


func _top(slide: PierWheelSlide) -> void:
	game.player.place(slide.to_global(Vector3(0, 12.02, 4.3)))
	await physics_frames(4)


func test_sliding_down() -> void:
	var slide := await enter("WheelSlide") as PierWheelSlide
	await _top(slide)
	await use(slide.seat, "the slide")
	check(slide.seat.in_use(), "did not sit down")
	var spent := 0.0
	var fastest := 0.0
	while slide.seat.in_use() and spent < 60.0:
		slide._process(1.0 / 60.0)
		spent += 1.0 / 60.0
		fastest = maxf(fastest, slide.speed)
	check(spent > 8.0 and spent < 25.0, "it took %.1f s" % spent)
	check(fastest > 4.0 and fastest < 9.0, "top speed %.1f m/s" % fastest)
	check(pier().has_ridden("slide"), "the card was not punched")
	await _check_landing(slide)


func test_getting_off_halfway_lands_at_the_bottom() -> void:
	var slide := await enter("WheelSlide") as PierWheelSlide
	await _top(slide)
	slide.seat.use(game.player)
	_run(slide, 4.0)
	await press(&"leave")
	await _check_landing(slide)


func _check_landing(slide: PierWheelSlide) -> void:
	await settle()
	var player := game.player
	check(player.station == null, "still on the slide")
	var ground := Building.elevation(35)
	check(absf(player.global_position.y - ground) < 0.1, "landed at %.1f m" % (player.global_position.y - ground))
	check(player.global_position.z > -8.0 and player.global_position.z < -5.0, "landed at %s" % player.global_position)
	await wait_until(func() -> bool: return game.floors.level == 35, 3.0, "the floor's level")
	# And they can walk away.
	var from := player.global_position
	Input.action_press(&"forward")
	await get_tree().create_timer(0.6).timeout
	Input.action_release(&"forward")
	check(player.global_position.distance_to(from) > 0.7, "stuck where they landed")


func test_the_ladder_room() -> void:
	var slide := await enter("WheelSlide") as PierWheelSlide
	await stand(slide, Vector3(0, 0, 3.0))
	await look_at_point(slide.to_global(Vector3(0, 1.1, 1.75)))
	check(game.player.target != null and game.player.target.prompt == "Open door", "no door")
	slide.door.open(null, true)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return slide.to_local(game.player.global_position).z < -0.3, 4.0, "walking in")
	Input.action_release(&"forward")
	await use(slide.ladder, "the ladder")
	Input.action_press(&"forward")
	_run(slide, 10.0)
	Input.action_release(&"forward")
	check(slide._climber.position.y > 13.9, "climbed to %.1f m" % slide._climber.position.y)
	slide.ladder.leave()
	await settle()
	check(absf(game.player.global_position.y - Building.elevation(35)) < 0.1, "not back on the ground")


func test_it_is_light_enough() -> void:
	var triangles := 0
	var surfaces := 0
	var floors := (await _wheel()).get_parent()
	for prop: Node in floors.get_children():
		if not String(prop.name).begins_with("Wheel"):
			continue
		var mine := 0
		var drawn := 0
		for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			var many := 1
			var mesh: Mesh = null
			if node is MeshInstance3D:
				mesh = (node as MeshInstance3D).mesh
			elif node is MultiMeshInstance3D:
				mesh = (node as MultiMeshInstance3D).multimesh.mesh
				many = (node as MultiMeshInstance3D).multimesh.instance_count
			if mesh != null:
				mine += mesh.get_faces().size() / 3 * many
				drawn += mesh.get_surface_count()
		triangles += mine
		surfaces += drawn
		if OS.has_environment("PIER_COUNT"):
			print(prop.name, " ", mine, " in ", drawn)
	if OS.has_environment("PIER_COUNT"):
		print("all ", triangles, " in ", surfaces)
	check(triangles < 260000, "%d triangles" % triangles)
