extends PierSuite
## The rolling games and the prize counter, played the way a player would.


func _sit(name_: String, station := "Station") -> PierRollingGame:
	var prop := await enter(name_) as PierRollingGame
	var seat := prop.get_node(station) as PropStation
	await stand(prop, Vector3(seat.position.x if station != "Station" else 0.0, 0, 1.4))
	seat.use(game.player)
	await settle()
	check(seat.in_use(), "could not play " + name_)
	return prop


## Runs a game's own clock on, without waiting for it.
func _run(prop: Node, seconds: float, each := Callable(), stop := Callable()) -> void:
	for i: int in int(seconds * 60.0):
		if each.is_valid():
			each.call()
		prop._process(1.0 / 60.0)
		if stop.is_valid() and stop.call():
			return


func _click(prop: PierRollingGame) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	prop.desk.pressed.emit(click)


func test_gulls() -> void:
	var gulls := await _sit("RollingGulls") as PierRollingGulls
	var before := pier().tickets()
	var row := gulls._lit
	check(row > 10, "only %d bulbs to tell the time" % row)
	_click(gulls)
	_run(gulls, 16.0)
	check(absi(gulls._lit * 2 - row) <= 2, "%d of %d bulbs lit halfway" % [gulls._lit, row])
	gulls._start()
	_run(gulls, 40.0, func() -> void:
		for i: int in gulls.birds.size():
			var bird := gulls.birds[i]
			if bird.is_up and not bird.is_hit and bird.height > -0.05:
				gulls.aim = PierRollingGulls.HOLES[i]
				_click(gulls)
				return, func() -> bool: return gulls.clock < 0.0)
	check(gulls.score > 25, "a perfect eye hit only %d" % gulls.score)
	check(pier().tickets() - before >= 5, "paid %d for a good round" % (pier().tickets() - before))
	equal(gulls.best, gulls.score, "best score")
	equal(gulls._lit, 0, "bulbs lit after the round")
	_run(gulls, 1.2)
	_click(gulls)
	check(gulls.clock >= 0.0, "could not play again")
	_run(gulls, 3.0)
	gulls.desk.leave()
	_run(gulls, 2.0)
	equal(gulls._lit, row, "bulbs lit for the next player")
	check(gulls.clock < 0.0 and gulls.up_count() == 0, "gulls stayed up after leaving")
	check(not gulls.is_processing(), "still working with nobody there")


func test_ducks() -> void:
	var pond := await _sit("RollingDucks") as PierRollingDucks
	Input.action_press(&"fire")
	var before := pier().tickets()
	_run(pond, 60.0, func() -> void:
		# Waits in front of a duck and lets it swim onto the hook.
		if pond.phase == PierRollingDucks.Phase.FISH:
			var goal := pond._duck_place(0) * Vector3(0, 0.168, 0.028)
			pond.aim = pond.aim.lerp(Vector2(goal.x, goal.z), 0.4),
		func() -> bool: return pond.phase == PierRollingDucks.Phase.SHOW and pond._told)
	Input.action_release(&"fire")
	equal(pond.phase, PierRollingDucks.Phase.SHOW, "phase after fishing for a minute")
	check(pier().tickets() > before, "no tickets for a duck")
	equal(pond.best, pier().tickets() - before, "best duck")
	_run(pond, 3.0)
	equal(pond.phase, PierRollingDucks.Phase.FISH, "phase after the duck went back")
	pond.catch_duck(pond.ducks[3])
	_run(pond, 0.3)
	pond.desk.leave()
	for duck: PierRollingDucks.Duck in pond.ducks:
		check(not duck.away, "a duck stayed on the hook")


func test_pennies() -> void:
	var tide := await _sit("RollingPennies") as PierRollingPennies
	var before := pier().tickets()
	var dropped: Array[int] = [0]
	_run(tide, 60.0, func() -> void:
		if tide.left > 0 and tide._since > 0.6:
			tide.slot = randf_range(-0.36, 0.36)
			_click(tide)
			dropped[0] += 1, func() -> bool: return tide._is_over)
	equal(dropped[0], PierRollingPennies.CUP, "pennies in a cup")
	check(tide._is_over, "the cup never ended")
	check(tide.won > 0, "nothing fell in twenty pennies")
	check(pier().tickets() > before, "no tickets")
	check(tide.sim.coins.size() > 150 and tide.sim.coins.size() < 320, "%d coins on the bed" % tide.sim.coins.size())
	for coin: PierRollingPennySim.Coin in tide.sim.coins:
		check(absf(coin.x) < 0.39 and coin.z > -0.27 and coin.z < 0.2, "a coin at %s, %s" % [coin.x, coin.z])
	_click(tide)
	equal(tide.left, PierRollingPennies.CUP, "a new cup")
	_click(tide)
	tide.desk.leave()
	_run(tide, 9.0)
	check(not tide.is_processing(), "still working with nobody there")
	var count := tide.sim.coins.size()
	var kept := tide.best
	await game.floors.load_floor(1)
	tide = await _again("RollingPennies") as PierRollingPennies
	equal(tide.sim.coins.size(), count, "coins after coming back")
	equal(tide.best, kept, "best cup after coming back")


func test_claw() -> void:
	var claw := await _sit("RollingClaw") as PierRollingClaw
	await get_tree().create_timer(2.5).timeout
	for toy: PierRollingClaw.Toy in claw.toys:
		var at := claw.to_local(toy.body.global_position)
		check(absf(at.x) < 0.4 and absf(at.z) < 0.4 and at.y > 0.9 and at.y < 1.5, "a toy at %s" % at)
	for turn: int in 4: # The heap is different every time, and a toy can slip.
		if not claw.tray.is_empty():
			break
		var target := Vector3.ZERO
		for toy: PierRollingClaw.Toy in claw.toys:
			var at := claw.to_local(toy.body.global_position)
			if at.y > target.y and maxf(absf(at.x), absf(at.z)) < PierRollingClaw.SIDE - 0.09:
				target = at
		claw.at = Vector2(target.x, target.z)
		claw.drop()
		await wait_until(func() -> bool: return claw.phase == PierRollingClaw.Phase.MOVE, 25.0, "the claw to come home")
	check(not claw.tray.is_empty(), "no toy in four tries")
	check(pier().tickets() > 0, "no tickets for a toy")
	claw.at = Vector2(-0.2, -0.29)
	claw.drop()
	claw.desk.leave()
	await wait_until(func() -> bool: return claw.phase == PierRollingClaw.Phase.MOVE, 25.0, "the claw to finish by itself")
	var kind := claw.tray[0]
	claw._take.use(game.player)
	check(Hands.has(claw, "pier_toy:" + kind), "the toy is not in the hand")
	(Hands.of(game.player).item).on_use.call(game.player)
	Hands.of(game.player).discard()


## The circle under the claw closes over a toy, lies on it, and a bad try says why.
func test_claw_shows_where_it_lands() -> void:
	var claw := await _sit("RollingClaw") as PierRollingClaw
	await get_tree().create_timer(2.5).timeout
	claw.set_process(false)
	var ink := (claw._mark.mesh as QuadMesh).material as ShaderMaterial
	for toy: PierRollingClaw.Toy in claw.toys:
		var place := claw.to_local(toy.body.global_position)
		claw.at = Vector2(place.x, place.z)
		claw._mark.hide()
		claw._show_mark(0.0)
		check(claw._mark.visible, "no circle under the claw")
		check(claw._mark.position.y >= place.y + 0.04, "the circle is under the toy")
		# Another toy may lie on top of this one.
		if claw._nearest(true) == toy:
			check(float(ink.get_shader_parameter(&"radius")) < 0.13, "the circle is open right over a toy")
	for toy: PierRollingClaw.Toy in claw.toys: # Nothing to take hold of.
		toy.body.position = Vector3(0.3, 1.0, 0.3)
	claw.at = Vector2(-0.2, -0.2)
	claw._show_mark(0.0)
	check(float(ink.get_shader_parameter(&"radius")) > 0.7, "the circle is closed over the bare floor")
	claw.set_process(true)
	claw.drop()
	await wait_until(func() -> bool: return claw.phase == PierRollingClaw.Phase.MOVE, 25.0, "the claw to come home")
	check(claw.desk.hint.contains("closed on nothing"), "said: " + claw.desk.hint)
	claw.desk.leave()
	await get_tree().process_frame
	check(not claw._mark.visible, "the circle stayed after leaving")


func test_alley_physics() -> void:
	# Slow balls come back, middling ones score low and hard ones reach the top.
	var seen: Dictionary[int, int] = {}
	for i: int in 60:
		var sim := PierRollingAlleySim.new()
		sim.roll(randf_range(-0.05, 0.05), randf_range(-0.02, 0.02), lerpf(1.45, 5.2, i / 59.0))
		var spent := 0.0
		while sim.state != PierRollingAlleySim.GONE and spent < 25.0:
			sim.advance(1.0 / 60.0)
			spent += 1.0 / 60.0
			check(sim.at.is_finite() and absf(sim.at.x) < 0.32 and sim.at.y > 0.6, "a ball at %s" % sim.at)
		check(spent < 25.0, "a ball never came to rest: %s" % sim.at)
		seen[sim.points] = seen.get(sim.points, 0) + 1
	check(seen.has(-1), "no ball came back")
	check(seen.size() >= 4, "only these scores: %s" % seen)


func test_alley() -> void:
	var alley := await _sit("RollingAlley2") as PierRollingAlley
	var before := pier().tickets()
	for ball: int in 30: # Some come back, and go again.
		if alley.phase == PierRollingAlley.Phase.DONE:
			break
		alley.angle = randf_range(-0.01, 0.01)
		alley.roll_ball(2.7)
		_run(alley, 30.0, Callable(), func() -> bool: return alley.phase != PierRollingAlley.Phase.ROLL)
	equal(alley.phase, PierRollingAlley.Phase.DONE, "phase after nine balls")
	check(alley.score >= 90, "scored %d" % alley.score)
	equal(alley.best, alley.score, "best score")
	check(pier().tickets() > before, "no tickets")
	_click(alley)
	equal(alley.rolled, 0, "balls after starting again")
	alley.roll_ball(3.0)
	_run(alley, 0.5)
	alley.desk.leave()
	_run(alley, 30.0, Callable(), func() -> bool: return not alley.is_processing())
	check(not alley.is_processing(), "still working with nobody there")
	alley = await _sit("RollingAlley2") as PierRollingAlley
	equal(alley.phase, PierRollingAlley.Phase.AIM, "phase after coming back")
	alley.desk.leave()


## Holding Space loads a ball, and letting go rolls it.
func test_alley_keys() -> void:
	var alley := await _sit("RollingAlley1") as PierRollingAlley
	await settle()
	Input.action_press(&"fire")
	await get_tree().create_timer(0.8).timeout
	check(alley.power > 0.2, "holding gave no strength: %s" % alley.power)
	Input.action_release(&"fire")
	await settle()
	equal(alley.phase, PierRollingAlley.Phase.ROLL, "phase after letting go")
	alley.desk.leave()


func test_race() -> void:
	var race := await _sit("RollingRace", "Station3") as PierRollingRace
	var before := pier().tickets()
	_run(race, 1.0)
	Input.action_press(&"fire")
	await settle()
	_run(race, 2.0)
	equal(race.phase, PierRollingRace.Phase.RACE, "phase after the bell")
	_run(race, 46.0, func() -> void:
		var aim := race.aim_for(2)
		race.lanes[2].yaw = aim.x
		race.lanes[2].pitch = aim.y, func() -> bool: return race.phase == PierRollingRace.Phase.OVER)
	Input.action_release(&"fire")
	equal(race.lanes[2].place, 1, "place with a perfect aim")
	check(pier().tickets() - before >= 8, "paid %d for first" % (pier().tickets() - before))
	await settle()
	_run(race, 1.5)
	_click(race)
	equal(race.phase, PierRollingRace.Phase.READY, "phase after starting again")
	_run(race, 50.0, Callable(), func() -> bool: return race.phase == PierRollingRace.Phase.OVER)
	equal(race.lanes[2].place, 4, "place without squirting")
	_run(race, 1.5)
	_click(race)
	_run(race, 6.0)
	before = pier().tickets()
	race.desk.leave()
	_run(race, 60.0, Callable(), func() -> bool: return not race.is_processing())
	check(not race.is_processing(), "still working with nobody there")
	equal(pier().tickets(), before, "tickets after walking away")


func test_counter() -> void:
	var shop := await _sit("RollingCounter") as PierRollingCounter
	check(not shop.buy("hat"), "bought a hat with no tickets")
	pier().award(150)
	var hands := Hands.of(game.player)
	check(shop.buy("hat"), "could not buy a hat")
	equal(pier().tickets(), 145, "tickets after a hat")
	_run(shop, 2.0)
	check(Hands.has(shop, "pier_hat"), "no hat in the hand")
	check(game.player.station == null, "still at the counter")
	check(not "hat" in shop.gone, "hats ran out")
	shop.desk.use(game.player)
	check(shop.buy("bear"), "could not buy the bear")
	_run(shop, 2.0)
	check(Hands.has(shop, "pier_bear"), "no bear in the hand")
	equal(pier().tickets(), 45, "tickets after the bear")
	check(not shop.buy("bear") and Hands.has(shop, "pier_bear"), "sold him twice")
	hands.discard()
	# Walking off while the machine chews.
	shop.desk.use(game.player)
	shop._choose(shop.kinds().find("globe"))
	check(shop.buy("globe"), "could not buy the globe")
	shop.desk.leave()
	_run(shop, 2.0)
	check("globe" in shop.gone, "the globe was paid for and lost")
	await game.floors.load_floor(1)
	shop = await _again("RollingCounter") as PierRollingCounter
	equal(shop.gone, ["bear", "globe"] as Array[String], "sold after coming back")
	check(not shop._shown.has("bear"), "the bear is back on his throne")
	check(shop.buy("bear"), "the counter did not keep the bear")
	equal(pier().tickets(), 10, "tickets after fetching him")
	hands.discard()


func test_every_prize_works() -> void:
	var shop := await enter("RollingCounter") as PierRollingCounter
	await stand(shop, Vector3(0, 0, 1.6))
	await look_at_point(shop.global_position + Vector3.UP * 0.5)
	var hands := Hands.of(game.player)
	for kind: String in PierRollingPrize.PRIZES:
		var prize := PierRollingPrize.new(kind)
		hands.take(prize)
		prize.on_use.call(game.player)
		for i: int in 20:
			await get_tree().process_frame
		if hands.item != null: # The frog has gone by itself.
			prize.on_use.call(game.player)
			await settle()
			hands.put_down()
		await settle()
	check(get_tree().get_nodes_in_group(&"pier_glow_stars").size() > 0, "no star stuck to anything")
	for kind: String in PierRollingToys.SOFT:
		hands.take(PierRollingPrize.new(kind))
		hands.item.on_use.call(game.player)
		await settle()
		hands.discard()


## Loads the pier again, as if the player rode away and back.
func _again(prop: String) -> Node3D:
	await game.floors.load_floor(36)
	await physics_frames(3)
	return await enter(prop)
