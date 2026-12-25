extends FinaleSuite
## The Moon, done the way a player does it: walk to the end of the turf, and step off.


func test_paradiso_moon_letting_go() -> void:
	await start_finale(87)
	var moon := act() as D87Moon
	check(moon != null, "no act")
	var them := game.player
	await wait_until(func() -> bool: return them.is_on_floor(), 4.0, "the turf")
	check(not gate_to(88).is_open(), "the way on is open too early")
	var out := moon.to_global(Vector3(1.3, 0, 14.0)) - them.global_position
	them.yaw = atan2(-out.x, -out.z)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return moon.state == D87Moon.FALLING, 12.0, "stepping off the tongue")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return them.velocity.y < -8.0, 3.0, "the fall")
	await wait_until(func() -> bool: return moon.state == D87Moon.RESTING, 14.0, "resting in the air")
	check(moon.player_at().distance_to(D87Moon.REST) < 2.5, "the player rests somewhere else")
	var was := them.yaw
	them._look(Vector2(0.4, 0.0))
	check(absf(them.yaw - was) > 0.3, "nobody can look around while resting")
	check(not Finale.act_is_done(87), "the act is done before the top")
	await wait_until(func() -> bool: return moon.state == D87Moon.WALKING, 60.0, "the gallery")
	await _stands_on(D87Moon.GALLERY, "the gallery")
	check(Finale.act_is_done(87), "the act isn't done on the gallery")
	check(gate_to(88).is_open(), "the way on is still shut")
	# Off the gallery, and softly down.
	them.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return moon.state == D87Moon.SINKING, 8.0, "stepping off the gallery")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return moon.state == D87Moon.WALKING, 40.0, "the way down")
	await _stands_on(D87Moon.LEDGE, "the ledge")
	await end_finale()


## Off every side of the ledge, nobody is stuck or lost.
func test_paradiso_moon_from_every_side() -> void:
	await start_finale(87)
	Facts.put("finale:act:87", true, ["finale"])
	var moon := act() as D87Moon
	moon._again = true
	for degrees: int in [60, 150, 215, 290]:
		var way := Vector3(sin(deg_to_rad(degrees)), 0, cos(deg_to_rad(degrees)))
		game.player.place(moon.to_global(Vector3(0, 1.2, 2.6) + way * 4.4), 0.0)
		await physics_frames(20)
		game.player.yaw = atan2(-way.x, -way.z)
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return moon.state != D87Moon.WALKING, 8.0, "a step off at %d degrees" % degrees)
		Input.action_release(&"forward")
		await wait_until(func() -> bool: return moon.state == D87Moon.WALKING, 60.0, "the gallery from %d degrees" % degrees)
		await _stands_on(D87Moon.GALLERY, "the gallery from %d degrees" % degrees)
	await end_finale()


func test_paradiso_moon_things_to_find() -> void:
	await start_finale(87)
	# The way to the elevator is free.
	game.player.place(act().to_global(Vector3(0, 0.2, 3.2)), 0.0)
	await walk(1.2)
	check(act().player_at().z < 2.1, "something stands before the elevator")
	# Water that rings.
	var beads := prop("beads")
	await _use(beads, "Touch the water")
	check(float(beads.call("ringing", 0)) > 0.3, "the bead doesn't ring")
	# A ribbon to untie.
	var ribbon := prop("ribbon")
	await _use(ribbon, "Untie the ribbon")
	check(bool(ribbon.get("untied")), "the ribbon is still tied")
	# Three mirrors and a light.
	var mirrors := prop("mirrors")
	for i: int in [1, 2]:
		mirrors.call("turn", i)
	mirrors.call("light")
	check(not bool(mirrors.call("is_done")), "the lamp can't be put out")
	mirrors.call("light")
	check(bool(mirrors.call("is_done")), "the three lights can't be seen")
	# She who brightens, and goes when somebody comes too near.
	var sisters := prop("sisters")
	game.player.place(sisters.to_global(sisters.call("before_her") as Vector3) + Vector3.UP * 0.1)
	await wait_until(func() -> bool: return float(sisters.get("bright")) > 0.9, 5.0, "her light")
	game.player.place(sisters.to_global((sisters.call("before_her") as Vector3).lerp(sisters.get("_home") as Vector3, 0.6)) + Vector3.UP * 0.1)
	await wait_until(func() -> bool: return float(sisters.get("sunk")) > 0.9, 5.0, "her going")
	await end_finale()


## Saved in the air, or taken from it by a gate, nobody is lost.
func test_paradiso_moon_left_in_mid_flight() -> void:
	await start_finale(87)
	for when: int in [D87Moon.FALLING, D87Moon.RESTING, D87Moon.RISING]:
		var moon := act() as D87Moon
		game.player.place(moon.to_global(Vector3(0, 0.5, 15.0)), PI)
		await wait_until(func() -> bool: return moon.state == when, 30.0, "state %d" % when)
		game.store()
		await start_game(false)
		equal(game.floors.level, 87, "the level after starting again")
		var again := act() as D87Moon
		await wait_until(func() -> bool: return again.state != D87Moon.WALKING, 4.0, "being carried again after state %d" % when)
		await wait_until(func() -> bool: return again.state == D87Moon.WALKING and game.player.is_on_floor(), 60.0, "ground after state %d" % when)
		check(not game.player.frozen, "the player isn't free")
	var last := act() as D87Moon
	game.player.place(last.to_global(Vector3(0, 0.5, 15.0)), PI)
	await wait_until(func() -> bool: return last.state == D87Moon.RESTING, 30.0, "resting")
	await go_to(88)
	equal(game.floors.level, 88, "the level after a crossing in mid flight")
	check(not game.player.frozen and game.player.collision_mask != 0 and game.player.grip == Player.ACCELERATION and game.player.gravity > 0.0, "the player is still floating on 88")
	await wait_until(func() -> bool: return game.player.is_on_floor(), 5.0, "the ground of 88")
	await end_finale()


func _use(of: Node, prompt: String) -> void:
	for node: Node in of.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			(node as Interactable).use(game.player)
			await physics_frames(2)
			return
	check(false, "nothing with the prompt " + prompt)


func _stands_on(place: Vector3, what: String) -> void:
	await wait_until(func() -> bool: return game.player.is_on_floor(), 4.0, "standing on " + what)
	check(act().player_at().distance_to(place) < 2.0, "the player isn't on " + what)
	check(not game.player.frozen and game.player.gravity == Player.GRAVITY, "the player isn't free on " + what)
