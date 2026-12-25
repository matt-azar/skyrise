extends FinaleSuite
## The pond of Mercury: kneeling, waiting, and the way over the water.


func _pond() -> D88Pond:
	return act() as D88Pond


func _stand_at(turn: float, r: float, y: float) -> void:
	var pond := _pond()
	game.player.place(pond.to_global(D88Pond.at(turn, r, y)), PI - deg_to_rad(turn), 0.0)
	await physics_frames(12)


func _walk_over() -> void:
	var pond := _pond()
	Input.action_press(&"forward")
	for i: int in D88Pond.STONES:
		var goal := pond.to_global(pond.stone_at(i))
		var near := func() -> bool:
			var to := goal - game.player.global_position
			game.player.yaw = atan2(-to.x, -to.z)
			return Vector2(to.x, to.z).length() < 0.35
		await wait_until(near, 6.0, "stone %d" % i)
		check(game.player.global_position.y > pond.global_position.y + D88Pond.WATER - 0.1, "stone %d doesn't hold" % i)
	Input.action_release(&"forward")


func test_paradiso_pond() -> void:
	await start_finale(88)
	var pond := _pond()
	check(pond != null, "no pond")
	check(game.player.is_on_floor(), "the player isn't on the shore")
	check(not gate_to(89).is_open(), "the way on is open too early")
	# From the gate straight ahead is the place to kneel, and nothing comes to who only stands there.
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z < 17.6, 8.0, "the walk to the edge")
	Input.action_release(&"forward")
	await physics_frames(60)
	check(pond.progress == 0.0, "the lights come to someone who stands")
	Input.action_press(&"crouch")
	await wait_until(func() -> bool: return pond.progress > 9.0, 20.0, "the first light")
	# Moving only makes them wait.
	Input.action_press(&"left")
	await physics_frames(30)
	Input.action_release(&"left")
	var came := pond.progress
	check(came > 8.9, "moving lost what had come")
	Input.action_release(&"crouch")
	await physics_frames(90)
	check(absf(pond.progress - came) < 0.6, "they come while the player stands")
	Input.action_press(&"crouch")
	await wait_until(func() -> bool: return Finale.act_is_done(88), 60.0, "the path")
	Input.action_release(&"crouch")
	await physics_frames(30)
	check(gate_to(89).is_open(), "the way on is still shut")
	await _walk_over()
	await walk(0.6)
	check(game.player.global_position.y > pond.global_position.y - 0.2, "the player isn't on the island")
	var gate := gate_to(89)
	check(gate.to_local(game.player.global_position).z > 0.0, "the player came out behind the gate")
	await end_finale()


func test_paradiso_pond_from_another_side() -> void:
	await start_finale(88)
	var pond := _pond()
	await _stand_at(78.0, 18.8, 0.1)
	Input.action_press(&"crouch")
	await wait_until(func() -> bool: return pond.progress >= D88Pond.LENGTH, 70.0, "the path")
	Input.action_release(&"crouch")
	check(absf(pond.turn - 78.0) < 2.0, "the path doesn't start where the player knelt")
	await physics_frames(20)
	await _walk_over()
	# It lies there for who comes back.
	await go_to(89)
	await go_to(88)
	pond = _pond()
	check(pond.is_done() and pond.progress >= D88Pond.LENGTH, "the path is gone")
	check(absf(pond.turn - 78.0) < 2.0, "the path lies somewhere else")
	await _walk_over()
	await end_finale()


func test_paradiso_pond_lets_nobody_drown() -> void:
	await start_finale(88)
	var pond := _pond()
	# Who wades in is turned back, and can climb out by walking.
	await _stand_at(140.0, 17.0, 0.0)
	await walk(3.0)
	var r := Vector2(game.player.global_position.x, game.player.global_position.z).length()
	check(r > 13.5, "the player waded %.1f m from the middle" % r)
	game.player.yaw = deg_to_rad(-140.0)
	await walk(4.0)
	check(game.player.global_position.y > pond.global_position.y - 0.05, "the player can't climb out")
	# In the middle of the pond they are carried back too.
	await _stand_at(100.0, 9.0, 0.5)
	await wait_until(func() -> bool: return Vector2(game.player.global_position.x, game.player.global_position.z).length() > 14.5, 8.0, "the pond to carry the player back")
	# And from the path's side, once it is there.
	finale().finish(88)
	await go_to(89)
	await go_to(88)
	pond = _pond()
	await _stand_at(180.0, 10.0, 0.4)
	game.player.place(pond.stone_at(10) + pond.global_position + D88Pond.at(180.0, 1.0).cross(Vector3.UP) * 2.4)
	await physics_frames(20)
	var to := pond.to_global(pond.stone_at(10)) - game.player.global_position
	game.player.yaw = atan2(-to.x, -to.z)
	await walk(1.0)
	check(game.player.global_position.y > pond.global_position.y + D88Pond.WATER - 0.1, "the player can't get back on the path")
	game.player.place(pond.to_global(Vector3(0, -9, 0)))
	await physics_frames(20)
	check(game.player.global_position.y > pond.global_position.y - 1.0, "who falls out isn't put back")
	await end_finale()


func test_paradiso_pond_things() -> void:
	await start_finale(88)
	var pond := _pond()
	var finds := prop("finds") as D88Finds
	var uses: Dictionary[String, Interactable] = {}
	for found: Node in finds.find_children("*", "Area3D", true, false):
		if found is Interactable:
			uses[(found as Interactable).prompt] = found as Interactable
	for prompt: String in ["Strike", "Turn", "Blow", "Open"]:
		check(uses.has(prompt), "nothing to do: " + prompt)
	uses["Strike"].use(game.player)
	uses["Blow"].use(game.player)
	uses["Turn"].use(game.player)
	await wait_until(func() -> bool: return pond.heaven > 1.0, 12.0, "the great rings to turn")
	var book := uses["Open"]
	book.use(game.player)
	await wait_until(func() -> bool: return book.prompt == "Touch the page" and not finds._busy, 6.0, "the book to open")
	book.use(game.player)
	await wait_until(func() -> bool: return not finds._busy, 12.0, "the useless words to go")
	check(finds._useless.all(func(label: Label3D) -> bool: return label.modulate.a < 0.01), "useless words are left")
	check(finds._kept.all(func(label: Label3D) -> bool: return label.modulate.a > 0.99), "the laws are gone")
	book.use(game.player)
	await wait_until(func() -> bool: return book.prompt == "Open" and not finds._busy, 6.0, "the book to shut")
	await wait_until(func() -> bool: return finds._flying < 0.0, 20.0, "the feather to come back")
	await end_finale()
