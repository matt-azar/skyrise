extends TestSuite
## Levels 19 and 20 of the athletic club: weights, cardio and the running track.


func _go(level: int, at: Vector2, yaw := 0.0) -> void:
	if game == null:
		await start_game()
		await ride_to(level)
	game.player.place(Vector3(at.x, Building.elevation(level) + 0.03, at.y), yaw, 0.0)
	await settle()


func _prop(id: String) -> Prop:
	var found := game.floors.floor_root.find_child(id, true, false) as Prop
	check(found != null, "no prop called " + id)
	return found


func _find(prop: Node, words: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if thing is GymOffer:
			(thing as GymOffer).refresh()
		if (thing as Interactable).prompt.begins_with(words) and (thing as Interactable).enabled:
			return thing as Interactable
	check(false, "nothing says '%s' on %s" % [words, prop.name])
	return null


func _held() -> String:
	var item := Hands.of(game.player).item
	return String(item.id) if item != null else ""


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


## One lift: holds the key for as long as the gauge asks, times `share`.
func _one_rep(machine: GymLift, share := 1.0) -> void:
	var before := machine.reps
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return machine._time >= share, 5.0, "the weight to travel")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return machine.part_way <= 0.0 and not machine._is_out, 5.0, "the weight to come back")
	equal(machine.reps - before, 1 if share > 0.95 else 0, "reps for a hold of %.2f" % share)


func test_gym_training_path() -> void:
	for along: float in [0.0, 10.0, 18.5, 19.4, 30.0, 47.0, 64.0, 84.5, 100.0, 115.0, 130.0]:
		for out: float in [0.2, 0.8, 1.4]:
			var at := GymTrackPath.at(along, out)
			var back := GymTrackPath.along_of(Vector2(at.x, at.z))
			check(absf(angle_difference(back / GymTrackPath.LAP * TAU, along / GymTrackPath.LAP * TAU)) < 0.001, "%.1f came back as %.2f" % [along, back])
			check(absf(at.x) < 19.9 and absf(at.z) < 14.9, "%.1f is off the track at %s" % [along, at])
	check(absf(GymTrackPath.LAP - 132.0) < 0.5, "a lap is %.1f m" % GymTrackPath.LAP)
	check(GymTrackPath.heading(5.0).x > 0.99 and GymTrackPath.heading(35.0).z < -0.99, "people run the wrong way")


## Runs a real lap, sprinting, steering by the path.
func test_gym_training_lap() -> void:
	await _go(20, Vector2(-3.0, 14.1), -PI / 2.0)
	var track := GymTrack.of(game.player)
	var player := game.player
	await wait_until(track.is_physics_processing, 2.0, "the track to notice")
	track.set_pace(4)
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	var most := 0
	var deadline := Time.get_ticks_msec() + 60000
	while track.laps == 0 and Time.get_ticks_msec() < deadline:
		var spot := Vector2(player.global_position.x, player.global_position.z)
		var to := GymTrackPath.at(GymTrackPath.along_of(spot) + 1.4, 0.42)
		player.yaw = atan2(-(to.x - spot.x), -(to.z - spot.y))
		most = maxi(most, track.passed)
		await get_tree().physics_frame
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	equal(most, 4, "corners passed")
	equal(track.laps, 1, "laps")
	check(track.last_lap > 22.0 and track.last_lap < 29.0, "the lap took %.2f" % track.last_lap)
	equal(GymClub.best("track_lap"), track.last_lap, "the lap on the board")
	check(track.rabbit > 0.0, "the pace light stayed on the line")


func test_gym_training_no_short_cuts() -> void:
	await _go(20, Vector2(-0.5, 14.1))
	var track := GymTrack.of(game.player)
	var walk := func(from: Vector2, to: Vector2) -> void: track._move(from, to, 0.1)
	walk.call(Vector2(-0.1, 14.1), Vector2(0.1, 14.1))
	equal(track.clock, 0.0, "the clock at the line")
	for i: int in 4:
		walk.call(GymTrackPath.CORNERS[i] * 0.99, GymTrackPath.CORNERS[i] + GymTrackPath.CORNERS[i].sign() * 0.5)
	equal(track.passed, 4, "corners passed")
	walk.call(Vector2(-6, 10), Vector2(-5.5, 10))
	check(track.is_cut, "nobody noticed the way across the cardio floor")
	walk.call(Vector2(-0.1, 14.1), Vector2(0.1, 14.1))
	equal(track.laps, 0, "laps after a short cut")
	check(is_nan(GymClub.best("track_lap")), "a short cut went on the board")


func test_gym_training_someone_follows() -> void:
	await _go(20, Vector2(5, 14.1), -PI / 2.0)
	var track := GymTrack.of(game.player)
	await wait_until(track.is_physics_processing, 2.0, "the track to notice")
	track.set_physics_process(false)
	track._run = 94.0
	game.player.velocity = Vector3(5, 0, 0)
	for i: int in 40:
		track._follow(game.player, Vector2(5, 14.1), 0.05)
	check(track.followed, "nobody followed")
	game.player.velocity = Vector3.ZERO
	for i: int in 20:
		track._follow(game.player, Vector2(5, 14.1), 0.05)
	check(not track.followed, "they went on after the player stopped")


func test_gym_training_bench() -> void:
	await _go(19, Vector2(-2.0, 6.5))
	var bench := _prop("S1TrainingBench") as GymBenchPress
	var tree := _prop("S1TrainingTree")
	for side: int in 2:
		_find(tree, "Take a 45").use(game.player)
		equal(_held(), "gym_plate:45", "in the hands")
		var ends := bench.find_children("*", "GymOffer", true, false)
		(ends[side] as GymOffer).use(game.player)
		equal(_held(), "", "in the hands after loading")
		equal(bench.refusal().is_empty(), side == 1, "ready with %d plates" % (side + 1))
	equal(bench.bar.total(), 135.0, "on the bar")
	bench.lift.use(game.player)
	await get_tree().create_timer(0.7).timeout
	await _one_rep(bench, 0.6)
	check(is_nan(GymClub.best("bench")), "a short rep went on the board")
	await _one_rep(bench)
	equal(GymClub.best("bench"), 135.0, "on the board")
	bench.lift.leave()
	var state: Variant = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.restore(state)
	equal(bench.bar.total(), 135.0, "on the bar after a save")
	_find(bench, "Take off the 45").use(game.player)
	equal(_held(), "gym_plate:45", "taken off")
	_find(tree, "Hang up the 45").use(game.player)
	equal(_held(), "", "hung up")


func test_gym_training_machines() -> void:
	await _go(19, Vector2(2.0, 6.7), -PI / 2.0)
	for id: String in ["S1TrainingPulldown", "S1TrainingLegPress", "S1TrainingPullUp", "S1TrainingRack"]:
		var machine := _prop(id) as GymLift
		machine.lift.use(game.player)
		await get_tree().create_timer(0.7).timeout
		await _one_rep(machine)
		machine.lift.leave()
	var pulldown := _prop("S1TrainingPulldown") as GymStack
	var was := pulldown.pinned
	game.player.place(Vector3(4.75, Building.elevation(19) + 0.03, 7.25))
	await get_tree().create_timer(0.6).timeout
	await use(_find(pulldown, "Move the pin"), "the stack")
	check(pulldown.pinned != was, "the pin did not move")


func test_gym_training_things_to_hold() -> void:
	await _go(19, Vector2(-3.0, 4.0))
	var rack := _prop("S1TrainingDumbbells")
	_find(rack, "Pick up the 25").use(game.player)
	equal(_held(), "gym_dumbbell:25", "in the hands")
	var item := Hands.of(game.player).item
	item.on_use.call(game.player)
	await get_tree().create_timer(0.4).timeout
	check((item as GymRack.Exercise)._arms[0].position.y > 0.1, "the dumbbells did not come up")
	_find(rack, "Put back the 25").use(game.player)
	equal(_held(), "", "put back")
	_find(_prop("S1TrainingBells"), "Pick up the 35").use(game.player)
	equal(_held(), "gym_kettlebell:35", "in the hands")
	Hands.of(game.player).discard()
	# A ball thrown at the floor comes back up.
	game.player.place(Vector3(0.5, Building.elevation(19) + 0.03, 11.6), -PI / 2.0, -1.2)
	await settle()
	_find(_prop("S1TrainingBalls"), "Pick up the 8").use(game.player)
	Hands.of(game.player).item.on_use.call(game.player)
	equal(_held(), "", "thrown")
	var ball := game.floors.floor_root.find_children("*", "GymMedicineBall", true, false)[0] as GymMedicineBall
	await wait_until(func() -> bool: return ball._bounces > 0 and ball.linear_velocity.y > 0.5, 3.0, "a bounce")
	ball._handle.use(game.player)
	equal(_held(), "gym_ball:8", "caught")
	var towels := _prop("S1TrainingTowels")
	_find(towels, "Take the spray").use(game.player)
	game.player.pitch = -1.3
	await settle()
	Hands.of(game.player).item.on_use.call(game.player)
	equal(get_tree().get_nodes_in_group(&"gym_drops").size(), 1, "wet spots")
	_find(towels, "Take a towel").use(game.player)
	Hands.of(game.player).item.on_use.call(game.player)
	equal(get_tree().get_nodes_in_group(&"gym_drops").size(), 0, "wet spots after wiping")


func test_gym_training_small_machines() -> void:
	await _go(19, Vector2(5.5, 3.5))
	var scale := _prop("S1TrainingScale")
	var step := _find(scale, "Step on") as PropStation
	step.use(game.player)
	scale.set(&"big", 3)
	scale.set(&"small", 1)
	await wait_until(func() -> bool: return Captions.showing(self).contains("151"), 8.0, "the beam to level")
	step.leave()
	var radio := _prop("S1TrainingRadio")
	_find(radio, "Turn on").use(game.player)
	check(bool(radio.call(&"capture")), "the radio is off")
	_find(radio, "Turn off").use(game.player)
	_find(_prop("S1TrainingFountain"), "Drink").use(game.player)
	_find(_prop("S1TrainingChalk"), "Chalk").use(game.player)
	check(GymLift.is_chalked(), "no chalk")
	for id: String in ["S1TrainingBelt"]:
		var one := _find(_prop(id), "Lean") as PropStation
		one.use(game.player)
		await get_tree().create_timer(0.3).timeout
		one.pressed.emit(_action(&"forward"))
		equal(int(_prop(id).get(&"level")), 2, "the belt's setting")
		one.leave()
		equal(int(_prop(id).get(&"level")), 0, "the belt after leaving")
	await _go(20, Vector2(0, 3))
	var bell := _prop("S2TrainingBell")
	_find(bell, "Interval bell: off").use(game.player)
	_find(bell, "Interval bell: every 30").use(game.player)
	_find(_prop("S2TrainingBatonNear"), "Take the baton").use(game.player)
	_find(_prop("S2TrainingBatonFar"), "Hand in").use(game.player)
	check(bool(_prop("S2TrainingBatonFar").call(&"capture")), "no baton at the far side")
	_find(_prop("S2TrainingWatch"), "Take the stopwatch").use(game.player)
	Hands.of(game.player).item.on_use.call(game.player)
	await get_tree().create_timer(0.3).timeout
	check(float(Hands.of(game.player).item.get(&"time")) > 0.1, "the stopwatch stands still")
	_find(_prop("S2TrainingWatch"), "Hang up").use(game.player)
	var board := _find(_prop("S2TrainingBalance"), "Step on") as PropStation
	board.use(game.player)
	await get_tree().create_timer(1.0).timeout
	board.leave()
	var glass := _find(_prop("S2TrainingTelescope"), "Look") as PropStation
	glass.use(game.player)
	await get_tree().create_timer(0.6).timeout
	glass.leave()


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_gym_training_cardio() -> void:
	await _go(20, Vector2(-3, 8.9))
	var warm := _prop("S2TrainingRun1") as GymTreadmill
	check(warm.speed > 2.0, "the end treadmill was not left running")
	_find(warm, "Feel the rail").use(game.player)
	_find(warm, "Stop the belt").use(game.player)
	await wait_until(func() -> bool: return warm.speed == 0.0 and not warm.is_processing(), 4.0, "the belt to stop")
	var mill := _prop("S2TrainingRun2") as GymTreadmill
	mill._station.use(game.player)
	for i: int in 40:
		mill._station.pressed.emit(_action(&"forward"))
	equal(mill.wanted, GymTreadmill.TOP_SPEED, "as fast as it goes")
	mill._station.pressed.emit(_key(KEY_2))
	check(mill.scenic, "no scenic route")
	await wait_until(func() -> bool: return not mill._station.in_use(), 25.0, "the treadmill to win")
	var bike := _prop("S2TrainingBike1") as GymBike
	bike._station.use(game.player)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return bike.speed > 10.0, 8.0, "the wheel to turn")
	Input.action_release(&"forward")
	bike._station.leave()
	var climber := _prop("S2TrainingClimber") as GymClimber
	climber._station.use(game.player)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return climber.level() == 21, 8.0, "a floor to go by")
	Input.action_release(&"forward")
	climber._station.leave()
	equal(climber.name_of(30), "NOT VISITED", "level 30 on the climber before a visit")
	Facts.announce(&"floor_entered", "30")
	equal(climber.name_of(30), "CORPORATE OFFICE", "level 30 on the climber")
	equal(climber.name_of(82), "ROOF", "the roof on the climber")


## A steady oarsman comes in close to Tomi's time, and a hasty one does not.
func test_gym_training_rowing() -> void:
	await _go(20, Vector2(-4, 6.7))
	var rower := _prop("S2TrainingRow1") as GymRower
	rower._station.use(game.player)
	await get_tree().create_timer(0.4).timeout
	Engine.time_scale = 6.0
	while not rower._done and rower.clock < 200.0:
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return rower.reach >= 1.0, 8.0, "the end of the pull")
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return rower.reach <= 0.0, 8.0, "the slide back")
	Engine.time_scale = 1.0
	check(rower._done, "never finished")
	check(rower.clock > 82.0 and rower.clock < 98.0, "500 meters took %.1f" % rower.clock)
	equal(GymClub.best("row_500"), rower.clock, "on the board")


## Stands all round everything usable of this area and looks at it, as players do.
func test_gym_training_everything_is_in_reach() -> void:
	await _go(19, Vector2(0, 4))
	var space := game.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = 1.6
	for prop: Node in game.floors.floor_root.find_children("S?Training*", "", true, false):
		var ground := Building.elevation(19 if String(prop.name).begins_with("S1") else 20)
		for node: Node in prop.find_children("*", "Interactable", true, false):
			var thing := node as Interactable
			if not thing.enabled:
				continue
			var shapes := thing.find_children("*", "CollisionShape3D", true, false)
			var middle := (shapes[0] as Node3D).global_position
			var found := false
			for i: int in 72:
				var way: Vector2 = Vector2.from_angle(i * TAU / 24.0) * [0.75, 1.1, 1.5][i / 24]
				var feet := Vector3(middle.x + way.x, ground, middle.z + way.y)
				var room := PhysicsShapeQueryParameters3D.new()
				room.shape = body
				room.collision_mask = 1
				room.transform.origin = feet + Vector3.UP * 0.95
				if not space.intersect_shape(room, 1).is_empty():
					continue
				var eye := feet + Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)
				var layers := 1 | Interactable.LAYER | (Seat.SEAT_LAYER if thing is Seat else 0) # As Player._find_target does.
				var query := PhysicsRayQueryParameters3D.create(eye, eye + (middle - eye).normalized() * Player.REACH, layers)
				query.collide_with_areas = true
				if space.intersect_ray(query).get("collider") == thing:
					found = true
					break
			check(found, "%s: nobody can point at '%s'" % [prop.name, thing.prompt])
