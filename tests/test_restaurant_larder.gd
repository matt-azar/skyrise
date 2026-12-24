extends RestaurantSuite
## The cold larder: oysters, carved ice, sorbet and the lobsters.


func _held() -> Held:
	return Hands.of(game.player).item


## Moves the knife the way a careful hand does, a little each frame.
func _slide(bench: RestLarderOysters, way: Vector2, until: Callable, what: String) -> void:
	for i: int in 900:
		if until.call():
			return
		bench.push(way)
		await get_tree().process_frame
	check(false, "never got to " + what)


func _open_one(bench: RestLarderOysters) -> void:
	bench.press()
	await wait_until(func() -> bool: return bench.phase == RestLarderOysters.Phase.FIND, 3.0, "an oyster on the board")
	# Along the hinge to the weak spot, then lean.
	var weak := Vector2.from_angle(RestLarderOyster.weak(bench.kind)) * 0.07
	for i: int in 400:
		var way: Vector2 = weak - bench.get("_point")
		if way.length() < 0.004:
			break
		bench.push(way.limit_length(0.01) / 0.14)
		await get_tree().process_frame
	bench.press()
	await wait_until(func() -> bool: return bench.phase == RestLarderOysters.Phase.ROCK, 4.0, "the knife in the hinge")
	for i: int in 400:
		if bench.phase != RestLarderOysters.Phase.ROCK:
			break
		bench.push(Vector2(0.12 if (i / 6) % 2 == 0 else -0.12, 0))
		await get_tree().process_frame
	await _slide(bench, Vector2(-0.004, 0), func() -> bool: return bench.phase == RestLarderOysters.Phase.LIFT, "the cut")
	await _slide(bench, Vector2(0, -0.005), func() -> bool: return bench.get("_lifted") >= 1.0, "the lifted lid")
	await wait_until(func() -> bool: return bench.phase == RestLarderOysters.Phase.OPEN, 3.0, "the open oyster")
	var before := bench.done.size()
	bench.press()
	await wait_until(func() -> bool: return bench.done.size() == before + 1, 3.0, "the oyster on the ice")


func test_restaurant_larder_opens_six_oysters() -> void:
	var bench := await enter("LarderOysters") as RestLarderOysters
	await reach(bench, Vector3(0, 0, 0.75), bench.get_node(^"Station") as Interactable, "the oyster board")
	check((bench.get_node(^"Station") as PropStation).in_use(), "the bench is not in use")
	# A slip first: the lip of the shell is the wrong end.
	bench.press()
	await wait_until(func() -> bool: return bench.phase == RestLarderOysters.Phase.FIND, 3.0, "an oyster on the board")
	bench.set("_point", Vector2(-0.07, 0))
	await get_tree().process_frame
	bench.press()
	await wait_until(func() -> bool: return int(bench.get("_slips")) == 1, 3.0, "a slip")
	bench.restore(saved(bench))
	equal(bench.phase, RestLarderOysters.Phase.WAITING, "a half-open oyster goes back")
	bench.opened = 1
	for i: int in 3:
		await _open_one(bench)
	equal(bench.pearls, 1, "pearls after the fourth oyster")
	var state := saved(bench)
	bench.restore({})
	equal(bench.done.size(), 0, "oysters after an empty save")
	bench.restore(state)
	equal(bench.done.size(), 3, "oysters after a save")
	for i: int in 3:
		await _open_one(bench)
	equal(bench.phase, RestLarderOysters.Phase.LEMON, "six are open")
	bench.press()
	bench.press()
	check(bench.quality() > 0.7, "a careful hand got %.2f" % bench.quality())
	bench.press()
	await get_tree().process_frame
	check(_held() != null and _held().id == &"dish:oysters", "no plate in hand")
	check(game.player.station == null, "still at the bench")
	_held().on_use.call(game.player)
	equal(bench.done.size(), 0, "oysters left on the bench")


func test_restaurant_larder_ice_is_carved_and_filled() -> void:
	var island := await enter("LarderIsland") as RestLarderCarving
	await reach(island, Vector3(0, 0, 0.9), island.get_node(^"Station") as Interactable, "the block of ice")
	var whole := saved(island)
	# The chisel takes a flat face off the front.
	island.aim_at(Vector2(0.0, 0.2))
	island.hold(true)
	var before := island.finished()
	for i: int in 40:
		await get_tree().process_frame
	check(island.finished() > before, "the chisel took nothing off")
	island.hold(false)
	# Saw off what stands beyond the lines, all the way round, then shave.
	for i: int in 12:
		island.saw_off(Vector2(0.03, 0.09))
		island.turn_by(TAU / 12.0)
	for turn: int in 48:
		for up: int in 8:
			island.aim_at(Vector2(0, 0.02 + up * 0.037))
			for i: int in 5:
				island.shave(0.25)
		island.turn_by(TAU / 48.0)
	check(island.is_fine(), "carved only %.2f" % island.finished())
	# The lines hold: nothing of the lily itself is gone.
	var goal := RestLarderIce.pattern("lily")
	for i: int in goal.size():
		if island.field[i] < goal[i] - 0.0015:
			check(false, "the tools went through the lines")
			break
	var carved := saved(island)
	island.restore(whole)
	check(island.finished() < 0.05, "the block is not whole again")
	island.restore(carved)
	check(island.finished() > 0.9, "the carving was not kept")
	# A cup, a scoop, and the dish.
	island.choose(RestLarderCarving.Tool.BALL)
	island.hold(true)
	await wait_until(func() -> bool: return island.hollow >= 1.0, 6.0, "the cup")
	check(game.player.station == null, "still carving")
	await reach(island, Vector3(0, 0, 0.9), find(island, "Fill it"), "the empty cup")
	check(_held() == null, "sorbet out of nowhere")
	Hands.of(game.player).take(RestLarderChurn.scoop_of("pear", 1.0))
	find(island, "Fill it").use(game.player)
	check(_held() != null and _held().id == &"dish:sorbet", "no sorbet in hand")
	check(float(_held().data.quality) > 0.85, "a fine carving is worth %.2f" % float(_held().data.quality))
	var stand := await enter("LarderStand") as RestLarderStand
	equal(stand.pieces.size(), 1, "carvings in the tray")
	stand.restore(saved(stand))
	check(float(stand.pieces[0].melted) > 0.0, "it has not melted at all")
	for i: int in 12:
		stand.restore(saved(stand))
	equal(stand.pieces.size(), 0, "carvings after a long time")
	find(island, "Set a new block").use(game.player)
	check(island.has_block and island.finished() < 0.05, "no new block")


func test_restaurant_larder_every_pattern_fits_the_block() -> void:
	var block := RestLarderIce.block()
	for id: String in ["lily", "shell", "swan"]:
		var goal := RestLarderIce.pattern(id)
		equal(goal.size(), block.size(), id)
		for i: int in goal.size():
			if goal[i] > block[i] + 0.002:
				check(false, "the %s sticks out of the block by %.3f at %d" % [id, goal[i] - block[i], i])
				break
		var kept := RestLarderIce.unpack(RestLarderIce.pack(goal))
		check(absf(kept[100] - goal[100]) < 0.001, id + " changes in a save")


func test_restaurant_larder_churn_sets() -> void:
	var churn := await enter("LarderChurn") as RestLarderChurn
	var station := churn.get_node(^"Station") as PropStation
	await reach(churn, Vector3(0, 0, 0.85), station, "the crank")
	await get_tree().process_frame
	check(not station.in_use(), "an empty churn turns")
	await reach(churn, Vector3(0, 0, 0.85), find(churn, "Pour in the cassis"), "the cassis")
	churn.add_salt()
	check(not churn.salted, "salt before ice")
	await reach(churn, Vector3(-0.4, 0, 0.85), find(churn, "Pack it with ice"), "the ice pail")
	await reach(churn, Vector3(0.4, 0, 0.85), find(churn, "Add a scoop of salt"), "the salt")
	await reach(churn, Vector3(0, 0, 0.85), station, "the crank")
	check(station.in_use(), "a full churn does not turn")
	for i: int in 200:
		churn.turn(0.8, 0.05)
	var part_way := saved(churn)
	check(churn.frozen > 0.1 and churn.frozen < 1.0, "frozen %.2f after ten seconds" % churn.frozen)
	for i: int in 2000:
		churn.turn(0.8, 0.05)
	equal(churn.scoops, RestLarderChurn.SCOOPS, "scoops")
	check(game.player.station == null, "still turning")
	churn.restore(part_way)
	check(churn.frozen < 1.0 and churn.flavor == "cassis", "the churn was not kept")
	churn.frozen = 1.0
	churn.restore(saved(churn))
	find(churn, "Take a scoop").use(game.player)
	check(_held() != null and _held().id == &"scoop:cassis", "no scoop in hand")


func test_restaurant_larder_lobsters_eat_and_one_leaves() -> void:
	var tank := await enter("LarderTank") as RestLarderLobsters
	await reach(tank, Vector3(0.9, 0, 0.8), find(tank, "Drop in a mussel"), "the mussels")
	tank.set_process(false)
	for i: int in 900:
		if tank.fed == 1:
			break
		tank.step(0.1)
	equal(tank.fed, 1, "mussels eaten")
	await reach(tank, Vector3(-0.9, 0, 0.8), find(tank, "Open the small door"), "the lever")
	for i: int in 900:
		if tank.freed >= 0:
			break
		tank.step(0.1)
	check(tank.freed >= 0, "nobody left")
	check(not tank.lobsters[tank.freed].node.visible, "it is still here")
	game.player.yaw += PI # The slate changes behind the player's back.
	await wait_until(func() -> bool: return tank.slate_knows, 4.0, "the slate")
	var state := saved(tank)
	tank.restore({})
	equal(tank.freed, -1, "after an empty save")
	tank.restore(state)
	equal(tank.lobsters.filter(func(one: RestLarderLobsters.Lobster) -> bool: return one.node.visible).size(), 3, "lobsters left")
	for one: RestLarderLobsters.Lobster in tank.lobsters:
		check(not one.node.visible or absf(one.at.x) < 1.2, "a lobster got out")


func test_restaurant_larder_chest_keeps_a_supper() -> void:
	var chest := await enter("LarderChest") as RestLarderChest
	await reach(chest, Vector3(0.47, 0, 1.0), find(chest, "Open the lower door"), "the lower door")
	await get_tree().create_timer(1.0).timeout
	find(chest, "Look at the plate").use(game.player)
	chest.swing(2, false)
	await wait_until(func() -> bool: return chest.eaten, 4.0, "somebody to eat it")
	chest.swing(0, true)
	var state := saved(chest)
	chest.restore({})
	check(not chest.open[0] and not chest.eaten, "after an empty save")
	chest.restore(state)
	check(chest.open[0] and chest.eaten, "the chest was not kept")


func test_restaurant_larder_small_things_work() -> void:
	var slicer := await enter("LarderSlicer")
	await reach(slicer, Vector3(0.1, 0, 0.75), find(slicer, "Turn the wheel"), "the slicer")
	await wait_until(func() -> bool: return int(slicer.get("slices")) == 1, 4.0, "a slice")
	find(slicer, "Take a slice").use(game.player)
	equal(_held().id, &"ham", "in hand")
	var scale := await enter("LarderScale")
	check(float(scale.call("weigh", _held())) > float(scale.call("weigh", null)), "ham weighs nothing")
	_held().on_use.call(game.player)
	var butter := await enter("LarderButter")
	await reach(butter, Vector3(0, 0, 0.75), find(butter, "Stamp"), "the butter")
	await wait_until(func() -> bool: return int(butter.get("pats")) == 1, 4.0, "a pat")
	var caviar := await enter("LarderCaviar")
	find(caviar, "Open the tin").use(game.player)
	find(caviar, "Taste it").use(game.player)
	equal(int(caviar.get("left")), 13, "spoonfuls left")
	var knots := await enter("LarderKnots")
	await reach(knots, Vector3(0, -1.83, 0.95), find(knots, "Pull the rope"), "the rope")
	await get_tree().create_timer(1.6).timeout
	equal(int(knots.get("knot")), 1, "the knot")
	var jars := await enter("LarderJars")
	await reach(jars, Vector3(0, 0, 0.8), find(jars, "Smell the jar marked Rope"), "a jar")
	var ship := await enter("LarderShip")
	await reach(ship, Vector3(0, -1.33, 0.85), ship.get_node(^"Station") as Interactable, "the bottle")
	await get_tree().process_frame
	(ship.get_node(^"Station") as PropStation).leave()
	game.player.yaw += PI
	await wait_until(func() -> bool: return int(ship.get("looks")) == 1, 4.0, "the ship to turn")
	for id: String in ["LarderBarometer", "LarderIcePile", "LarderDeskLamp", "LarderSlicer", "LarderButter", "LarderCaviar", "LarderKnots", "LarderShip", "LarderPhonograph"]:
		var prop := await enter(id)
		var state := saved(prop)
		prop.call("restore", {})
		prop.call("restore", state)
		equal(saved(prop), state, id + " after a save")
	for id: String in ["LarderHungHamA", "LarderHungThyme"]:
		var hung := await enter(id)
		hung.call("push", game.player)
	var player := await enter("LarderPhonograph")
	player.call("play_next")
	await wait_until(func() -> bool: return float(player.get("_playing")) <= 0.0, 40.0, "the cylinder to end")
	var speaking := await enter("LarderSpeakingTube")
	equal(speaking.call("what_he_says"), "tube_first", "Gaspard before supper")
	speaking.call("listen")
