extends TestSuite
## The hall of the jazz club: tables and their telephones, the follow spot, the dancing lesson,
## the drapes and the curtain, and what a raid changes.


func _enter(prop: String) -> Node3D:
	if game == null:
		await start_on(44)
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place on the plan, once the camera is back from anything.
func _stand(x: float, z: float, y := 0.0) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 3.0, "the camera to come back")
	game.player.place(game.floors.floor_root.to_global(Vector3(x, y + 0.02, z)))
	await physics_frames(3)


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


func _start(prop: Node3D, x: float, z: float) -> PropStation:
	await _stand(x, z)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, String(prop.name))
	equal(game.player.station, station, "station in use")
	return station


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func test_jazz_hall_tables_call_each_other() -> void:
	var table := await _enter("HallTable4") as LullHallTable
	var other := await _enter("HallTable11") as LullHallTable
	for i: int in range(1, 13):
		var one := await _enter("HallTable%d" % i) as LullHallTable
		equal(one.number, i, "number")
		check(one.get_node_or_null(^"Serve") is Marker3D, "table %d has nowhere to serve" % i)
	await _start(table, table.position.x - 1.0, table.position.z)
	await _key(KEY_1)
	await _key(KEY_1)
	await wait_until(func() -> bool: return other.is_ringing, 3.0, "table 11 to ring")
	await wait_until(func() -> bool: return not other.is_ringing, 8.0, "table 11 to answer")
	var voice := table.get_node(^"Voice") as Voice
	await wait_until(func() -> bool: return voice.line == "jazz_hall/table_11", 3.0, "Mr. Vane")
	await press(&"extra")
	check(not table.is_lifted, "the receiver was not put back")
	table.ring("call_bar")
	await _stand(table.position.x - 1.0, table.position.z)
	await use(table.get_node(^"Station") as Interactable, "the ringing telephone")
	await wait_until(func() -> bool: return voice.line == "jazz_hall/call_bar", 3.0, "the caller")
	await press(&"leave")
	# The lamp.
	await _stand(table.position.x - 1.0, table.position.z)
	await use(_handle(table, "Switch off"), "the lamp")
	check(not table.shines(), "the lamp is still on")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(table.capture()))
	table.light(true)
	table.restore(saved)
	check(not table.lit, "the lamp came back on")
	await use(_handle(table, "Take a sip"), "the drink")


func test_jazz_hall_spot_finds_somebody() -> void:
	var spot := await _enter("HallSpot") as LullHallSpot
	var station := await _start(spot, -10.55, 6.32)
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.0, "the station to be ready")
	await press(&"interact")
	check(spot.is_open, "the shutter is shut")
	await press(&"extra")
	equal(spot.gel, 1, "gel")
	var before := spot.pan
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(60, 0)
	Input.parse_input_event(motion)
	await physics_frames(2)
	check(spot.pan < before, "the mouse does not turn it")
	spot.aim_at(spot.microphone())
	await wait_until(func() -> bool: return spot.answered == "microphone", 4.0, "the microphone")
	check(Lull.of(spot).has_marked("spot"), "nothing chalked on the board")
	spot.aim_at(game.floors.floor_root.to_global(Vector3(-0.5, 0, 9.8)))
	await wait_until(func() -> bool: return spot.answered == "floor", 4.0, "the dance floor")
	var ball := await _enter("HallBall") as LullHallBall
	spot.aim_at(ball.to_global(Vector3(0, LullHallBall.HANG, 0)))
	await wait_until(func() -> bool: return spot.answered == "ball" and ball.struck > 0.9, 4.0, "the mirror ball")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(spot.capture()))
	await press(&"leave")
	equal(ball.struck, 0.0, "light left on the ball")
	var way := spot.pan
	spot.restore({})
	spot.restore(saved)
	check(is_equal_approx(spot.pan, way) and spot.gel == 1 and spot.is_open, "the spot forgot how it stood")


# At real speed: the band keeps the time of its recordings.
func test_jazz_hall_dancing_on_the_beat() -> void:
	var lesson := await _enter("HallLesson") as LullHallDance
	for which: int in 2:
		var station := await _start(lesson, -4.7, 7.2)
		await _key(KEY_1 if which == 0 else KEY_2)
		equal(lesson.dance, which, "dance")
		var band := LullBand.of(lesson)
		check(band != null and band.playing, "the band sat this one out")
		var steps: Array = LullHallDance.DANCES[which].steps
		var total: int = steps.size() * int(LullHallDance.DANCES[which].figures)
		var done := 0
		while lesson.dance >= 0 and done < total:
			var due := func() -> bool: return lesson.dance < 0 or (lesson.steps_done == done and float(lesson.get(&"_beat")) > float(lesson.call(&"_step_beat", done)) - 0.12)
			if not await wait_until(due, 8.0, "step %d" % done):
				return
			await press(LullHallDance.KEYS[int(steps[done % steps.size()][1])])
			done += 1
		await wait_until(func() -> bool: return not station.in_use(), 6.0, "the end of the dance")
		if band != null:
			equal(band.tune, LullHallDance.DANCES[which].tune, "the band's tune")
			band.stop()
		var id: String = LullHallDance.DANCES[which].id
		check(int(lesson.best.get(id, 0)) > total * 0.8, "%s: only %s of %d in time" % [id, lesson.best.get(id, 0), total])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(lesson.capture()))
	lesson.best = {}
	lesson.restore(saved)
	check(lesson.best.has("lindy"), "the best dance was forgotten")


func test_jazz_hall_dance_says_what_was_wrong() -> void:
	var lesson := await _enter("HallLesson") as LullHallDance
	lesson.dance = 0
	lesson.hits = 1
	lesson.steps_done = 2 # The third step is to the left, on beat 4. The second was forward, on beat 2.
	lesson.set(&"_beat", 3.0)
	lesson.set(&"_missed", true)
	check(not lesson.step(1), "a step far too early was taken")
	var station := lesson.get_node(^"Station") as PropStation
	check(station.hint.contains("1 of 2 in time") and station.hint.contains("Too early"), station.hint)
	lesson.step(0)
	check(station.hint.contains("Too late"), station.hint)
	lesson.step(3)
	check(station.hint.contains("Wrong step"), station.hint)
	lesson.dance = -1


func test_jazz_hall_drapes_curtain_and_ball() -> void:
	var drapes := await _enter("HallDrapes6") as LullHallDrapes
	await _stand(-5.4, 13.6, 0.3)
	var was := drapes.drawn
	await use(_handle(drapes, "Open" if was else "Close"), "the cord")
	equal(drapes.drawn, not was, "drapes")
	var saved: Variant = drapes.capture()
	drapes.pull()
	drapes.restore(saved)
	equal(drapes.drawn, not was, "drapes after a rest")
	var curtain := await _enter("HallCurtain") as LullHallCurtain
	var rope := await _enter("HallRope")
	await _stand(3.4, 6.2)
	await use(_handle(rope, "Pull"), "the curtain rope")
	check(not curtain.is_open, "the curtain is still open")
	curtain.pull()
	var ball := await _enter("HallBall") as LullHallBall
	await _stand(-2.5, 6.6)
	await use(_handle(await _enter("HallBallSwitch"), "Turn"), "the ball's switch")
	equal(ball.mode, LullHallBall.Mode.BALL, "mirror ball")
	ball.restore(2.0)
	equal(ball.mode, LullHallBall.Mode.COLOR, "mirror ball after a rest")


func test_jazz_hall_hides_in_a_raid() -> void:
	var table := await _enter("HallTable2") as LullHallTable
	var knitters := await _enter("HallTable8") as LullHallTable
	var club := Lull.of(table)
	await _stand(-19.0, 8.6) # At the lever.
	club.throw_lever()
	await wait_until(func() -> bool: return club.hiding, 2.0, "the raid")
	check(not table.shines(), "a coral lamp gave the club away")
	var rings := func() -> bool:
		return get_tree().get_nodes_in_group(LullHallTable.GROUP).any(func(node: Node) -> bool: return (node as LullHallTable).is_ringing)
	await wait_until(rings, 8.0, "the call about the raid")
	await wait_until(func() -> bool: return not rings.call(), 20.0, "the ringing to stop")
	var board := table.find_children("Checkers", "", true, false)[0] as VaultCheckers
	await wait_until(func() -> bool: return not bool(club.get(&"_throwing")), 6.0, "the lights")
	await _stand(table.position.x - 1.0, table.position.z)
	await use(board.get_node(^"Station") as Interactable, "the checkers")
	await press(&"leave")
	await _stand(knitters.position.x - 1.0, knitters.position.z)
	await use(_handle(knitters, "Knit"), "the knitting")
	equal(knitters.rows, 1, "rows")
	await use(knitters.get_node(^"Station") as Interactable, "the telephone under the cozy")
	check((club.memory["hall_calls"] as Array).has("call_raid"), "the call about the raid is lost")
	await press(&"leave")
	club.throw_lever()
	await wait_until(func() -> bool: return not club.hiding, 2.0, "the club to come back")
	check(table.shines(), "the lamp did not come back")
	await wait_until(func() -> bool: return not bool(club.get(&"_throwing")), 6.0, "the lights again")
	club.throw_lever()
	await get_tree().create_timer(12.0).timeout
	check(club.hiding and not rings.call(), "the second raid rings too")


func test_jazz_hall_calls_wait_on_the_line() -> void:
	var table := await _enter("HallTable1") as LullHallTable
	var exchange := LullHallExchange.of(table)
	Lull.of(table).memory.erase("hall_calls")
	exchange._greeted = false
	var station := table.get_node(^"Station") as PropStation
	await _stand(table.position.x + 0.9, table.position.z + 0.1)
	await get_tree().create_timer(30.0).timeout
	check(not table.is_ringing, "it rings by itself")
	var heard: Array[String] = []
	table._voice.said.connect(func(id: String) -> void: heard.append(id.get_file()))
	for turn: int in 5:
		station.use(game.player)
		await wait_until(func() -> bool: return heard.size() == turn + 1, 15.0, "somebody on the line, turn %d" % turn)
		station.leave()
		await get_tree().process_frame
	equal(heard, ["op_hello", "call_bar", "call_dolly", "call_gus", "op_again"] as Array[String], "who was on the line")


func test_jazz_hall_small_things() -> void:
	var stand := await _enter("HallStand")
	await _stand(-7.5, 7.1)
	await use(_handle(stand, "Take a matchbook"), "a matchbook")
	check(Hands.has(game.player, "matches"), "no matchbook in hand")
	await use(_handle(stand, "Switch"), "the lamp on the stand")
	var tray := await _enter("HallTray")
	await _stand(-5.55, 7.0)
	await use(_handle(tray, "Take something"), "a sweet")
	check(Hands.has(game.player, "sweet"), "no sweet in hand")
	var glove := await _enter("HallGlove")
	await _stand(-1.6, 10.8)
	await use(_handle(glove, "Pick up"), "the glove")
	check(Hands.has(game.player, "glove"), "no glove in hand")
	var cup := await _enter("HallSwizzle")
	var table := await _enter("HallTable1")
	await _stand(table.position.x + 0.9, table.position.z + 0.1)
	await use(_handle(cup, "Take a swizzle"), "a swizzle stick")
	# Every seat at a table and in a booth takes a sitter.
	var seats := 0
	for node: Node in game.floors.floor_root.find_children("Seat*", "Seat", true, false):
		if String(node.get_parent().name).begins_with("Hall"):
			seats += 1
	equal(seats, 28, "seats in the hall")


## The whole hall is seen at once, so its share of triangles and lamps is kept small.
func test_jazz_hall_is_cheap_to_draw() -> void:
	await _enter("HallFloor")
	var count := 0
	var lamps := 0
	var each: Dictionary[String, int] = {}
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(prop.name).begins_with("Hall"):
			continue
		var before := count
		for node: Node in prop.find_children("*", "", true, false):
			if node is Light3D:
				lamps += 1
			var shown := node as MeshInstance3D
			if shown == null or shown.mesh == null:
				continue
			for i: int in shown.mesh.get_surface_count():
				var arrays := shown.mesh.surface_get_arrays(i)
				var corners: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if arrays[Mesh.ARRAY_INDEX] == null else (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
				@warning_ignore("integer_division")
				count += corners / 3
		var kind := String(prop.name).rstrip("0123456789_")
		each[kind] = int(each.get(kind, 0)) + count - before
	check(count < 200000, "%d triangles: %s" % [count, each])
	check(lamps <= 3, "%d live lamps" % lamps)
