extends TestSuite
## The cans on the edge of the motel's roof.


func test_reststop_cans_fall_to_a_stone() -> void:
	await start_on(73)
	var row := game.floors.floor_root.get_node(^"Generated/Props/RoofCans") as RestStopCans
	game.player.place(row.to_global(Vector3(-0.6, 0.02, 5.5)), PI, 0.0)
	await settle()
	await wait_until(func() -> bool: return row.is_physics_processing(), 2.0, "the row to notice the player")
	equal(row.left(), 5, "cans on the wall")
	for i: int in 5:
		check(row.to_local(row._cans[i].global_position).distance_to(Vector3(RestStopCans.PLACES[i], RestStopCans.WALL, 0.03)) < 0.03, "can %d does not stand still" % i)
	var bucket := row.find_children("*", "Interactable", false, false)[0] as Interactable
	await use(bucket, "the bucket")
	check(Hands.has(self, "reststop_stone"), "no stone in the hand")
	# From close by, straight at the middle one.
	game.player.place(row.to_global(Vector3(0.02, 0.02, 2.6)), 0.0, 0.0)
	await settle()
	for tries: int in 6:
		if row.left() < 5:
			break
		if Hands.of(game.player).item == null:
			bucket.use(game.player)
		await look_at_point(row.to_global(Vector3(0.02, RestStopCans.WALL + 0.02 + tries * 0.015, 0.03)))
		Hands.of(game.player).throw(1.0)
		await get_tree().create_timer(1.2).timeout
	check(row.left() < 5, "six good throws and no can fell")
	var count := row.left()
	var state: Dictionary = JSON.parse_string(JSON.stringify(row.capture()))
	row._again.used.emit(game.player)
	equal(row.left(), 5, "cans set up again")
	row.restore(state)
	equal(row.left(), count, "cans after a save")
	# One over the wall is gone.
	bucket.use(game.player)
	game.player.pitch = 0.12
	await settle()
	var stone := Hands.of(game.player).throw(1.0).get_instance_id()
	await wait_until(func() -> bool: return not is_instance_id_valid(stone), 3.0, "the stone to go over the wall")
