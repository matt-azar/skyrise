extends MobySuite
## The gallery, the sail loft and the way up the Pequod's mainmast.


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await physics_frames(2)


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await physics_frames(2)


func _leave() -> void:
	(game.player.station as ActivityStation).leave()
	await _step_back()


## The eyes need a moment to come home after a station.
func _step_back() -> void:
	await get_tree().create_timer(0.7).timeout
	await physics_frames(2)


func _feet() -> Vector3:
	return game.player.global_position - Vector3(0, Building.elevation(53), 0)


func test_moby_masthead_climb_and_back() -> void:
	var rig := await enter("MastheadRigging", 2) as MobyMastheadClimb
	for side: StringName in [&"south", &"north"]:
		var s := -1.0 if side == &"north" else 1.0
		await stand(rig, Vector3(-1.1, 0, s * 2.7))
		await use(rig.perches[side], "the %s shrouds" % side)
		check(game.player.station == rig.perches[side], "should be on the shrouds")
		await _hold(&"forward", 1.5)
		check(rig.height() > 1.9, "should have climbed a little, not %.2f" % rig.height())
		if side == &"south": # Esc brings them back to the deck.
			await _leave()
			check(absf(_feet().y - HEIGHTS[2]) < 0.3, "giving up should end on deck, not %s" % _feet())
			await use(rig.perches[side], "the shrouds again")
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return game.player.station == null, 25.0, "the top")
		Input.action_release(&"forward")
		await _step_back()
		check(absf(_feet().y - HEIGHTS[2] - 4.6) < 0.25, "should stand on the top, not at %s" % _feet())
		await use(rig.perches[StringName(side + "_top")], "the way down")
		Input.action_press(&"back")
		await wait_until(func() -> bool: return game.player.station == null, 25.0, "the deck")
		Input.action_release(&"back")
		await _step_back()
		check(absf(_feet().y - HEIGHTS[2]) < 0.3, "should be back on deck, not at %s" % _feet())


func test_moby_masthead_plank_to_top() -> void:
	var rig := await enter("MastheadRigging", 3) as MobyMastheadClimb
	await stand_on(3, 0.6, 2.6)
	game.player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z > 8.6, 12.0, "the top, by the plank")
	Input.action_release(&"forward")
	await settle()
	check(absf(_feet().y - HEIGHTS[2] - 4.6) < 0.25, "should be on the top, not at %s" % _feet())
	# Nobody falls off it, whichever way they walk.
	for way: float in [PI / 2.0, -PI / 2.0, PI, PI * 0.75, -PI * 0.75]:
		await stand(rig, Vector3(-0.45, 4.6, 0.45))
		game.player.yaw = way
		await _hold(&"forward", 1.2)
		check(_feet().y > HEIGHTS[2] + 4.3, "fell off the top walking %.2f, to %s" % [way, _feet()])


func test_moby_masthead_watch() -> void:
	var rig := await enter("MastheadRigging", 3) as MobyMastheadClimb
	await stand(rig, Vector3(-0.45, 4.6, 0.55))
	await use(rig.perches[&"masthead"], "the masthead")
	await wait_until(func() -> bool: return rig.stage == MobyMastheadClimb.Stage.WATCHING, 12.0, "the hoops")
	check(rig.height() > 8.0, "should be in the hoops")
	var heard: Array[StringName] = []
	ship().news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(what))
	rig.hail()
	check(heard.is_empty(), "there is nothing to hail yet")
	await wait_until(func() -> bool: return rig.whales.is_up() and rig.whales.kind != MobyMastheadWhales.Kind.SPIRIT, 90.0, "a whale")
	await _turn_to(rig.perches[&"masthead"], rig.whales)
	check(rig.sees(), "should have the whale in view")
	var kind := rig.whales.kind as int
	await press(&"fire")
	check(&"hailed" in heard, "news of the whale")
	check(ship().has_logged("lookout"), "a log entry")
	await get_tree().create_timer(2.6).timeout
	await _key([KEY_1, KEY_2, KEY_3][kind])
	var tally: Dictionary = ship().memory.get("masthead_tally", {})
	equal(int(tally.get(MobyMastheadClimb.KEYS[kind], 0)), 1, "whales on the tally")
	check((await enter("MastheadTally") as MobyMastheadTally).strokes(), "a stroke on the slate")
	# Too long without moving.
	rig.perches[&"masthead"]._since = 100.0
	await wait_until(func() -> bool: return rig.is_warned(), 12.0, "the warning")
	await press(&"extra")
	check(rig.reverie < 0.05, "moving should break the reverie")
	check(rig.spyglass, "the spyglass")
	await _leave()
	check(_feet().y > HEIGHTS[2] + 4.3, "should be back on the top")


func _turn_to(perch: MobyMastheadPerch, whales: MobyMastheadWhales) -> void:
	for i: int in 60:
		var way := (perch.view.global_basis.inverse() * (whales.where() - perch.view.global_position)).normalized()
		perch._turn(Vector2(atan2(-way.x, -way.z), asin(way.y)) * 0.5)
		await get_tree().process_frame


func test_moby_masthead_halyards_and_corpusants() -> void:
	var gear := await enter("MastheadHalyards", 3) as MobyMastheadHalyards
	await stand(gear, Vector3(0, 0, -0.8))
	await use(gear._station, "the halyard")
	await press(&"fire")
	equal(gear.pulls, 0, "pulls before the shout")
	for i: int in 6:
		await wait_until(func() -> bool: return absf(gear.off_beat()) < 0.1, 8.0, "the shout")
		await press(&"fire")
		equal(gear.pulls, i + 1, "pulls")
		await get_tree().create_timer(1.0).timeout
	check(gear.is_set, "the sails should be set")
	check(ship().memory.get("sails") == true and ship().has_logged("sails"), "the ship should know")
	await wait_until(func() -> bool: return game.player.station == null, 4.0, "letting go")
	await _step_back()
	var links := await enter("MastheadCorpusants") as MobyMastheadCorpusants
	await stand(links, Vector3(0, 0, -0.8))
	await use(links._station, "the links")
	await _hold(&"fire", 4.2)
	check(links.burning > 0.2, "the corpusants should burn")
	await _leave()
	await wait_until(func() -> bool: return links.burning <= 0.0, 26.0, "their going out")


func test_moby_masthead_flags_and_knots() -> void:
	var locker := await enter("MastheadFlags", 3) as MobyMastheadFlags
	await stand(locker, Vector3(0, 0, 0.9))
	await use(locker._station, "the flag locker")
	await get_tree().create_timer(0.5).timeout
	for code: Key in [KEY_W, KEY_H, KEY_A, KEY_L, KEY_X]:
		await _key(code)
	await _key(KEY_BACKSPACE)
	await _key(KEY_E)
	equal(locker.word, "WHALE", "the word bent on")
	await _key(KEY_ENTER)
	equal(locker.flying, "WHALE", "the word flying")
	await wait_until(func() -> bool: return locker._their_up >= 1.0, 14.0, "the ship's answer")
	await _leave()
	var board := await enter("MastheadKnots") as MobyMastheadKnots
	await stand(board, Vector3(0, 0, 0.9))
	await use(board._station, "the knot board")
	await get_tree().create_timer(0.5).timeout
	for i: int in 6:
		await press(&"fire")
		var asks: Array = board._knots[MobyMastheadKnots.ORDER[i]].asks
		for k: int in asks.size():
			await wait_until(func() -> bool: return board.stage == MobyMastheadKnots.Stage.ASKING, 8.0, "crossing %d of knot %d" % [k, i])
			await press(&"forward" if asks[k].over else &"back")
		await wait_until(func() -> bool: return board.stage == MobyMastheadKnots.Stage.CHOOSING, 8.0, "knot %d" % i)
		await press(&"right")
	equal(board.tied.size(), 6, "knots tied")
	await _leave()


func test_moby_masthead_sail_loft() -> void:
	var bench := await enter("MastheadBench", 3) as MobyMastheadBench
	await stand(bench, Vector3(-0.3, 0, 1.6))
	await use(bench._station, "the bench")
	bench.stitches = 19
	for i: int in 3:
		await _hold(&"fire", 0.6)
		await get_tree().create_timer(0.5).timeout
	equal(bench.patches, 1, "patches sewn")
	await _leave()
	var tackle := await enter("MastheadTackle") as MobyMastheadTackle
	await stand(tackle, Vector3(0.95, 0, 1.3))
	await use(tackle._station, "the tackle")
	await _hold(&"fire", 2.5)
	check(tackle.height > 0.2, "the bale should be off the floor")
	await _leave()
	for berth: String in ["MastheadHammock", "MastheadSail"]:
		var bed := await enter(berth) as MobyMastheadBerth
		await stand(bed, Vector3(0, 0, 0.9))
		await use(bed.lying, berth)
		await get_tree().create_timer(0.8).timeout
		check(game.player.station == bed.lying, "should lie in " + berth)
		await _leave()
	var bolts := await enter("MastheadBolts") as MobyMastheadBolts
	await stand(bolts, Vector3(0.75, 0, 1.2))
	await use(bolts._handles[1], "a bolt of canvas")
	await wait_until(func() -> bool: return bolts.out[1] >= 1.0, 3.0, "the canvas")
	var green := await enter("MastheadGreenLocker") as MobyMastheadLocker
	await stand(green, Vector3(0, 0, 1.1))
	await use(green._handles[2], "the bottom drawer")
	check(green.open[2], "the drawer")
	var stove := await enter("MastheadStove") as MobyMastheadStove
	await stand(stove, Vector3(0.1, 0, 1.1))
	await use(_first(stove), "the stove")
	check(stove.is_fed(), "the stove")
	var vane := await enter("MastheadVane") as MobyMastheadVane
	await stand(vane, Vector3(0, 0, 1.0))
	await use(_first(vane), "the weathercock")
	await wait_until(func() -> bool: return vane.spin == 0.0, 12.0, "the weathercock's rest")


func _first(prop: Node) -> Interactable:
	for child: Node in prop.get_children():
		if child is Interactable:
			return child as Interactable
	return null


func test_moby_masthead_nest_glass_and_hat() -> void:
	var nest := await enter("MastheadNest", 3) as MobyMastheadNest
	await stand(nest, Vector3(-1.2, 0, 1.2))
	await use(nest.perch, "the crow's-nest")
	for id: StringName in MobyMastheadNest.THINGS:
		nest.use_thing(id)
		await physics_frames(4)
	check(nest.nips == 1 and nest.locker_open, "the bottle and the locker")
	await _leave()
	check(not nest.glass, "the glass should be put by")
	var scope := await enter("MastheadTelescope") as MobyMastheadTelescope
	await stand(scope, Vector3(0, 0, 0.9))
	await use(scope._station, "the telescope")
	var whales := MobyMastheadWhales.of(scope)
	await wait_until(func() -> bool: return whales.is_up() and whales.age > 1.6, 40.0, "a whale in the Park")
	scope.point_at(whales.where())
	await wait_until(func() -> bool: return scope.seen, 3.0, "seeing it")
	await _leave()
	var hat := await enter("MastheadHat") as MobyMastheadHat
	await stand(hat, Vector3(0, -1.65, 0.9))
	await use(hat._handle, "the hat")
	check(Hands.has(hat, "moby_hat"), "the hat in hand")
	hat._wear(game.player)
	hat._until = 0.1
	await wait_until(func() -> bool: return hat.where == MobyMastheadHat.Where.GONE, 12.0, "the hawk")
	game.player.yaw = PI
	hat._until = 0.1
	await wait_until(func() -> bool: return hat.where == MobyMastheadHat.Where.PEG, 6.0, "the hat's return")


func test_moby_masthead_is_remembered() -> void:
	var gear := await enter("MastheadHalyards", 3) as MobyMastheadHalyards
	gear.is_set = true
	(await enter("MastheadKnots") as MobyMastheadKnots).tied.append("bowline")
	(await enter("MastheadGreenLocker") as MobyMastheadLocker).open[1] = true
	(await enter("MastheadFlags") as MobyMastheadFlags).flying = "GAM"
	game.floors.capture()
	await game.floors.load_floor(30)
	gear = await enter("MastheadHalyards", 3) as MobyMastheadHalyards
	await physics_frames(3)
	check(gear.is_set, "sails still set")
	check("bowline" in (await enter("MastheadKnots") as MobyMastheadKnots).tied, "the knot still tied")
	check((await enter("MastheadGreenLocker") as MobyMastheadLocker).open[1], "the drawer still open")
	equal((await enter("MastheadFlags") as MobyMastheadFlags).flying, "GAM", "flags still flying")
