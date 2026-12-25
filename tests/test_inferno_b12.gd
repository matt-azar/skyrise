extends FinaleSuite
## The everlasting rain and the hound, done the way a player does it.

const FIELD := Vector3(0.6, 0.4, -4.0) # Before the hound, in reach of all three heads.
const HOUND_FRONT := -18.5
const WAY_OVER: Array[Vector3] = [Vector3(1.6, 0, -16.0), Vector3(1.3, 0, -20.0), Vector3(0.6, 0, -24.0), Vector3(0, 0, -30.0), Vector3(0, 0, -36.0), Vector3(0, 0, -40.0), Vector3(0, 0, -46.3)]


func test_inferno_hound() -> void:
	await start_finale(-12)
	var feeding := act() as B12Feeding
	check(feeding != null, "no act")
	check(game.player.is_on_floor(), "the player isn't on the ground")
	check(not gate_to(-13).is_open(), "the way on is open too early")
	# Across the whole field on foot, and no farther than the hound.
	await _walk_to(Vector3(0.6, 0, -4.0), 30.0)
	Input.action_press(&"sprint")
	await _walk_to(Vector3(0, 0, -40.0), 6.0, false)
	Input.action_release(&"sprint")
	check(_at().z > HOUND_FRONT, "the player got past the hound: %s" % _at())
	game.player.place(feeding.to_global(FIELD))
	await physics_frames(20)
	# With empty hands nothing happens. Then a mouthful for each.
	for i: int in 3:
		await _take_earth()
		_look_at(feeding.hound.mouth(i), 0.3) # Not exactly at it.
		await physics_frames(2)
		await press(&"use_held")
		check(not Hands.has(game.player, "earth"), "the earth is still in the hands")
		await wait_until(func() -> bool: return not feeding.hound.is_hungry(i), 4.0, "head %d to take the earth" % i)
		equal(feeding.hound.how_many_fed(), i + 1, "heads fed")
		check(not Finale.act_is_done(-12), "done too early")
	await wait_until(func() -> bool: return Finale.act_is_done(-12), 14.0, "the hound to lie down")
	check(gate_to(-13).is_open(), "the way on is still shut")
	# Up between the necks, along the spine and down behind, on foot.
	game.player.place(feeding.to_global(Vector3(1.9, 0.4, -10.5)))
	await physics_frames(20)
	for place: Vector3 in WAY_OVER:
		await _walk_to(place, 14.0)
	check(_at().y > 5.0, "the player isn't on the ledge: %s" % _at())
	await walk_through(gate_to(-13))
	# Back again, it still lies there, and the way leads back over it.
	await walk_through(gate_to(-12))
	check((act() as B12Feeding).hound.is_down(), "the hound got up")
	var back := WAY_OVER.duplicate()
	back.reverse()
	for place: Vector3 in back:
		await _walk_to(place, 14.0)
	await _walk_to(Vector3(1.9, 0, -8.0), 10.0)
	await end_finale()


func test_inferno_hound_takes_a_poor_throw() -> void:
	await start_finale(-12)
	var feeding := act() as B12Feeding
	# The Guide's hands hold earth too, and what misses is no loss.
	game.player.place(feeding.to_global(Vector3(-5.6, 0.4, -5.4)))
	await _take_earth()
	game.player.pitch = -0.6
	game.player.yaw = PI
	await physics_frames(2)
	await press(&"use_held")
	await physics_frames(90)
	equal(feeding.hound.how_many_fed(), 0, "the hound was fed by earth thrown away from it")
	await _take_earth()
	_look_at(feeding.hound.mouth(0), 0.45)
	await physics_frames(2)
	await press(&"use_held")
	await wait_until(func() -> bool: return feeding.hound.how_many_fed() == 1, 5.0, "a poor throw to go in")
	await end_finale()


func test_inferno_hound_puts_back_who_falls() -> void:
	await start_finale(-12)
	game.player.place(act().to_global(Vector3(0, -9, 0)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
	check(_at().z > 10.0, "put back in the wrong place")
	await end_finale()


func test_inferno_rain_things_to_find() -> void:
	await start_finale(-12)
	var people := prop("people") as B12People
	game.player.place(act().to_global(Vector3(0.2, 0.4, 2.6)))
	await wait_until(func() -> bool: return people.ciacco.risen > 0.95, 8.0, "Ciacco to sit up")
	game.player.place(act().to_global(Vector3(0.2, 0.4, 14.0)))
	await wait_until(func() -> bool: return people.ciacco.risen < 0.05, 30.0, "Ciacco to lie down")
	var feast := prop("feast") as B12Feast
	_use(feast, "Set the cup upright")
	await wait_until(func() -> bool: return feast.full > 0.2, 25.0, "rain in the cup")
	_use(feast, "Pour out the water")
	await physics_frames(90)
	check(feast.full < 0.05, "the cup isn't empty")
	_use(people, "Wipe the mud from his face")
	_use(act(), "Pick up the hailstone")
	check(Hands.has(game.player, "hailstone"), "no hailstone in the hand")
	await press(&"use_held")
	await physics_frames(60)
	check(Hands.of(game.player).item == null, "the hailstone wasn't thrown")
	await end_finale()


func _at() -> Vector3:
	return act().player_at()


func _use(thing: Node, prompt: String) -> void:
	for node: Node in thing.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			(node as Interactable).use(game.player)
			return
	check(false, "nothing says " + prompt)


## Looks at the ground ahead and takes what the prompt there offers.
func _take_earth() -> void:
	game.player.pitch = -1.0
	await wait_until(func() -> bool: return game.player.target != null, 3.0, "earth to take")
	equal(game.player.target.prompt if game.player.target != null else "", "Take earth", "the prompt on the mud")
	await press(&"interact")
	check(Hands.has(game.player, "earth"), "no earth in the hands")


func _look_at(place: Vector3, beside := 0.0) -> void:
	var way := place - game.player.camera.global_position
	game.player.yaw = atan2(-way.x, -way.z) + beside
	game.player.pitch = atan2(way.y, Vector2(way.x, way.z).length())


func _walk_to(place: Vector3, limit: float, must := true) -> void:
	var there := func() -> bool:
		var way := place - _at()
		game.player.yaw = atan2(-way.x, -way.z)
		return Vector2(way.x, way.z).length() < 0.5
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
