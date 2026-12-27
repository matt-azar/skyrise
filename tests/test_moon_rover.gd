extends MoonSuite
## Buttercup: climbing in, driving, leaping, the course, and what stays in the dust.


func _rover() -> MoonRover:
	return await enter("RoverBuggy") as MoonRover


func _course() -> MoonRoverCourse:
	return game.floors.floor_root.get_node(^"Generated/Props/RoverCourse") as MoonRoverCourse


func _trail() -> MoonRoverTrail:
	return game.floors.floor_root.get_node(^"Generated/Props/RoverTrail") as MoonRoverTrail


## Stands beside her and climbs in the way a person would.
func _climb_in(rover: MoonRover, side := 1.0) -> void:
	var at := rover.global_transform * Vector3(side * 1.75, 0, 0) - MoonBase.middle
	await stand_outside(at.x, at.z)
	await use(rover.get_node(^"Left" if side > 0.0 else ^"Right") as Interactable, "the seat")
	await physics_frames(3)


func test_moon_rover_drives_and_is_left() -> void:
	var rover := await _rover()
	var news: Array[StringName] = []
	base().news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	await _climb_in(rover)
	check(rover.driven(), "not in the driver's seat")
	var from := rover.global_position
	Input.action_press(&"forward")
	await physics_frames(240)
	var fast := rover.motion.speed
	check(fast > 5.0, "only %.1f m/s after four seconds" % fast)
	Input.action_press(&"left")
	var way := rover.global_basis.z
	await physics_frames(90)
	Input.action_release(&"left")
	Input.action_release(&"forward")
	check(way.cross(rover.global_basis.z).y > 0.2, "A does not turn her to the left")
	check(rover.global_position.distance_to(from) > 15.0, "she went nowhere")
	check(_trail().tracks_laid() > 30, "no tracks")
	await press(&"leave")
	await wait_until(func() -> bool: return not rover.driven(), 10.0, "stopping and getting out")
	await physics_frames(20)
	var who := game.player
	check(who.station == null, "still in the seat")
	check(who.global_position.distance_to(rover.global_position) < 4.0, "put down far away")
	check(who.global_position.y > MoonGround.height(who.global_position) - 0.1, "put down under the ground")
	check(news.count(&"rover") == 2, "no news of driving")
	check("rover" in base().entries, "not in the log")
	var kept: Variant = JSON.parse_string(JSON.stringify(rover.capture()))
	var there := rover.global_position
	rover.restore({"at": [0, 40]})
	rover.restore(kept)
	check(rover.global_position.distance_to(there) < 0.3, "she forgot where she was left")
	await _climb_in(rover)
	check(rover.driven(), "cannot get in again out there")
	rover.driver.leave()


func test_moon_rover_passenger_side() -> void:
	var rover := await _rover()
	await _climb_in(rover, -1.0)
	check(game.player.seat != null and not rover.driven(), "not in the passenger's seat")
	await get_tree().create_timer(0.8).timeout
	var lamps := rover.lamps_on
	(rover.find_child("SwitchTheHeadlamps", true, false) as Interactable).use(game.player)
	check(rover.lamps_on != lamps, "the switch does nothing")
	(rover.find_child("MoveToTheDriverSeat", true, false) as Interactable).use(game.player)
	await physics_frames(3)
	check(rover.driven() and game.player.seat == null, "did not slide over")
	await press(&"leave")
	await wait_until(func() -> bool: return not rover.driven(), 5.0, "getting out")
	await get_tree().create_timer(0.8).timeout # The eyes are back on their feet.
	await _climb_in(rover, -1.0)
	await get_tree().create_timer(0.6).timeout
	Input.action_press(&"back")
	await wait_until(func() -> bool: return game.player.seat == null, 2.0, "walking out")
	Input.action_release(&"back")
	await physics_frames(5)
	check((rover.get_node(^"Left") as Interactable).enabled and rover.collision_layer == 1, "she stayed open")


func test_moon_rover_goes_round_the_course() -> void:
	var rover := await _rover()
	var course := _course()
	var done: Array[float] = []
	var thumps: Array[float] = []
	course.finished.connect(func(seconds: float, _is_best: bool) -> void: done.append(seconds))
	base().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"thump":
			thumps.append(about.size))
	await _climb_in(rover)
	rover.pilot = course.guide.bind(rover)
	await wait_until(func() -> bool: return not done.is_empty(), 200.0, "a round of the course, at flag %d" % course._next)
	rover.pilot = Callable()
	if not done.is_empty():
		check(done[0] > 55.0 and done[0] < 150.0, "a round took %.1f s" % done[0])
	check("course" in base().entries, "not in the log")
	check(rover.leaps > 0, "no leaps in the craters")
	check(rover.global_basis.y.y > 0.5, "she is on her side")
	rover.driver.leave()
	await wait_until(func() -> bool: return not rover.driven(), 10.0, "getting out")
	var kept: Variant = JSON.parse_string(JSON.stringify(course.capture()))
	var best := course.best
	course.restore({})
	course.restore(kept)
	check(absf(course.best - best) < 0.001, "the course forgot the time")


func test_moon_rover_course_shows_the_way() -> void:
	await _rover()
	var course := _course()
	var lines := _trail().get_node_or_null(^"CourseLines") as MultiMeshInstance3D
	check(lines != null and lines.multimesh.visible_instance_count == course.gate_count() * (MoonRoverCourse.PIECES * 2 + MoonRoverCourse.ARROWS) + MoonRoverCourse.START, "no lines on the ground")
	check(course._places.size() > course.gate_count() * 2 + 20, "too few boards at the bends")
	course.begin_at(3)
	equal(course._numbers[0].text, "4", "the number on the next flags")
	var lamp := course._lamps[0].global_position
	check(absf(Vector2(lamp.x - course.gate_at(3).x, lamp.z - course.gate_at(3).z).length() - MoonRoverCourse.HALF) < 0.1, "the lamps are not at the next gate")
	var beyond := Vector3(sin(course.gate_yaw(4)), 0, cos(course.gate_yaw(4))) * 0.2
	course._on_moved(course.gate_at(4) - beyond, course.gate_at(4) + beyond)
	equal(course._told, 3, "the gate that was missed")
	equal(course.next_gate(), course.gate_at(3), "the next gate")
	course.stop()


## Into rocks, the base, craters and the limit from everywhere, at full speed.
func test_moon_rover_is_never_stuck() -> void:
	var rover := await _rover()
	await _climb_in(rover)
	var dice := RandomNumberGenerator.new()
	dice.seed = 69
	var spots: Array[Vector2] = [Vector2(-14, 24), Vector2(30, 0), Vector2(75, 109.5), Vector2(250, -100), Vector2(-60, -205), Vector2(-70, 122), Vector2(34, 118)]
	for i: int in 3:
		spots.append(Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(40, 250))
	for spot: Vector2 in spots:
		rover._rest_at(MoonBase.middle + Vector3(spot.x, 0, spot.y), dice.randf() * TAU)
		var swing := dice.randf_range(-0.25, 0.25)
		rover.pilot = func() -> Vector2: return Vector2(swing, -1.0)
		var highest := 0.0
		for i: int in 5:
			await physics_frames(60)
			highest = maxf(highest, rover.global_position.y - MoonGround.height(rover.global_position))
			check(rover.global_position.y > MoonGround.height(rover.global_position) - 0.6, "under the ground from %s" % spot)
		check(highest < 14.0, "%.1f m up from %s" % [highest, spot])
		var out := rover.global_position - MoonBase.middle
		check(Vector2(out.x, out.z).length() < 290.0, "past the limit from %s" % spot)
		# Back off, then forward with the wheels turned: she must get somewhere.
		var at := rover.global_position
		var moved := 0.0
		for turned: float in [0.6, -0.6]: # Beside a wall, only one way may lead out.
			if moved > 2.5:
				break
			rover.pilot = func() -> Vector2: return Vector2(turned, 1.0)
			await physics_frames(130)
			moved = maxf(moved, at.distance_to(rover.global_position))
			rover.pilot = func() -> Vector2: return Vector2(-turned, -1.0)
			await physics_frames(130)
			moved = maxf(moved, at.distance_to(rover.global_position))
		check(moved > 2.5, "stuck near %s, moved %.1f m" % [out, moved])
		check(rover.global_basis.y.y > 0.3, "on her side from %s" % spot)
	# In the Well: inside what stands at the bottom, on top of it, and straight into it.
	var bottom := MoonGround.place("well")
	for from: Vector3 in [Vector3.ZERO, Vector3.UP * 2.6, Vector3(0, 0, -14)]:
		rover.motion.take(MoonRoverMotion.parked(bottom + from, 0.0).translated(Vector3.UP * from.y))
		rover.pilot = func() -> Vector2: return Vector2(0, -1)
		await physics_frames(260)
		var there := rover.global_position
		# Either way out will do: what stands there may be right behind her.
		var moved := 0.0
		for way: float in [1.0, -1.0]:
			rover.pilot = func() -> Vector2: return Vector2(0.3 * way, way)
			for i: int in 3:
				await physics_frames(50)
				moved = maxf(moved, there.distance_to(rover.global_position))
		check(moved > 2.5, "held in the Well from %s, moved %.1f m" % [from, moved])
		check(rover.motion.is_clear(rover.motion.place()), "inside something in the Well from %s" % from)
	# And out over the rim.
	rover.motion.take(MoonRoverMotion.parked(bottom + Vector3(-5, 0, 0), -PI / 2.0))
	rover.pilot = func() -> Vector2: return Vector2(0, -1)
	await wait_until(func() -> bool: return bottom.distance_to(rover.global_position) > 30.0, 20.0, "driving out of the Well")
	# Upside down.
	rover.motion.take(Transform3D(Basis(Vector3.BACK, PI * 0.95), MoonGround.place("home_pad") + Vector3(18, 1.6, 10)))
	rover.pilot = func() -> Vector2: return Vector2.ZERO
	await wait_until(func() -> bool: return rover.global_basis.y.y > 0.9, 12.0, "righting herself")
	rover.pilot = Callable()
	rover.driver.leave()
	await wait_until(func() -> bool: return not rover.driven(), 10.0, "getting out")


func test_moon_rover_comes_back() -> void:
	var rover := await _rover()
	var board := game.floors.floor_root.get_node(^"Generated/Props/RoverBoard") as MoonRoverBoard
	rover._rest_at(MoonBase.middle + Vector3(60, 0, 90), 1.0)
	var button := board.find_children("*", "Interactable", true, false)[0] as Interactable
	var front := board.global_transform * Vector3(1.45, 0, 1.3) - MoonBase.middle
	await stand_outside(front.x, front.z)
	await use(button, "the box")
	check(rover.is_coming_back(), "nothing happened")
	await look_at_point(rover.home.origin)
	await physics_frames(240)
	check(not rover.is_home(), "she came while watched")
	await look_at_point(rover.home.origin + (game.player.global_position - rover.home.origin) * 5.0)
	await wait_until(rover.is_home, 5.0, "her coming back")


func test_moon_rover_boots_leave_prints() -> void:
	await _rover()
	await stand_outside(-22, 28)
	var trail := _trail()
	var before := trail.prints_made()
	game.player.yaw = 0.0
	Input.action_press(&"back")
	await physics_frames(180)
	Input.action_release(&"back")
	check(trail.prints_made() - before >= 4, "only %d prints" % (trail.prints_made() - before))
	before = trail.prints_made()
	Input.action_press(&"hop")
	await physics_frames(5)
	Input.action_release(&"hop")
	await wait_until(func() -> bool: return trail.prints_made() >= before + 2, 6.0, "landing on both feet")
	await stand_on(0, 4)
	before = trail.prints_made()
	Input.action_press(&"forward")
	await physics_frames(60)
	Input.action_release(&"forward")
	equal(trail.prints_made(), before, "prints on the suit room's floor")


func test_moon_rover_charges() -> void:
	var rover := await _rover()
	var charger := game.floors.floor_root.get_node(^"Generated/Props/RoverCharger") as MoonRoverCharger
	var front := charger.global_transform * Vector3(0.3, 0, 1.2) - MoonBase.middle
	await stand_outside(front.x, front.z)
	await use(charger._handle, "the cable")
	check(charger.is_plugged and charger._plug.visible and not charger._hose.visible, "not plugged in")
	await _climb_in(rover)
	check(not charger.is_plugged and charger._hose.visible, "the cable came along")
	rover.driver.leave()
	rover._rest_at(MoonBase.middle + Vector3(40, 0, 40), 0.0)
	charger._on_used(game.player)
	check(not charger.is_plugged, "a very long cable")
