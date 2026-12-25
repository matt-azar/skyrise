extends FinaleSuite
## The orchard: a fruit that is offered, eaten or planted, and the tree that is the way up.

const STAIR := "res://data/finale/p85_stair.json"


func test_purgatorio_85_planted() -> void:
	await start_finale(85)
	var planting := act() as P85Planting
	check(planting != null, "no act")
	check(game.player.is_on_floor(), "the player isn't on the ground")
	check(not gate_to(86).is_open(), "the way on is open too early")
	gate_to(84).receive(game.player)
	await physics_frames(5)
	# From the doorway to the tree on foot, round the man who stands before it.
	await _walk_to(Vector3(5.0, 0, -20.0), 20.0)
	await _walk_to(Vector3(2.4, 0, -14.0), 20.0)
	await _walk_to(Vector3(1.9, 0, -8.6), 20.0)
	await _take_fruit(planting)
	# Eating does nothing but let another ripen.
	await press(&"use_held")
	check(Hands.of(game.player).item == null, "the fruit wasn't eaten")
	equal(planting.eaten, 1, "fruits eaten")
	check(not Finale.act_is_done(85), "eating did the act")
	await _take_fruit(planting)
	# Put down, it is no loss either.
	Hands.of(game.player).put_down()
	await _take_fruit(planting)
	# Round the pool to the ring, and down on the knees.
	for place: Vector3 in [Vector3(-0.2, 0, -9.4), Vector3(-3.2, 0, -8.0), Vector3(-4.4, 0, -4.5), Vector3(-4.4, 0, -0.5), Vector3(-0.4, 0, 2.2)]:
		await _walk_to(place, 20.0)
	var ring := P85.place(P85.data().ring)
	var gap := float(P85.data().ring_gap)
	var before := ring + Vector3(cos(gap), 0, sin(gap)) * 2.6
	await _walk_to(before, 25.0)
	look_at_point(planting.to_global(ring + Vector3.UP * 0.15))
	await physics_frames(20)
	equal(game.player.target, planting.planting, "what the player looks at by the ring")
	await use(planting.planting, "the open earth")
	Input.action_release(&"fire")
	await physics_frames(12)
	for wanted: int in [P85Planting.Stage.OPEN, P85Planting.Stage.LAID, P85Planting.Stage.COVERED, P85Planting.Stage.GROWING]:
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return planting.stage >= wanted, 8.0, "part %d of the planting" % wanted)
		Input.action_release(&"fire")
		await physics_frames(6)
	check(game.player.station == null, "still kneeling")
	check(not gate_to(86).is_open(), "the way on opened before the tree was grown")
	await wait_until(func() -> bool: return Finale.act_is_done(85), 30.0, "the tree to grow")
	await physics_frames(10)
	check(gate_to(86).is_open(), "the way on is still shut")
	await _climb(ring)
	await walk_through(gate_to(86))
	# Whoever comes back finds it grown, and can go down again.
	await walk_through(gate_to(85))
	equal((act() as P85Planting).stage, P85Planting.Stage.GROWN, "the tree on coming back")
	var down := _stair(ring)
	down.reverse()
	for place: Vector3 in down:
		await _walk_to(place, 10.0)
	check(_at().y < 0.6, "the player isn't down: %s" % _at())
	await end_finale()


func test_purgatorio_85_opened_from_elsewhere() -> void:
	await start_finale(85)
	var ring := P85.place(P85.data().ring)
	game.player.place(act().to_global(ring + Vector3.UP * 0.3))
	await physics_frames(10)
	finale().finish(85)
	await physics_frames(5)
	check((_at() - ring).length() > 3.0, "the player stands where the trunk comes up")
	await wait_until(func() -> bool: return (act() as P85Planting).stage == P85Planting.Stage.GROWN, 30.0, "the tree to grow")
	await physics_frames(5)
	await _climb(ring)
	await end_finale()


func test_purgatorio_85_puts_back_who_falls() -> void:
	await start_finale(85)
	game.player.place(act().to_global(Vector3(-30, -9, 0)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor() and _at().y > -1.0, 8.0, "the player to be put back")
	# The rim holds whoever runs at it.
	game.player.place(act().to_global(Vector3(-8.5, 0.6, 0)))
	Input.action_press(&"sprint")
	await _walk_to(Vector3(-40, 0, 4), 5.0, false)
	Input.action_release(&"sprint")
	check(_at().y > -2.0, "the player ran off the terrace: %s" % _at())
	await end_finale()


func test_purgatorio_85_things_to_find() -> void:
	await start_finale(85)
	var finds := prop("finds") as P85Finds
	_use(finds, "Drink")
	_use(finds, "Taste the honey")
	Hands.of(game.player).take((act() as P85Planting).fruit_held())
	await physics_frames(3)
	_use(finds, "Give him the fruit")
	check(finds.fed and Hands.of(game.player).item == null, "Forese has no fruit")
	var fallen := P85.place(P85.data().fallen)
	game.player.place(act().to_global(fallen + Vector3(4.0, 0.4, -2.0)))
	await wait_until(func() -> bool: return finds._bird_is == P85Finds.Bird.THERE, 10.0, "the bird to come")
	game.player.place(act().to_global(fallen + Vector3(1.5, 0.4, -1.0)))
	await wait_until(func() -> bool: return finds.bird_has and finds._bird_is == P85Finds.Bird.AWAY, 10.0, "the bird to go")
	for node: Node in finds.get_children():
		if node is Seat:
			(node as Seat).use(game.player)
			break
	check(game.player.seat != null, "nobody can sit on the bench")
	game.player.stand()
	await end_finale()


func _at() -> Vector3:
	return act().player_at()


func _use(thing: Node, prompt: String) -> void:
	for node: Node in thing.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt and (node as Interactable).enabled:
			(node as Interactable).use(game.player)
			return
	check(false, "nothing says " + prompt)


## The three rills cross the way, and nobody is caught in one.
func test_purgatorio_85_over_the_rills() -> void:
	await start_finale(85)
	for line: Array in [[Vector3(-1.0, 0.4, -10.5), Vector3(1.6, 0, -7.6)], [Vector3(3.4, 0.4, 7.0), Vector3(7.2, 0, 7.4)], [Vector3(-3.0, 0.4, 1.6), Vector3(-5.6, 0, 6.0)]]:
		game.player.place(act().to_global(line[0]))
		await physics_frames(20)
		await _walk_to(line[1], 6.0)
	await end_finale()


## Waits until a bough has come down, looks at its fruit and takes it.
func _take_fruit(planting: P85Planting) -> void:
	var ready: Array[Interactable] = []
	await wait_until(func() -> bool:
		ready.assign(planting.find_children("*", "Interactable", true, false).filter(func(node: Interactable) -> bool: return node.prompt == "Take the fruit" and node.enabled))
		return not ready.is_empty(), 12.0, "a bough to come down")
	if ready.is_empty():
		return
	var far := game.player.camera.global_position.distance_to(ready[0].global_position)
	check(far < 2.2, "the fruit is %.1f m away" % far)
	look_at_point(ready[0].global_position)
	await physics_frames(3)
	equal(game.player.target, ready[0], "what the player looks at under the bough")
	ready[0].use(game.player)
	check(Hands.has(game.player, "p85_fruit"), "no fruit in the hands")
	await physics_frames(3)


func _stair(ring: Vector3) -> Array[Vector3]:
	var way: Array[Vector3] = []
	for point: Array in JSON.parse_string(FileAccess.get_file_as_string(STAIR)):
		way.append(ring + P85.place(point))
	return way


## Up from the ground on foot, all the way to the ledge.
func _climb(ring: Vector3) -> void:
	var way := _stair(ring)
	var foot := way[0] + (way[0] - way[1]).normalized() * 1.2
	game.player.place(act().to_global(Vector3(foot.x, 0.4, foot.z)))
	await physics_frames(20)
	for place: Vector3 in way:
		await _walk_to(place, 10.0)
	check(_at().y > 8.0, "the player isn't on the ledge: %s" % _at())


func _walk_to(place: Vector3, limit: float, must := true) -> void:
	var there := func() -> bool:
		var way := place - _at()
		game.player.yaw = atan2(-way.x, -way.z)
		return Vector2(way.x, way.z).length() < 0.4
	Input.action_press(&"forward")
	if must:
		await wait_until(there, limit, "walking to %s" % place)
		if not there.call():
			check(false, "stopped at %s" % _at())
	else:
		var left := limit
		while left > 0.0 and not there.call():
			await physics_frames(6)
			left -= 0.1
	Input.action_release(&"forward")
