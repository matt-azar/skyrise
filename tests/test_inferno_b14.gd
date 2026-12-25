extends FinaleSuite
## The Styx, crossed the way a player does it: two fires, standing still, and the boat.


func _at() -> Vector3:
	return act().player_at()


func _follow(way: Array, seconds: float) -> void:
	var player := game.player
	Input.action_press(&"forward")
	for spot: Array in way:
		var to := act().to_global(Vector3(spot[0], 0, spot[1]))
		await wait_until(func() -> bool:
			var left := Vector2(to.x - player.global_position.x, to.z - player.global_position.z)
			player.yaw = atan2(-left.x, -left.y)
			return left.length() < 0.35, seconds, "to %s" % [spot])
	Input.action_release(&"forward")
	await physics_frames(4)


## Up the stair of the tower, once round it.
func _climb(ferry: B14Ferry) -> void:
	var way: Array = [[-7.4, 24.2]]
	for i: int in 23:
		var a := deg_to_rad(B14Ferry.START + 6.0 + i * 14.0)
		way.append([B14Ferry.TOWER.x + cos(a) * 4.35, B14Ferry.TOWER.y + sin(a) * 4.35])
	way.append([-7.4, 21.4])
	await _follow(way, 10.0)
	check(ferry.player_at().y > B14Ferry.TOP - 0.1, "the player isn't on top of the tower: %s" % ferry.player_at())


func test_inferno_styx() -> void:
	await start_finale(-14)
	var ferry := act() as B14Ferry
	check(ferry != null and game.player.is_on_floor(), "nothing to stand on")
	check(not gate_to(-15).is_open(), "the way on is open too early")
	await _follow([[0, 30], [-3.0, 26.5]], 14.0)
	await _climb(ferry)
	for fire: Interactable in ferry.get(&"_fires") as Array[Interactable]:
		var there := ferry.to_local(fire.global_position)
		await _follow([[there.x + 0.3, there.z + 1.3]], 8.0)
		await use(fire, "a fire")
	equal(ferry.lit, 2, "fires lit")
	await wait_until(func() -> bool: return ferry.state == B14Ferry.COMING, 12.0, "the third fire")
	# Down again. Nothing comes while the player is on their way.
	await physics_frames(60)
	check(ferry.nearness() < 0.02, "the boat comes without anybody waiting")
	game.player.place(ferry.to_global(Vector3(1.0, 1.4, 17.5)), 0.0, 0.0)
	await _follow([[4, 13], [4, 8]], 10.0)
	var began := Engine.get_physics_frames()
	await wait_until(func() -> bool: return ferry.nearness() > 0.3, 20.0, "the boat to come")
	# Pacing stops it, and looking round doesn't.
	Input.action_press(&"back")
	await physics_frames(50)
	Input.action_release(&"back")
	Input.action_press(&"forward")
	await physics_frames(50)
	var stopped := ferry.nearness()
	await physics_frames(40)
	Input.action_release(&"forward")
	check(ferry.nearness() - stopped < 0.01, "the boat comes to one who paces")
	await wait_until(func() -> bool:
		game.player.yaw += 0.02
		return ferry.state == B14Ferry.MOORED, 45.0, "the boat to land")
	var took := float(Engine.get_physics_frames() - began) / Engine.physics_ticks_per_second
	check(took < 45.0, "waiting took %.0f seconds" % took)
	check(ferry.waited > 22.0, "it took only %.0f seconds of standing still" % ferry.waited)
	await use(ferry.get(&"_board") as Interactable, "the boat")
	began = Engine.get_physics_frames()
	await wait_until(func() -> bool: return ferry.get(&"_gripped") == 1, 30.0, "somebody to take hold")
	await wait_until(func() -> bool: return ferry.get(&"_gripped") == 2, 30.0, "him to be left behind")
	await wait_until(func() -> bool: return Finale.act_is_done(-14), 40.0, "the far side")
	took = float(Engine.get_physics_frames() - began) / Engine.physics_ticks_per_second
	check(took < 50.0, "the crossing took %.0f seconds" % took)
	await physics_frames(10)
	check(gate_to(-15).is_open(), "the way on is still shut")
	check(not game.player.frozen and game.player.is_on_floor() and _at().z < -65.0, "the player isn't on the landing: %s" % _at())
	await _follow([[0, -70], [0, -73.5]], 8.0)
	await walk_through(gate_to(-15))
	# Back again, the boat waits at the city, and takes them both ways.
	await walk_through(gate_to(-14))
	ferry = act() as B14Ferry
	await physics_frames(10)
	check(_at().z < -65.0, "coming back leads to the wrong shore")
	equal(ferry.get(&"_side"), 1, "the side the boat is on")
	for side: int in [0, 1]:
		var from := B14Ferry.LANDINGS[1 - side]
		game.player.place(ferry.to_global(from + Vector3.UP * 0.1), 0.0, 0.0)
		await physics_frames(10)
		await use(ferry.get(&"_board") as Interactable, "the boat")
		await wait_until(func() -> bool: return ferry.state == B14Ferry.MOORED and ferry.get(&"_side") == side, 60.0, "the way to side %d" % side)
		await physics_frames(10)
		check(game.player.is_on_floor() and _at().distance_to(B14Ferry.LANDINGS[side]) < 1.0, "not on landing %d: %s" % [side, _at()])
	await end_finale()


func test_inferno_styx_again_from_the_near_side() -> void:
	await start_finale(-14)
	finale().finish(-14)
	await go_to(-14)
	var ferry := act() as B14Ferry
	await physics_frames(10)
	equal(ferry.state, B14Ferry.MOORED, "the boat")
	equal(ferry.get(&"_side"), 0, "its side")
	check(gate_to(-15).is_open(), "the way on shut again")
	await end_finale()


func test_inferno_styx_puts_back_who_falls() -> void:
	await start_finale(-14)
	for row: Array in [[Vector3(8.0, -0.3, 2), true], [Vector3(0, -6, 20), true], [Vector3(-14, 6, -20), true], [Vector3(12, 0.2, -66), false]]:
		game.player.place(act().to_global(row[0] as Vector3), 0.0)
		await physics_frames(3)
		await wait_until(func() -> bool: return game.player.is_on_floor() and _at().y > 0.1, 8.0, "being brought back from %s" % row[0])
		check((_at().z > -30.0) == row[1], "put back on the wrong side from %s" % row[0])
	# Wading out from the shore, a step back.
	game.player.place(act().to_global(Vector3(-3.2, 1.2, 14.5)), 0.0)
	await physics_frames(60)
	var before := _at()
	Input.action_press(&"forward")
	await physics_frames(500)
	Input.action_release(&"forward")
	await physics_frames(30)
	check(_at().y > -0.45 and _at().distance_to(before) < 14.0, "lost in the marsh: %s" % _at())
	await end_finale()


func test_inferno_styx_things_to_find() -> void:
	await start_finale(-14)
	var finds := prop("finds") as B14Finds
	var player := game.player
	var bell := func(prompt: String) -> Interactable:
		for node: Node in finds.find_children("*", "Interactable", true, false):
			if (node as Interactable).prompt == prompt:
				return node as Interactable
		return null
	player.place(finds.to_global(Vector3(6.3, 1.4, 17.4)))
	await physics_frames(30)
	await use(bell.call("Ring the bell") as Interactable, "the bell")
	check(float(finds.get(&"_rung")) < 1.0, "the bell didn't ring")
	player.place(finds.to_global(Vector3(-0.2, 1.3, 14.4)))
	await physics_frames(30)
	await use(bell.call("Push the boat") as Interactable, "the old boat")
	await wait_until(func() -> bool: return finds.afloat >= 1.0, 6.0, "the old boat to float")
	player.place(finds.to_global(Vector3(5.1, 0.7, 9.3)))
	await physics_frames(10)
	await use(bell.call("Touch the water") as Interactable, "the water")
	await wait_until(func() -> bool: return (finds.get(&"_hand") as Node3D).position.y > 0.0, 6.0, "a hand")
	player.place(finds.to_global(Vector3(0.9, 1.3, 17.6)))
	await physics_frames(30)
	await use(bell.call("Pick up the horseshoe") as Interactable, "the horseshoe")
	check(Hands.has(player, "horseshoe"), "no horseshoe in the hand")
	player.place(finds.to_global(Vector3(4.0, 0.7, 7.6)), 0.0, 0.1)
	await physics_frames(5)
	await press(&"use_held")
	check(not Hands.has(player, "horseshoe"), "the horseshoe wasn't thrown")
	await wait_until(func() -> bool: return bell.call("Pick up the horseshoe") != null and (bell.call("Pick up the horseshoe") as Interactable).enabled, 40.0, "the marsh to give it back")
	# The stone.
	var stone := prop("canto_8") as FinaleCanto
	player.place(stone.to_global(Vector3(0, 0.35, 1.25)), stone.global_rotation.y, 0.0)
	await physics_frames(20)
	await look_at_point((stone.find_child("Read", true, false) as Node3D).global_position)
	equal(player.target, stone.find_child("Read", true, false), "the canto can't be read")
	await end_finale()
