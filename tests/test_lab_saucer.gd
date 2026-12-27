extends LabSuite
## The craft in the secret lab: its room, flying it over the city, and coming home.

const STEP := 1.0 / 30.0
const SEAT := Vector3(0, 1.4, 0.15) ## Where one stands to sit down, from the craft's middle.


func _craft() -> LabSaucerCraft:
	return await enter("SaucerCraft") as LabSaucerCraft


## Sits down and is handed the craft outside the bay, with the test keeping the time.
func _fly() -> LabSaucerCraft:
	var craft := await _craft()
	await stand(craft, SEAT)
	await use(craft.seat, "the seat")
	check(craft.seat.in_use(), "nobody is sitting")
	craft.map.wait()
	craft.flight.set_process(false)
	craft.flight._door = true # The doors keep the engine's time, not the test's.
	_run(craft, 14.0, func() -> bool: return craft.flight.state == LabSaucerFlight.FLYING)
	equal(craft.flight.state, LabSaucerFlight.FLYING, "state after leaving")
	return craft


func _run(craft: LabSaucerCraft, seconds: float, until := Callable()) -> void:
	for i: int in ceili(seconds / STEP):
		if craft.seat.player == null or (until.is_valid() and until.call()):
			return
		craft.flight._process(STEP)


## Pushes the craft as a player would, without the keys.
func _push(craft: LabSaucerCraft, seconds: float, push: Vector2, climb := 0.0, hurry := false) -> void:
	for i: int in ceili(seconds / STEP):
		craft.flight._fly(STEP, push, climb, hurry)
		craft.flight._place()
		craft.flight._tick_outside(STEP)


func _shown(craft: LabSaucerCraft) -> int:
	return craft.get_parent().get_children().filter(func(node: Node) -> bool: return node is Node3D and (node as Node3D).visible).size() \
			+ game.floors.floor_root.get_node(^"Generated/Walls").get_children().filter(func(node: Node) -> bool: return (node as Node3D).visible).size()


func test_lab_saucer_is_walked_into() -> void:
	var craft := await _craft()
	await stand(craft, Vector3(0, 0, 6.0))
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return craft.to_local(game.player.global_position).z < 1.0, 6.0, "the way up the ramp")
	Input.action_release(&"forward")
	check(absf(craft.to_local(game.player.global_position).y - LabSaucerMesh.FLOOR_Y) < 0.05, "not on the cabin's floor")
	check(craft.holds(game.player.global_position), "the craft does not know somebody is in it")
	check(not game.player.test_move(game.player.global_transform, Vector3.UP * 0.4), "no headroom")


func test_lab_saucer_goes_out_and_comes_home() -> void:
	var craft := await _craft()
	var heard: Array = []
	lab().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what in [&"door_wanted", &"flight"]:
			heard.append([what, about.values()[0]]))
	await stand(craft, SEAT)
	var body := game.player.global_position
	var before := _shown(craft)
	await use(craft.seat, "the seat")
	equal(heard, [[&"door_wanted", true]], "news on sitting down")
	craft.map.wait()
	await wait_until(func() -> bool: return craft.flight.state == LabSaucerFlight.FLYING, 45.0, "the way out")
	check(craft.flight.at.z < -35.0, "not outside")
	check(_shown(craft) < before / 2, "the floor is still drawn")
	check(craft.flight.tower.visible and craft.flight.tower.card.visible, "no tower to come back to")
	check(game.player.global_position.distance_to(body) < 0.05, "the body left the cabin")
	check(not lab().has_stamp("flight"), "stamped before coming back")
	craft.flight.go_home()
	await wait_until(func() -> bool: return craft.flight.state == LabSaucerFlight.HOME, 60.0, "the way home")
	check(game.player.station == null, "still seated")
	check(craft.body.position.length() < 0.1, "the craft is not back in its place")
	equal(_shown(craft), before, "pieces of the floor to be seen")
	check(not craft.flight.tower.visible, "the tower's outside is still there")
	check(lab().has_stamp("flight"), "no stamp")
	equal(heard, [[&"door_wanted", true], [&"flight", true], [&"door_wanted", true], [&"door_wanted", false], [&"flight", false]], "all the news")
	equal((game.get_node(^"Ambience") as Node).process_mode, Node.PROCESS_MODE_INHERIT, "the building's sounds")


func test_lab_saucer_can_be_left_at_any_moment() -> void:
	var craft := await _craft()
	await stand(craft, SEAT)
	var before := _shown(craft)
	var body := game.player.global_position
	for wait: float in [0.5, 3.0, 6.5, 12.0]:
		await use(craft.seat, "the seat after %s seconds" % wait)
		craft.map.wait()
		await get_tree().create_timer(wait).timeout
		await press(&"leave")
		check(craft.flight.state == LabSaucerFlight.HOME, "still away after %s" % wait)
		equal(_shown(craft), before, "the floor after %s seconds" % wait)
		equal(craft.hatch, 1.0, "the hatch")
		check(craft.body.position.length() < 0.1, "the craft stayed out")
		await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(body) < 2.0, 3.0, "the eyes to come back")
		await get_tree().create_timer(0.8).timeout # They settle.


func test_lab_saucer_waits_for_a_shut_door() -> void:
	var craft := await _craft()
	var door := StaticBody3D.new()
	Blocks.add_shape(door, "Shape", Vector3(12, 7, 0.3), Vector3.ZERO)
	craft.add_child(door)
	door.position = Vector3(0, 3.2, -6.4)
	await stand(craft, SEAT)
	await use(craft.seat, "the seat")
	craft.map.wait()
	await get_tree().create_timer(9.0).timeout
	equal(craft.flight.state, LabSaucerFlight.WAKING, "state behind a shut door")
	lab().tell(&"door", {"open": true})
	await wait_until(func() -> bool: return craft.flight.is_away(), 1.0, "leaving once it is open")
	craft.seat.leave()


func test_lab_saucer_flies_as_asked_and_stays_in_the_city() -> void:
	var craft := await _fly()
	var flight := craft.flight
	flight.at = Vector3(200, 300, -1200)
	flight.speed = Vector3.ZERO
	flight.aim = Vector2.ZERO
	_push(craft, 3.0, Vector2(0, -1))
	check(flight.speed.z < -30.0, "forward is not north: %s" % flight.speed)
	_push(craft, 3.0, Vector2(0, -1), 0.0, true)
	check(flight.speed.length() > 120.0, "no burst: %s" % flight.speed)
	_push(craft, 9.0, Vector2.ZERO)
	check(flight.speed.length() < 1.0, "it does not hover: %s" % flight.speed)
	var high := flight.at.y
	_push(craft, 2.0, Vector2.ZERO, 1.0)
	check(flight.at.y > high + 15.0, "no climbing")
	_push(craft, 1.5, Vector2(1, 0))
	check(flight.lean.y < -0.05, "it does not bank: %s" % flight.lean)
	# Up, out and away, for a long time.
	_push(craft, 30.0, Vector2.ZERO, 1.0, true)
	check(flight.at.y < LabSaucerFlight.CEILING + 1.0, "through the ceiling")
	_push(craft, 60.0, Vector2(0, -1), 0.0, true)
	check(LabSaucerFlight.LIMITS.grow(700.0).has_point(Vector2(flight.at.x, flight.at.z)), "lost at %s" % flight.at)
	_push(craft, 12.0, Vector2.ZERO, -1.0, true)
	check(flight.at.y > 1.0, "underground")


func test_lab_saucer_never_ends_up_in_a_building() -> void:
	var craft := await _fly()
	var flight := craft.flight
	seed(51)
	for run: int in 24:
		var where := Vector2(randf_range(-600, 1500), randf_range(-100, 1700))
		flight.at = Vector3(where.x, 480, where.y)
		flight.speed = Vector3.ZERO
		flight.aim = Vector2(randf_range(-PI, PI), randf_range(-0.7, -0.2))
		for i: int in 8:
			_push(craft, 1.0, Vector2(randf_range(-0.5, 0.5), -1), 0.0, i % 2 == 0)
			var roof := craft.map.height_at(flight.at.x, flight.at.z)
			check(flight.at.y > roof - 1.0, "inside a building at %s, roof %.0f" % [flight.at, roof])
	check(flight.bumps > 5, "it never touched anything: %d" % flight.bumps)
	check(craft.map.height_at(502, 1921) > 300.0, "the Empire State Building is missing")
	check(craft.map.height_at(0, 0) > 300.0, "the tower is missing")


func test_lab_saucer_finds_its_way_home_from_everywhere() -> void:
	var craft := await _fly()
	for from: Vector3 in [Vector3(502, 60, 1700), Vector3(-1376, 20, 918), Vector3(1700, 40, 300), Vector3(60, 25, 40), Vector3(100, 90, -2600), Vector3(-9, 500, 200)]:
		if craft.seat.player == null:
			await stand(craft, SEAT)
			await use(craft.seat, "the seat again")
			_run(craft, 14.0, func() -> bool: return craft.flight.state == LabSaucerFlight.FLYING)
		craft.flight.at = from
		craft.flight.speed = Vector3.ZERO
		craft.flight.go_home()
		var way: Array[Vector3] = []
		for i: int in 90 * 30:
			if craft.seat.player == null:
				break
			craft.flight._process(STEP)
			if craft.flight.state == LabSaucerFlight.DOCKING:
				way.append(craft.flight.at)
		check(craft.seat.player == null, "never home from %s, now %s" % [from, craft.flight.at])
		for at: Vector3 in way: # Through the opening and not the wall beside it.
			if absf(at.z + 15.0) < 5.0:
				check(at.x > -9.8 and at.x < -8.2 and at.y > 205.8 and at.y < 207.6, "the bay is missed at %s" % at)
		craft.seat.leave()
		await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(game.player.global_position) < 2.0, 3.0, "the eyes")


func test_lab_saucer_beam_lifts_things_and_presses_the_lawn() -> void:
	var craft := await _fly()
	var flight := craft.flight
	flight.at = Vector3(-3, 45, 800)
	flight.speed = Vector3.ZERO
	flight.switch_beam()
	_push(craft, 8.0, Vector2.ZERO)
	check(flight.beam.foot.y < 1.0, "the beam does not reach the street")
	check(flight.beam.held > 5, "nothing rises: %d" % flight.beam.held)
	flight.switch_beam()
	_push(craft, 25.0, Vector2.ZERO)
	equal(flight.beam.held, 0, "things left in the air")
	flight.at = Vector3(80, 40, -640)
	flight.switch_beam()
	_push(craft, 5.0, Vector2.ZERO)
	equal(flight.marks.figures.size(), 1, "figures after holding still")
	_push(craft, 5.0, Vector2(1, 0))
	check(flight.marks.trail.size() > 40, "no trail: %d" % flight.marks.trail.size())
	_push(craft, 8.0, Vector2.ZERO)
	equal(flight.marks.figures.size(), 2, "figures after the second stop")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(lab().capture()))
	equal((kept.saucer.figures as Array).size(), 2, "figures in the save")
	# Back on another day.
	craft.seat.leave()
	game.floors.capture()
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	craft = await _craft()
	await physics_frames(3)
	check(craft.flight.marks != null, "the lawn forgot")
	equal(craft.flight.marks.figures.size(), 2, "figures after coming back")


func test_lab_saucer_signals_answer_and_come_along() -> void:
	var craft := await _fly()
	var flight := craft.flight
	flight.speed = Vector3.ZERO
	var first: Vector3 = LabSaucerSignals.PLACES[0].at
	flight.at = first + Vector3(300, 60, 0)
	_push(craft, 1.0, Vector2.ZERO)
	check(flight.signals.volume > 0.2, "a signal near by is silent")
	equal(LabSaucerSignals.finds(lab()).size(), 0, "found from afar")
	for place: Dictionary in LabSaucerSignals.PLACES:
		flight.at = (place.at as Vector3) + Vector3(20, 60, 0)
		flight.speed = Vector3.ZERO
		_push(craft, 0.3, Vector2.ZERO)
		check(LabSaucerSignals.is_found(lab(), place.id), "%s does not answer" % place.id)
		check(Captions.showing(craft).begins_with(place.line), "it says \"%s\"" % Captions.showing(craft))
		check(Captions.showing(craft).contains("%d of %d" % [LabSaucerSignals.finds(SecretLab.of(craft)).size(), LabSaucerSignals.PLACES.size()]), "the count is not told")
	check(flight._escort_node.visible, "nobody came along")
	equal(LabSaucerSignals.finds(lab()).size(), 8, "finds")


func test_lab_saucer_lights_windows_behind_it() -> void:
	var craft := await _fly()
	craft.flight.at = Vector3(39, 30, 900)
	craft.flight.speed = Vector3.ZERO
	craft.flight.aim = Vector2.ZERO
	_push(craft, 4.0, Vector2(0, -1))
	check(craft.flight.windows.lit > 20, "windows lit: %d" % craft.flight.windows.lit)


func test_lab_saucer_room_minds_being_touched() -> void:
	var craft := await _craft()
	var cabin := craft.cabin
	await stand(craft, Vector3(-1.75, 1.4, -1.5))
	await use(cabin.hollows[1], "a hollow")
	await use(cabin.hollows[2], "the next hollow")
	equal(cabin.tune, [1, 2] as Array[int], "the tune")
	await wait_until(func() -> bool: return not cabin._answer.is_empty(), 4.0, "an answer")
	equal(cabin._answer, [2, 2] as Array[int], "the answer")
	await wait_until(func() -> bool: return cabin._playing.is_empty(), 4.0, "the end of it")
	cabin.touch(2)
	cabin.touch(2)
	await wait_until(func() -> bool: return cabin.buds[0].is_open, 4.0, "the buds, for its own tune")
	await stand(craft, Vector3(0.75, 1.4, -1.5))
	craft.map.wait()
	await use(cabin.dish, "the dish")
	await wait_until(func() -> bool: return cabin._up > 0.9, 5.0, "the city in the dish")
	check(cabin.relief.visible, "no city")
	await stand(craft, Vector3(2.4, 1.4, -0.9))
	await use(cabin.pane, "the wall")
	check(cabin.see_through, "the wall stays")
	for i: int in 3:
		var bud := cabin.buds[i]
		var at := bud.root.position
		await stand(craft, Vector3(at.x, 1.4, at.z) - Vector3(at.x, 0, at.z).normalized() * 1.0)
		await look_at_point(bud.handle.global_position)
		await wait_until(func() -> bool: return bud.handle.enabled, 5.0, "bud %d to open" % i)
		await use(bud.handle, "what is in bud %d" % i)
		check(bud.act > 0.0, "nothing happens in bud %d" % i)
	cabin.bead.use(game.player) # It moves about too much to be looked at in a test.
	equal(cabin.friend, 1, "the bead")
	var state: Dictionary = JSON.parse_string(JSON.stringify(craft.capture()))
	cabin.raised = false
	cabin.see_through = false
	craft.restore(state)
	check(cabin.raised and cabin.see_through, "the room forgot")


func test_lab_saucer_other_seats() -> void:
	var craft := await _craft()
	await stand(craft, Vector3(-1.3, 1.4, 0.1))
	await use(craft.cabin.big_seat, "the seat that is too large")
	check(game.player.seat == craft.cabin.big_seat, "not sitting")
	await wait_until(func() -> bool: return craft.cabin._stars > 0.9, 5.0, "stars")
	game.player.stand()
	await get_tree().create_timer(0.8).timeout
	await stand(craft, Vector3(1.4, 1.4, 0.1))
	await use(craft.cabin.small_seat, "the seat that is too small")
	check(game.player.seat == craft.cabin.small_seat, "not sitting on the small one")
	game.player.stand()
	await get_tree().create_timer(0.8).timeout


func test_lab_saucer_feels_the_field() -> void:
	var craft := await _craft()
	await stand(craft, Vector3(0, 0, 6.0))
	await get_tree().create_timer(1.0).timeout
	var before := craft.awake
	lab().tell(&"field", {"on": true})
	await get_tree().create_timer(4.0).timeout
	check(craft.awake > before + 0.2, "no brighter")
	check(craft.body.position.y > 0.03, "no lighter on its legs")
	lab().tell(&"field", {"on": false})
	await get_tree().create_timer(6.0).timeout
	check(craft.body.position.y < 0.02, "it stays up")
