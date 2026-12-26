extends TestSuite
## The stone on rollers in the second ring, and the floating lights of the lost pool.


func test_basement_deep_play_stone_on_rollers() -> void:
	await start_on(-9)
	var row := _prop("StoneRow") as DeepStoneRow
	await _stand(row, Vector3(-1.45, 0, 0.0), Vector3(0, 0.8, 0))
	check(not row.seated and is_zero_approx(row.at), "the stone does not start at its place")
	# Pushed until its front edge comes down.
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return row._down == 1, 12.0, "the stone to run off its rollers")
	Input.action_release(&"forward")
	var tipped := row.at
	check(tipped > 0.6 and tipped < 3.0, "it tipped at %.2f" % tipped)
	await _stand(row, Vector3(row.at - 1.3, 0, 0.0), Vector3(row.at, 0.8, 0))
	Input.action_press(&"forward")
	await physics_frames(60)
	Input.action_release(&"forward")
	check(absf(row.at - tipped) < 0.02, "it moved with its edge on the ground")
	# Back a little from the other side, and a roller in front.
	await _stand(row, Vector3(row.at + 1.25, 0, 0.0), Vector3(row.at, 0.8, 0))
	await use(row.find_child("PushBack", true, false) as Interactable, "the front of the stone")
	await wait_until(func() -> bool: return row.speed == 0.0, 6.0, "the stone to stop")
	check(row._down == 0, "it is still tipped")
	var notes := 0
	while not row.seated and notes < 14: # Every roller left behind goes to the front.
		notes += 1
		await _bring_roller(row)
		await _stand(row, Vector3(row.at - 1.3, 0, 0.0), Vector3(row.at, 0.8, 0))
		var from := row.at
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return row._down == 1 or row.seated or row.at > from + 0.75, 14.0, "the stone to roll on from %.2f" % from)
		Input.action_release(&"forward")
		if row._down == 1:
			await _stand(row, Vector3(row.at + 1.25, 0, 0.0), Vector3(row.at, 0.8, 0))
			row._shove(game.player, -1.0)
		await wait_until(func() -> bool: return row.speed == 0.0, 6.0, "the stone to stop")
	check(row.seated, "the stone never got there: %.2f after %d rollers" % [row.at, notes])
	check(notes >= 3, "only %d rollers were needed" % notes)
	await _stand(row, Vector3(row.at, 0, 1.2), Vector3(row.at, 0.8, 0))
	await use(row.find_child("Knock", true, false) as Interactable, "the stone")
	# It stays there.
	await _again(-9)
	row = _prop("StoneRow") as DeepStoneRow
	check(row.seated and absf(row.at - DeepStoneRow.SEAT) < 0.01, "the stone went back")


func test_basement_deep_play_rollers_are_never_lost() -> void:
	await start_on(-9)
	var row := _prop("StoneRow") as DeepStoneRow
	await _stand(row, Vector3(1.4, 0, 1.9), Vector3(1.3, 0.08, 1.1))
	(row.find_child("Roller4", true, false) as Interactable).use(game.player)
	check(Hands.has(row, DeepStoneRow.ID), "no roller in hand")
	row._lay(game.player) # Not looking at the planks.
	Hands.of(game.player).put_down()
	await physics_frames(130)
	check(not row._rollers[4].visible, "a roller lies by the wall and on the floor")
	await _again(-9)
	row = _prop("StoneRow") as DeepStoneRow
	check(row._rollers.all(func(one: Node3D) -> bool: return one.visible), "a roller is gone")


func test_basement_deep_play_lights_on_the_pool() -> void:
	await start_on(-8)
	var lights := _prop("PoolLights") as DeepPoolLights
	await _stand(lights, Vector3(-29.6, 0, 31.3), Vector3(-29.6, 0.7, 32.4))
	await use(lights.find_child("Take", true, false) as Interactable, "the lights")
	check(Hands.has(lights, DeepPoolLights.ID), "no light in hand")
	await _stand(lights, Vector3(-24.8, 0, 29.35), Vector3(-25.3, -0.35, 27.6)) # A lamp stone is just ahead.
	await press(Hands.USE)
	equal(lights._afloat.size(), 1, "lights on the water")
	check(not Hands.has(lights, DeepPoolLights.ID), "still in hand")
	var one := lights._afloat[0]
	var from := one.at
	lights._waters.ripple(one.at + Vector2(0.12, 1.0), 1.4)
	await physics_frames(150)
	check(one.at.y < from.y - 0.15, "the ripple did not move it: %s from %s" % [one.at, from])
	for i: int in 12:
		if lights.lit[4]:
			break
		var stone := Vector2(-25.6, 25.4)
		lights._waters.ripple(one.at + (one.at - stone).normalized() * 0.8, 1.4)
		await physics_frames(130)
	check(lights.lit[4], "it never lit the lamp stone, at %s" % one.at)
	# A second one, thrown.
	lights._on_take(game.player)
	await _stand(lights, Vector3(-31.0, 0, 29.6), Vector3(-31.4, 0.4, 26.0))
	Hands.of(game.player).throw(0.1)
	await wait_until(func() -> bool: return lights._afloat.size() == 2, 4.0, "the thrown light to float")
	var places: Array = lights._afloat.map(func(other: DeepPoolLights.Afloat) -> Vector2: return other.at)
	await _again(-8)
	lights = _prop("PoolLights") as DeepPoolLights
	equal(lights._afloat.size(), 2, "lights after loading")
	check(lights.lit[4] and lights.lit.count(true) == 1, "the lamp stones forgot")
	check(lights._afloat[1].at.distance_to(places[1]) < 0.6, "a light moved")


func _bring_roller(row: DeepStoneRow) -> void:
	var which := -1
	for i: int in DeepStoneRow.ROLLERS: # One left behind, or one by the wall.
		if row._handles[i].enabled and (is_nan(row._spots[i]) or row._spots[i] < row.at):
			which = i
	if which < 0:
		return
	row._handles[which].use(game.player)
	var ahead := minf(row.at + DeepStoneRow.LONG / 2.0 + 0.3, DeepStoneRow.PLINTH - 0.1)
	await _stand(row, Vector3(ahead, 0, 1.15), Vector3(ahead, 0.1, 0))
	await press(Hands.USE)
	if Hands.has(row, DeepStoneRow.ID): # The footing is already under its front.
		Hands.of(game.player).discard()


func _prop(id: String) -> Node:
	return game.floors.floor_root.get_node("Generated/Props/" + id)


func _stand(prop: Node3D, at: Vector3, look: Vector3) -> void:
	game.player.place(prop.global_transform * at + Vector3.UP * 0.03, 0.0)
	await physics_frames(3)
	await look_at_point(prop.global_transform * look)
	await physics_frames(2)


func _again(level: int) -> void:
	game.store()
	await start_game(false)
	if game.floors.level != level:
		await ride_to(level)
	await settle()
