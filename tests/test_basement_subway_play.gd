extends TestSuite
## The wheel shop and the horseshoes on the abandoned subway's floor.

const FLOOR := -7
const HERE := "Generated/Props/"


func _find(prop: Node, prompt: String, number := 0) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(prompt):
			if number == 0:
				return thing as Interactable
			number -= 1
	check(false, "nothing to \"%s\" on %s" % [prompt, prop.name])
	return null


func _stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.03)
	await physics_frames(3)


func _settled(shop: SubwayWheelShop) -> void:
	await wait_until(shop.is_still, 40.0, "the wheels to stop")


func test_basement_subway_wheels_are_struck_and_pushed() -> void:
	await start_on(FLOOR)
	var shop := game.floors.floor_root.get_node(HERE + "WheelShop") as SubwayWheelShop
	await _stand(shop, Vector3(-4.4, 0, 1.9))
	await use(_find(shop, "Strike the wheel", 3), "the wheel's face")
	await _stand(shop, Vector3(-7.75, 0, 0))
	await use(_find(shop, "Push the wheels", 0), "the last pair")
	equal(shop.pushes, 1, "pushes")
	await get_tree().create_timer(0.5).timeout
	check(shop.places[0] > SubwayWheelShop.STARTS[0] + 0.1, "the wheels should roll away from the player")
	check(shop.speeds[0] > 0.3, "they should keep rolling")
	# It runs into the next pair, which takes over.
	shop.push(0, 1.0)
	shop.push(0, 1.0)
	await wait_until(func() -> bool: return shop.speeds[1] > 0.4, 6.0, "the next pair to be knocked on")
	await _settled(shop)


func test_basement_subway_wheels_stop_before_the_player() -> void:
	await start_on(FLOOR)
	var shop := game.floors.floor_root.get_node(HERE + "WheelShop") as SubwayWheelShop
	await _stand(shop, Vector3(4.0, 0, 0))
	shop.places[2] = 2.5
	shop.push(2, 1.0)
	shop.push(2, 1.0)
	await _settled(shop)
	check(shop.places[2] < 3.4 and shop.places[2] > 2.6, "it stopped at %f" % shop.places[2])
	check(absf(shop.to_local(game.player.global_position).x - 4.0) < 0.05, "the player was moved")


func test_basement_subway_wheels_are_sorted() -> void:
	await start_on(FLOOR)
	var shop := game.floors.floor_root.get_node(HERE + "WheelShop") as SubwayWheelShop
	await _stand(shop, Vector3(1.75, 0, -2.0))
	shop.start_again(5) # The nearest pair to the table is cracked.
	await _roll_in(shop, 2)
	var lever := _find(shop, "Turn the table")
	await use(lever, "the lever")
	await wait_until(func() -> bool: return shop.table == SubwayWheelShop.SCRAP, 5.0, "the table to turn")
	equal(shop.lines[2], SubwayWheelShop.SCRAP, "the track of the pair that was turned")
	for i: int in 3:
		shop.push(2, 1.0)
	await _settled(shop)
	check(shop.places[2] > 1.7, "the bad pair should be on the siding, not at %f" % shop.places[2])
	check(shop.turn(), "the table should turn back")
	for pair: int in [1, 0]:
		await _settled(shop)
		for i: int in 3:
			shop.push(pair, 1.0)
		await _settled(shop)
	for tries: int in 4: # Some may have stopped on the table.
		for pair: int in 2:
			if shop.places[pair] < 1.3:
				for i: int in 3:
					shop.push(pair, 1.0)
				await _settled(shop)
	await wait_until(func() -> bool: return shop.is_sorted, 5.0, "the wheels to count as sorted: %s %s" % [shop.lines, shop.places])
	equal(shop.best, shop.pushes, "the best so far")
	var kept: Variant = JSON.parse_string(JSON.stringify(shop.capture()))
	shop.start_again(0)
	equal(shop.pushes, 0, "pushes after starting again")
	shop.restore(kept)
	check(shop.is_sorted and shop.lines[2] == SubwayWheelShop.SCRAP, "the wheels should be where they were left")


## Pushes a pair gently until it rests in the middle of the table.
func _roll_in(shop: SubwayWheelShop, pair: int) -> void:
	shop.push(pair, 1.0)
	await _settled(shop)
	for i: int in 8:
		if shop.places[pair] == 0.0:
			return
		shop.speeds[pair] = -signf(shop.places[pair]) * 0.6
		shop.set_physics_process(true)
		await _settled(shop)
	check(false, "never came to rest on the table: %f" % shop.places[pair])


func test_basement_subway_one_push_stops_on_the_table() -> void:
	await start_on(FLOOR)
	var shop := game.floors.floor_root.get_node(HERE + "WheelShop") as SubwayWheelShop
	shop.push(2, 1.0)
	await _settled(shop)
	equal(shop.places[2], 0.0, "where one push takes the nearest pair")


func test_basement_subway_horseshoes() -> void:
	await start_on(FLOOR)
	var pit := game.floors.floor_root.get_node(HERE + "Horseshoes") as SubwayHorseshoePit
	var player := game.player
	var made: Array[int] = []
	for i: int in 4:
		await _stand(pit, Vector3(1.3, 0, 7.1))
		await use(_find(pit, "Take a horseshoe"), "the pegs")
		check(Hands.has(pit, "subway_horseshoe"), "no horseshoe in hand")
		await _stand(pit, Vector3(0, 0, 6.2))
		await look_at_point(pit.to_global(Vector3(0, 1.6, 0)))
		Hands.of(player).throw(0.61 + 0.01 * i)
		await wait_until(func() -> bool: return pit.points.size() == i + 1, 12.0, "shoe %d to be counted" % i)
		made.append(pit.points.back() if not pit.points.is_empty() else -1)
	check(made.max() > 0, "four good throws made %s" % [made])
	# A shoe set round the stake, against it and beside it.
	var shoe := Node3D.new()
	pit.add_child(shoe)
	shoe.position = Vector3(0.01, 0.06, 0.02)
	equal(pit.worth(shoe), 3, "round the stake")
	shoe.position = Vector3(0.12, 0.06, 0.05)
	equal(pit.worth(shoe), 1, "beside the stake")
	shoe.position = Vector3(0.1, 0.1, 0)
	shoe.rotation.z = 1.0
	equal(pit.worth(shoe), 2, "leaning on the stake")
	shoe.position = Vector3(0.6, 0.06, 0)
	equal(pit.worth(shoe), 0, "far from the stake")
	equal(SubwayHorseshoePit._miss(Vector3(0.1, 0, 0.62)), "The shoe is 2 feet short of the stake.", "a short throw")
	equal(SubwayHorseshoePit._miss(Vector3(-0.35, 0, 0.1)), "The shoe is 1 foot to the left of the stake.", "a crooked throw")
	pit.best = 7
	var kept: Variant = JSON.parse_string(JSON.stringify(pit.capture()))
	await _stand(pit, Vector3(1.3, 0, 7.1))
	await use(_find(pit, "Gather the horseshoes"), "the pegs")
	check(pit.points.is_empty() and pit.left == 4, "the shoes should be back")
	pit.best = 0
	pit.restore(kept)
	equal(pit.best, 7, "the best after loading")
