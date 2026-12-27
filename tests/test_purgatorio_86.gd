extends FinaleSuite
## The seventh terrace, done the way a player does it: into the fire and through it, up the stair
## and through the garden to the rim.

var _stuck := ""


func _at() -> Vector3:
	return act().player_at()


func _follow(way: Array, seconds: float, what: String) -> bool:
	var player := game.player
	Input.action_press(&"forward")
	var arrived := true
	for spot: Array in way:
		var to := act().to_global(Vector3(spot[0], 0, spot[1]))
		arrived = await wait_until(func() -> bool:
			var left := Vector2(to.x - player.global_position.x, to.z - player.global_position.z)
			player.yaw = atan2(-left.x, -left.y)
			_stuck = "at %s" % _at()
			return left.length() < 0.4, seconds, "%s, to %s" % [what, spot])
		if not arrived:
			check(false, "stuck " + _stuck)
			break
	Input.action_release(&"forward")
	await physics_frames(3)
	return arrived


func _along(xs: Array) -> Array:
	return xs.map(func(x: float) -> Array: return [x, P86Scene.arc(x)])


func _stand(at: Vector3, yaw := 0.0) -> void:
	game.player.place(act().to_global(at), yaw, 0.0)
	await physics_frames(6)


func _find(from: Node, prompt: String) -> Interactable:
	for node: Node in from.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "nothing to %s" % prompt)
	return null


func test_purgatorio_86_fire_and_garden() -> void:
	await start_finale(86)
	var fire := act() as P86Fire
	var scene := P86Scene.of(game)
	await wait_until(func() -> bool: return game.player.is_on_floor() and _at().x < -30.0, 8.0, "standing at the start")
	check(not gate_to(87).is_open(), "the way on is open before the fire")
	check(scene.night.visible and not scene.day.visible, "the garden can be seen from the terrace")
	await _follow(_along([-33.0, -24.0, -15.0, -8.0]), 12.0, "the terrace")
	check(fire.closeness(_at()) > 0.4, "the fire isn't felt")
	check(not Finale.act_is_done(86), "done before the fire")
	# In, and back out: nothing is lost by it.
	await _follow(_along([-5.4, -3.0]), 12.0, "into the fire")
	check(fire.inside, "not inside the fire at %s" % _at())
	await get_tree().process_frame
	for rock: MeshInstance3D in fire.get(&"_terrace"):
		check(not rock.visible, "the rock of the terrace can come up through the floor of the hall")
	await _follow(_along([-7.5]), 12.0, "out again")
	check(not fire.inside and not Finale.act_is_done(86), "turning back counted")
	check(not (fire.get(&"_terrace") as Array).is_empty() and (fire.get(&"_terrace") as Array)[0].visible, "the terrace is gone outside the fire")
	check(game.player.pace > 0.0, "the player can't move")
	await _follow(_along([-3.0, 0.0, 3.0, 6.6]), 14.0, "through the fire")
	check(Finale.act_is_done(86) and gate_to(87).is_open(), "going through didn't open the way on")
	check(Facts.has(Finale.LAMP_OUT), "the lamp still burns")
	# Up the stair, where the sun comes up.
	await _follow([[8.8, 19.3], [15.5, 19.0], [22.5, 14.4], [29, 7.6], [35, 1.6], [39.5, 0.2]], 14.0, "the stair")
	check(scene.day.visible and not scene.night.visible, "the terrace can be seen from the garden")
	await wait_until(func() -> bool: return scene.hour > 0.99, 30.0, "the sunrise")
	# Along the stream, over it by the stones and to the rim.
	await _follow([[44, 0.4], [48.2, 1.6], [48.3, 6.5], [50.6, 12.8], [55.6, 17.6], [70, 17.6], [88, 17.6], [96, 19], [101.6, 18.8], [101.7, 14.0], [101.8, 12.6], [106, 8.6], [112, 6], [118, 1], [121.6, -0.8]], 20.0, "the garden")
	await walk_through(gate_to(87))
	await end_finale()


func test_purgatorio_86_coming_back() -> void:
	await start_finale(86)
	finale().finish(86)
	await go_to(86)
	await _stand(Vector3(118, P86Garden.height(Vector2(118, 1)) + 0.05, 1), PI / 2.0)
	var scene := P86Scene.of(game)
	await wait_until(func() -> bool: return scene.hour > 0.99, 5.0, "the day for somebody who comes again")
	# The long way down and out by the gate at the other end.
	await _stand(Vector3(39.5, 12.05, 0.2), PI / 2.0)
	await _follow([[35, 1.6], [29, 7.6], [22.5, 14.4], [15.5, 19.0], [8.8, 19.3]], 14.0, "down the stair")
	await _follow(_along([4.0, 0.0, -4.0, -8.0, -20.0, -36.0]), 16.0, "back through the fire")
	await walk_through(gate_to(85))
	await end_finale()


func test_purgatorio_86_brings_back_who_falls() -> void:
	await start_finale(86)
	for at: Vector3 in [Vector3(-20, -6, 30), Vector3(0, -6, 30), Vector3(80, 4, 52), Vector3(136, 3, 0)] as Array[Vector3]:
		game.player.place(act().to_global(at), 0.0)
		await wait_until(func() -> bool: return game.player.is_on_floor() and (_at().y > -0.5 if at.x < 36.0 else _at().y > 11.0), 8.0, "being brought back from %s" % at)
	await end_finale()


## Nobody can walk off the edges, and the streams let people out again.
func test_purgatorio_86_edges() -> void:
	await start_finale(86)
	finale().finish(86)
	for row: Array in [[Vector2(120, 18), -PI * 0.75], [Vector2(80, 30), PI], [Vector2(80, -36), 0.0], [Vector2(127, -1), -PI / 2.0]]:
		var from: Vector2 = row[0]
		await _stand(Vector3(from.x, P86Garden.height(from) + 0.1, from.y), row[1])
		await walk(9.0)
		check(_at().y > 11.0, "walked over the rim to %s from %s" % [_at(), from])
	var line := P86Garden.of(game).line_of("lethe")
	for i: int in [line.size() / 4, line.size() / 2, line.size() * 3 / 4]:
		await _stand(Vector3(line[i].x, 11.6, line[i].y))
		var way := (line[i + 1] - line[i - 1]).normalized().orthogonal()
		await _follow([[line[i].x + way.x * 2.6, line[i].y + way.y * 2.6]], 6.0, "out of Lethe")
	await end_finale()


func test_purgatorio_86_small_things() -> void:
	await start_finale(86)
	finale().finish(86)
	await go_to(86)
	var pageant := prop("pageant") as P86Pageant
	var garden := P86Garden.of(game)
	await _stand(Vector3(-7.4, 0.05, P86Scene.arc(-7.4)), -PI / 2.0)
	await use(_find(act(), "Reach into the fire"), "the fire")
	# A flower for the water.
	var spot: Array = P86Scene.data().spots.matelda
	await _stand(Vector3(float(spot[0]) + 1.2, 12.1, float(spot[1]) + 1.0))
	await use(_find(pageant, "Take a flower"), "Matelda's flowers")
	check(Hands.has(game, "p86_flower"), "no flower in the hand")
	await _stand(Vector3(48.6, 12.05, 4.0), -PI / 2.0)
	var water := _find(pageant, "Set the flower on the water")
	await wait_until(func() -> bool: return water.collision_layer != 0, 3.0, "the stream to be near")
	water.use(game.player)
	check(not Hands.has(game, "p86_flower"), "the flower is still in the hand")
	await wait_until(func() -> bool: return (pageant.get(&"_afloat") as Array).size() > 2, 20.0, "others to follow the flower")
	# The rings, the car and the tree.
	for one: Node in pageant.find_children("*", "Interactable", true, false):
		if (one as Interactable).prompt == "Dance":
			(one as Interactable).use(game.player)
	check(not pageant.bloomed, "the tree blooms already")
	_find(pageant, "Touch the chariot").use(game.player)
	check(pageant.bloomed and (pageant.get(&"_leaves") as Node3D).visible, "the tree is still bare")
	# Both rivers.
	await _stand(Vector3(109.6, P86Garden.height(Vector2(109.6, 11.8)) + 0.1, 11.8), -PI / 2.0)
	await use(_find(pageant, "Drink from Lethe"), "Lethe")
	_find(pageant, "Drink from Eunoe").use(game.player)
	await physics_frames(60)
	check(float(garden.lethe.get_shader_parameter(&"silver_at")) > 1.0, "Lethe didn't wake")
	# What happened is remembered.
	var kept := pageant.capture()
	pageant.bloomed = false
	pageant.restore(kept)
	check(pageant.bloomed, "the tree forgot")
	await end_finale()
