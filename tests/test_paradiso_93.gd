extends FinaleSuite
## Saturn: the ladder is climbed the way a player does it, and in the end by looking up.


func test_saturn_climb() -> void:
	await start_finale(93)
	var climb := act() as D93Climb
	check(climb != null, "no ladder")
	check(game.player.is_on_floor(), "the player isn't in the cloister")
	check(not gate_to(94).is_open(), "the way on is open too early")
	# From the gate to the ladder on foot, with nothing but forward: walking against it takes hold.
	game.player.pitch = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		_face(climb, Vector3(0, 0, 0) - climb.player_at())
		return climb.state == D93Climb.ON, 20.0, "the ladder to be taken hold of")
	game.player.yaw = climb.global_rotation.y
	await wait_until(func() -> bool: return climb.height > 4.0, 14.0, "the first rungs")
	# Let go. Nobody falls.
	Input.action_release(&"forward")
	await physics_frames(90)
	var left := climb.height
	await physics_frames(120)
	check(absf(climb.height - left) < 0.4, "whoever lets go falls")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return climb.height > D93Climb.LOOK_FROM, 70.0, "the climb")
	await physics_frames(600)
	check(climb.height < D93Climb.FLOATS + 1.0, "forward still helps up there")
	check(not climb.is_done(), "done without looking up")
	Input.action_release(&"forward")
	# Only looking up.
	game.player.pitch = 1.1
	await wait_until(func() -> bool: return climb.state == D93Climb.AWAY, 40.0, "being lifted into the light")
	check(climb.is_done(), "the act isn't done")
	check(gate_to(94).is_open(), "the way on is still shut")
	check(climb.player_at().y > D93Hall.TOP - 0.5, "the player isn't in the crown")
	check(not game.player.frozen and game.player.gravity == Player.GRAVITY, "the player isn't given back")
	await physics_frames(60)
	check(game.player.is_on_floor(), "the crown doesn't hold")
	await walk_through(gate_to(94))
	await end_finale()


func test_saturn_way_down() -> void:
	Building.with_finale = true
	await start_finale(93)
	Facts.put("finale:act:93", true, ["finale"])
	await go_to(94)
	await go_to(93)
	var climb := act() as D93Climb
	check(climb.is_done() and gate_to(94).is_open(), "the way on is shut again")
	# Whoever comes back through the upper gate walks into the opening, and floats down.
	game.player.place(climb.to_global(Vector3(0, D93Hall.TOP + 0.05, -9.0)))
	await physics_frames(30)
	check(game.player.is_on_floor(), "the crown doesn't hold")
	_handle(climb, "Go down").use(game.player)
	await wait_until(func() -> bool: return climb.state == D93Climb.AWAY, 45.0, "floating down")
	await physics_frames(60)
	check(climb.player_at().y < 1.0 and game.player.is_on_floor(), "the player isn't at the foot")
	# And up again by looking up, from the first rungs.
	_handle(climb, "Climb").use(game.player)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return climb.height > 2.2, 12.0, "the first rungs")
	Input.action_release(&"forward")
	game.player.pitch = 1.2
	await wait_until(func() -> bool: return climb.state == D93Climb.AWAY, 45.0, "being lifted")
	check(climb.player_at().y > D93Hall.TOP - 0.5, "the player isn't in the crown")
	await end_finale()


func test_saturn_catches_who_falls() -> void:
	await start_finale(93)
	var climb := act() as D93Climb
	game.player.place(climb.to_global(Vector3(40, -14, 3)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
	check(climb.player_at().length() < 26.0, "the player came down in the wrong place")
	# Whoever drops into the opening of the crown floats.
	game.player.place(climb.to_global(Vector3(0.5, D93Hall.TOP - 1.0, 2.0)))
	await wait_until(func() -> bool: return climb.state == D93Climb.ON, 3.0, "the light to take hold")
	await wait_until(func() -> bool: return climb.state == D93Climb.AWAY, 45.0, "floating down")
	# Leaving in the middle of the climb gives the player back.
	_handle(climb, "Climb").use(game.player)
	check(game.player.frozen, "the ladder doesn't hold the player")
	await go_to(92)
	check(not game.player.frozen and game.player.gravity == Player.GRAVITY, "the player stays bound")
	await end_finale()


func test_saturn_things_to_find() -> void:
	await start_finale(93)
	var player := game.player
	var wheel := prop("wheel") as D93Wheel
	_handle(wheel, "Touch the light").use(player)
	await physics_frames(480)
	check(wheel.speed > 5.0 and wheel.gathered > 0.9, "the light doesn't whirl")
	var bell := prop("bell") as D93Bell
	_handle(bell, "Pull the rope").use(player)
	await physics_frames(40)
	check(absf(bell.swing) > 0.1, "the bell hangs still")
	var spring := prop("spring") as D93Spring
	player.place(spring.to_global(Vector3(0, 0.05, 1.6)))
	_handle(spring, "Fill the bowl").use(player)
	await wait_until(func() -> bool: return spring.full, 8.0, "the bowl to be filled")
	_handle(spring, "Drink").use(player)
	await wait_until(func() -> bool: return not spring.full, 8.0, "the bowl to be emptied")
	var hall := D93Hall.of(wheel)
	var before := hall.great_pearl()
	player.place(hall.to_global(D93Hall.on(130.0, 9.0, D93Hall.TOP + 0.05)))
	await physics_frames(300)
	check(hall.great_pearl().distance_to(before) > 0.5, "the largest pearl stays where it is")
	await end_finale()


func _handle(of: Node, prompt: String) -> Interactable:
	for node: Node in of.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "nothing says " + prompt)
	return null


func _face(climb: D93Climb, way: Vector3) -> void:
	game.player.yaw = atan2(-way.x, -way.z) + climb.global_rotation.y
