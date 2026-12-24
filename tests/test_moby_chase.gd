extends MobySuite
## The chase of the white whale: lowering, the three days, and coming back.

const STEP := 1.0 / 20.0


func _boat() -> MobyChaseBoat:
	return await enter("ChaseBoat", 2) as MobyChaseBoat


## Goes on deck, looks at the boat and uses it, then skips the way down.
func _put_out() -> MobyChaseBoat:
	var boat := await _boat()
	await stand(boat, Vector3(0, 0, -1.2))
	await use(boat.seat, "the south whaleboat")
	check(boat.seat.in_use(), "the station is in use")
	boat._since = MobyChaseBoat.LOWERS
	await wait_until(func() -> bool: return boat.hunt != null, 3.0, "the open sea")
	boat.set_process(false) # The tests keep the time themselves.
	return boat


func _shown() -> Array:
	var out := []
	for path: NodePath in MobyChaseBoat.PUT_AWAY:
		out.append((game.get_node(path) as Node3D).visible)
	out.append((game.get_node(^"Sky") as WorldEnvironment).environment)
	out.append(get_viewport().use_occlusion_culling)
	out.append(game.get_node(^"Ambience").process_mode)
	return out


func _run(hunt: MobyChaseHunt, seconds: float) -> void:
	for i: int in ceili(seconds / STEP):
		hunt.tick(STEP)


func test_lowering_is_ridden_down_and_left_at_any_moment() -> void:
	var boat := await _boat()
	var before := _shown()
	var heard: Array[StringName] = []
	ship().news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what in [&"lowered", &"returned"]: # The rest of the floor has news of its own.
			heard.append(what))
	await stand(boat, Vector3(0, 0, -1.2))
	var body := game.player.global_position
	look_at_point(boat.to_global(Vector3(0, 1.0, 0)))
	await physics_frames(3)
	equal(game.player.target, boat.seat, "what E would use")
	await press(&"interact")
	check(boat.seat.in_use(), "E lowers the boat")
	var high := boat.seat.view.global_position.y
	await wait_until(func() -> bool: return boat._since > 2.5, 6.0, "the way down")
	check(boat.seat.view.global_position.y < high - 0.4, "the eyes go down with her")
	await press(&"leave")
	check(not boat.seat.in_use() and boat.hunt == null, "Esc on the way down")
	equal(_shown(), before, "the building after the first try")
	# And all the way, with nothing skipped.
	await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(body) < 1.7, 3.0, "the player's eyes to come back")
	await use(boat.seat, "the boat again")
	await wait_until(func() -> bool: return boat.hunt != null, 12.0, "the open sea")
	check(not (game.get_node(^"Floors") as Node3D).visible, "the building is put away")
	check(not get_viewport().use_occlusion_culling, "nothing hides the sea")
	check(boat.seat.view.global_position.y < -100.0, "the sea lies far below the building")
	await wait_until(func() -> bool: return boat._white.color.a < 0.05, 6.0, "the mist to clear")
	check(body.distance_to(game.player.global_position) < 0.1, "the body stays on deck")
	await press(&"leave")
	await physics_frames(3)
	equal(_shown(), before, "the building afterwards")
	check(game.get_node_or_null(^"ChaseWorld") == null, "the sea is gone")
	equal(heard, [&"lowered", &"returned", &"lowered", &"returned"] as Array[StringName], "the news")
	await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(body) < 2.0, 3.0, "the player's eyes to come home")


func test_every_day_can_be_played_and_is_remembered() -> void:
	var boat := await _put_out()
	var hunt := boat.hunt
	var over := [false]
	hunt.over.connect(func() -> void: over[0] = true)
	hunt.pilot = true
	for day: int in [1, 2, 3]:
		equal(hunt.day, day, "the day")
		var seen: Array[StringName] = []
		var spent := 0.0
		var nearest := INF
		while hunt.day == day and not over[0] and spent < 400.0:
			if hunt.beat not in seen:
				seen.append(hunt.beat)
				if hunt.beat == &"night":
					check(MobyChaseBoat.is_done(self, day), "day %d is kept once the night has come" % day)
			hunt.tick(STEP)
			spent += STEP
			nearest = minf(nearest, hunt.him.distance_to(hunt.at))
			if hunt.beat == &"night" and hunt.t > 3.0:
				hunt.pull()
		equal(seen, hunt.beats(day), "what happens on day %d" % day)
		check(nearest < 16.0, "he comes near on day %d" % day)
		check(spent > 90.0 and spent < 260.0, "day %d lasts %.0f seconds" % [day, spent])
	check(over[0] and MobyChaseBoat.is_done(self, 3), "the Rachel ends it")
	check(ship().has_logged("chase"), "it is in the log")
	boat.set_process(true)
	await wait_until(func() -> bool: return not boat.seat.in_use(), 3.0, "the way back aboard")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(ship().capture()))
	ship().restore(kept)
	check(MobyChaseBoat.is_done(self, 2) and MobyChaseBoat.next_day(self) == 1, "a save keeps the days")


func test_idle_player_is_carried_through() -> void:
	# Nobody can be stuck: hands in the lap, every day still ends.
	var boat := await _put_out()
	var hunt := boat.hunt
	for day: int in [1, 2, 3]:
		hunt.start(day)
		var ended := [false]
		var note := func(_day: int) -> void: ended[0] = true
		hunt.day_done.connect(note)
		var spent := 0.0
		while not ended[0] and spent < 420.0:
			hunt.tick(STEP)
			spent += STEP
		check(ended[0], "day %d ends by itself, not stuck at %s" % [day, hunt.beat])
		hunt.day_done.disconnect(note)


func test_pulling_in_time_and_steering() -> void:
	var boat := await _put_out()
	var hunt := boat.hunt
	hunt.start(1)
	_run(hunt, 6.0)
	var idle := hunt.speed
	for i: int in 160:
		if hunt.stroke_phase() > 0.96 and hunt.zeal < 0.95:
			hunt.pull()
		hunt.tick(STEP)
	check(hunt.good_pulls >= 3, "%d good pulls" % hunt.good_pulls)
	check(hunt.speed > idle + 1.0, "pulling in time drives her: %.1f then %.1f" % [idle, hunt.speed])
	var was := hunt.yaw
	hunt.tiller = 1.0
	_run(hunt, 2.0)
	check(wrapf(hunt.yaw - was, -PI, PI) < -0.15, "D turns her to starboard")
	hunt.tiller = -1.0
	was = hunt.yaw
	_run(hunt, 3.0)
	check(wrapf(hunt.yaw - was, -PI, PI) > 0.15, "A turns her to port")
	# The keys arrive too.
	boat._since = 0.0
	boat.set_process(true)
	var pulls := hunt.pulls
	await press(&"fire")
	check(hunt.pulls > pulls, "Space pulls")


func test_iron_glances_or_is_taken() -> void:
	var boat := await _put_out()
	var hunt := boat.hunt
	hunt.jump(2, &"dart", 0.2)
	hunt.gaze = Basis.from_euler(Vector3(0.9, hunt.yaw, 0)) # At the sky
	hunt.held = true
	_run(hunt, 0.8)
	check(hunt.raised > 0.9, "holding raises the iron")
	hunt.held = false
	hunt.tick(STEP)
	check(hunt.iron_flies, "letting go darts it")
	var left := hunt.irons_left
	_run(hunt, 6.0)
	check(not hunt.fast and hunt.beat == &"dart", "a miss is only a miss")
	check(hunt.iron.visible and hunt.irons_left != left, "there is another iron")
	# Now a fair one, as he goes by.
	hunt.jump(2, &"dart", 0.2)
	var tries := 0
	while hunt.beat == &"dart" and tries < 900:
		var aim := hunt._aim_at(hunt.whale.point(Vector3(0, 0.8, 0)))
		hunt.gaze = Basis.looking_at(aim)
		var off := (hunt.him - hunt.at).dot(hunt.his_ahead())
		hunt.held = off < -1.0
		hunt.tick(STEP)
		tries += 1
	equal(hunt.beat, &"line", "after a hit")
	check(hunt.fast, "he is fast to the line")
	hunt.go(&"line")
	hunt.pull()
	_run(hunt, 0.2)
	check((hunt.days[2] as MobyChaseDayTwo)._heat < 0.4, "water cools the line")


func test_riding_bailing_and_cutting() -> void:
	var boat := await _put_out()
	var hunt := boat.hunt
	hunt.jump(2, &"ride", 8.0)
	hunt.pilot = false
	hunt.rig.water = 0.5
	hunt.pull()
	hunt.tick(STEP)
	check(hunt.rig.water < 0.45, "Space bails")
	hunt.jump(2, &"snarl", 2.0)
	check(hunt.fast, "he still tows her")
	hunt.pull()
	hunt.tick(STEP)
	check(not hunt.fast and hunt.beat == &"quiet", "Space cuts the line")


func test_things_in_the_boat() -> void:
	var boat := await _put_out()
	var hunt := boat.hunt
	hunt.jump(1, &"wait", 1.0)
	for id: StringName in MobyChaseRig.THINGS:
		var to := hunt.rig.transform * MobyChaseRig.THINGS[id] - hunt.mount.position
		hunt.gaze = Basis.looking_at(to)
		hunt.tick(STEP)
		equal(hunt._looked, id, "what is looked at")
		hunt.pull()
		hunt.tick(STEP)
		check(hunt._used.has(id), "%s can be used" % id)
	_run(hunt, 1.5)
	check(hunt._waif_up > 0.9, "the waif flies")


func test_sea_carries_the_boat() -> void:
	var boat := await _put_out()
	var hunt := boat.hunt
	for moment: Array in [[2, &"row", 10.0], [3, &"vortex", 12.0], [1, &"beside", 20.0]]:
		check(hunt.jump(moment[0], moment[1], moment[2]), "no moment %s" % moment[1])
		var floor_ := hunt.rig.transform.origin
		check(absf(floor_.y - boat.world.height(floor_.x, floor_.z)) < 0.9, "she floats at %s" % moment[1])
		check(hunt.mount.position.y > boat.world.height(hunt.mount.position.x, hunt.mount.position.z) + 0.2, "eyes above water at %s" % moment[1])


func test_slate_shows_and_chooses_the_day() -> void:
	var slate := await enter("ChaseSlate", 2) as MobyChaseSlate
	var choice := slate._choice
	ship().memory.erase("chase_done")
	ship().memory["chase_next"] = 1
	slate._show()
	check(not slate._whales[0].visible, "no whale yet")
	await stand(slate, Vector3(0.2, -1.1, 1.0))
	await use(choice, "the slate")
	equal(MobyChaseBoat.next_day(self), 2, "the day to lower for")
	var boat := await _put_out()
	equal(boat.hunt.day, 2, "the boat keeps to the slate")
	boat._on_day_done(2)
	check(slate._whales[1].visible and not slate._whales[0].visible, "a whale beside the second day")
	equal(MobyChaseBoat.next_day(self), 3, "the next day")
	await press(&"leave")


func test_words_are_all_there() -> void:
	var lines: Dictionary = Building.read_json("res://data/voices/moby_chase.json").lines
	for id: String in lines:
		check(ResourceLoader.exists("res://art/voices/moby_chase/%s.ogg" % id), "%s is not recorded" % id)
	var find := RegEx.create_from_string("\"((?:starbuck|stubb|ahab|ishmael|epilogue)_[a-z_]+)\"")
	for file: String in ["one", "two", "three"]:
		for found: RegExMatch in find.search_all(FileAccess.get_file_as_string("res://game/props/moby/chase_day_%s.gd" % file)):
			check(lines.has(found.get_string(1)), "no line called %s" % found.get_string(1))
