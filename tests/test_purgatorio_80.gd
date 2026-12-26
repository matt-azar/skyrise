extends FinaleSuite
## The first terrace, done the way a player does it.


func test_purgatorio_gate_and_stone() -> void:
	await start_finale(80)
	var gate := prop("gate") as P80Gate
	var pride := act() as P80Pride
	check(gate != null and pride != null, "no gate or act")
	check(not gate_to(81).is_open(), "the way on is open too early")
	# From the beach up the path to the gate, on foot.
	game.player.place(pride.to_global(Vector3(0.5, 0.2, 9.0)), PI)
	for at: Vector2 in [Vector2(-3.0, 11.6), Vector2(-7.6, 14.6), Vector2(-11.6, 16.0), Vector2(-13.6, 14.0), Vector2(-12.4, 10.2), Vector2(-9.6, 7.2), Vector2(-8.0, 5.2), Vector2(-8.0, 2.5)]:
		await _walk_to(pride, at)
	check(pride.player_at().y > 8.2, "the steps don't carry the player up")
	check(not gate.is_open, "the gate is open too early")
	await wait_until(func() -> bool: return gate.is_open, 20.0, "the keys to turn by themselves")
	equal(gate.turned, 2, "keys turned")
	await wait_until(func() -> bool: return gate._solid.disabled, 6.0, "the doors to swing out of the way")
	# Through the crack to the terrace.
	for at: Vector2 in [Vector2(-8.0, -0.4), Vector2(-7.3, -3.0), Vector2(-8.1, -5.6), Vector2(-6.9, -8.2), Vector2(-6.3, -11.0)]:
		await _walk_to(pride, at)
	check(pride.player_at().y > 11.7, "the crack doesn't lead to the terrace")
	# The stone, put down once and taken again.
	pride.take(game.player, 0)
	check(pride.carrying, "the stone isn't taken")
	await wait_until(func() -> bool: return game.player.bow > 0.99, 4.0, "the back to bend")
	game.player._look(Vector2(0, 2.0))
	check(game.player.pitch < deg_to_rad(-30), "a bent player can look up")
	pride.put_down()
	check(not pride.carrying, "the stone can't be put down")
	await wait_until(func() -> bool: return game.player.bow < 0.01, 4.0, "the back to straighten")
	pride.take(game.player, 0)
	await physics_frames(60)
	for s: float in [6.0, 14.0, 22.0, 30.0, 38.0]:
		var to := P80Pride.on(s, 2.6)
		await _walk_to(pride, Vector2(to.x, to.z), 14.0)
	check(not Finale.act_is_done(80), "the act is done too early")
	var place := P80Pride.on(P80Pride.SOCKET, 1.5)
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		_face(pride, Vector2(place.x, place.z))
		return pride.is_set, 12.0, "the stone to find its place")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return Finale.act_is_done(80), 14.0, "the sun")
	check(gate_to(81).is_open(), "the way on is still shut")
	check(not game.player.frozen, "the player can't walk")
	equal(Finale.marks(), 6, "marks left")
	await wait_until(func() -> bool: return game.player.bow < 0.01, 8.0, "the back to straighten at last")
	await end_finale()


func test_purgatorio_stones_lie_on_the_ground() -> void:
	await start_finale(80)
	var pride := act() as P80Pride
	for i: int in P80Pride.STONES.size():
		_check_lies(pride, i, "before")
		check(pride._shades[i].visible, "stone %d has no dark at its foot" % i)
	for i: int in P80Pride.STONES.size():
		game.player.place(pride.to_global(P80Pride.on(10.0 + i * 5.0, 2.6, 0.1)))
		if i == 0:
			Hands.of(game.player).take(Held.new(&"test_thing", "Thing"))
		pride.take(game.player, i)
		check(Hands.carried(pride) == null, "something else is still in the hands under the stone")
		check(pride.carrying, "stone %d isn't taken" % i)
		await wait_until(func() -> bool: return not pride._stones[i].visible, 4.0, "stone %d to come onto the back" % i)
		pride.put_down()
		check(pride._stones[i].visible, "stone %d is gone" % i)
		_check_lies(pride, i, "put down")
		await wait_until(func() -> bool: return game.player.bow < 0.01, 4.0, "the back to straighten")
	# Let go before it is up.
	pride.take(game.player, 1)
	await physics_frames(6)
	pride.put_down()
	await wait_until(func() -> bool: return game.player.bow < 0.01, 4.0, "the back to straighten")
	_check_lies(pride, 1, "let go at once")
	await end_finale()


## A flat side touches the ground and sinks in a little.
func _check_lies(pride: P80Pride, which: int, when: String) -> void:
	var stone := pride._stones[which]
	var heights: Array[float] = []
	for at: Vector3 in (stone.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		heights.append((stone.transform * at).y - P80Pride.HIGH)
	var low: float = heights.min()
	check(absf(low + P80Pride.SUNK) < 0.006, "stone %d, %s: its lowest point is at %.3f" % [which, when, low])
	var touching := heights.filter(func(high: float) -> bool: return high < 0.0).size()
	check(touching > 60, "stone %d, %s: it stands on a point, %d of its points touch the ground" % [which, when, touching])


func test_purgatorio_terrace_brings_back_who_falls() -> void:
	await start_finale(80)
	var pride := act() as P80Pride
	game.player.place(pride.to_global(P80Pride.on(20.0, 3.0, 0.1)))
	await wait_until(func() -> bool: return game.player.is_on_floor(), 3.0, "standing on the terrace")
	await physics_frames(3)
	game.player.place(pride.to_global(P80Pride.on(20.0, 8.0, -1.0)))
	await wait_until(func() -> bool: return pride.player_at().y > 11.5 and game.player.is_on_floor(), 6.0, "coming back to the terrace")
	# And out of the sea.
	game.player.place(pride.to_global(Vector3(30, -1.0, 20)))
	await wait_until(func() -> bool: return pride.player_at().y > -0.8 and game.player.is_on_floor(), 6.0, "coming back to the beach")
	await end_finale()


func test_purgatorio_shore_has_things_to_find() -> void:
	await start_finale(80)
	var shore := prop("shore") as P80Shore
	await wait_until(func() -> bool: return shore._boat != null, 6.0, "the boat")
	shore._pick_reed(game.player)
	check(shore._reed.has_meta(&"growing"), "the reed isn't plucked")
	await wait_until(func() -> bool: return not shore._reed.has_meta(&"growing"), 6.0, "the reed to grow again")
	shore._wash(game.player)
	check(shore._washing, "nothing washes")
	await wait_until(func() -> bool: return not shore._washing, 8.0, "the water to dry")
	game.player.place(shore.to_global(Vector3(5.5, 0.2, 9.0)))
	await wait_until(func() -> bool:
		var way := (shore._boat.global_position - game.player.camera.global_position).normalized()
		game.player.yaw = atan2(-way.x, -way.z)
		game.player.pitch = 0.0
		return shore.is_near, 8.0, "the boat to come")
	for canto: int in [1, 2, 9, 10, 11, 12]:
		check(prop("canto_%d" % canto) != null, "no canto %d" % canto)
	await end_finale()


func test_purgatorio_terrace_after_the_act() -> void:
	await start_finale(80)
	Facts.put("finale:act:80", true, ["finale"])
	await go_to(81)
	await go_to(80)
	var pride := act() as P80Pride
	check(pride.is_set, "the stone isn't in its place")
	check((prop("gate") as P80Gate).is_open, "Peter's gate is shut")
	check(gate_to(81).is_open(), "the way on is shut")
	await end_finale()


func _face(from: Prop, at: Vector2) -> void:
	var way := from.to_global(Vector3(at.x, 0, at.y)) - game.player.global_position
	game.player.yaw = atan2(-way.x, -way.z)


func _walk_to(from: FinaleAct, at: Vector2, seconds := 9.0) -> void:
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		_face(from, at)
		var here := from.player_at()
		return Vector2(here.x, here.z).distance_to(at) < 0.45, seconds, "the way to %s" % at)
	Input.action_release(&"forward")
