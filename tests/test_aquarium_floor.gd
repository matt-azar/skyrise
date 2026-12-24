extends TestSuite
## The whole aquarium, on its real floor.


func test_aquarium_floor_works_together() -> void:
	await start_game()
	await ride_to(5)
	var root := game.floors.floor_root
	for id: String in SeaLife.tanks():
		var tank := Tank.find(root, id)
		check(tank != null, "no tank called " + id)
	var hatches := 0
	for node: Node in root.find_children("Feed*", "StaticBody3D", true, false):
		hatches += 1
		check(Tank.find(root, String(node.get(&"tank_id"))) != null, "%s feeds no tank" % node.name)
	check(hatches >= 7, "only %d hatches" % hatches)
	var kinds := {}
	for node: Node in get_tree().get_nodes_in_group(&"sea_life"):
		kinds[String(node.get(&"species"))] = true
	for species: String in SeaLife.species():
		check(kinds.has(species) or species == "unnamed", "nobody can spot the " + species)
	# Lights belong to the floor, not to a storey.
	Tank.find(root, "reef").set_lights(&"moon", true)
	await game.floors.load_floor(1)
	await game.floors.load_floor(4)
	equal(Tank.find(game.floors.floor_root, "reef").lights, &"moon", "the reef's lights")


func test_aquarium_floor_stairs_go_down() -> void:
	await start_game()
	await ride_to(5)
	var top := Building.elevation(5)
	var player := game.player
	player.place(Vector3(0.4, top + 0.02, 5.92), -PI / 2.0, 0.0)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.x > 7.3, 8.0, "the way down")
	Input.action_release(&"forward")
	await physics_frames(20)
	var height := player.global_position.y - Building.elevation(4)
	check(absf(height) < 0.15, "the stairs end %.2f m up, at x %.2f" % [height, player.global_position.x])
