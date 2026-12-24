extends TestSuite
## The greenhouse as a whole: its three storeys and what its props share.


func test_three_storeys_share_one_garden() -> void:
	await start_game()
	await _arrive(58)
	var root := game.floors.floor_root
	var garden := Garden.of(game.floors.floor_root.get_node(^"Generated/Props/Pond"))
	equal(garden.visits, 1, "visits")
	await ride_to(60)
	equal(game.floors.floor_root, root, "the same floor after riding up")
	equal(garden.visits, 1, "riding between storeys is not another visit")
	garden.put(&"night", true)
	await _arrive(1)
	await _arrive(59)
	garden = Garden.of(game.floors.floor_root.get_node(^"Generated/Props/Pond"))
	equal(garden.visits, 2, "visits after coming back")
	equal(garden.value(&"night"), false, "night after leaving")
	check(garden.clock() >= 2.0, "nothing grew between visits")


## Every bridge has to carry the player to the walk around the tree.
func test_bridges_reach_the_tree() -> void:
	await start_game()
	await _arrive(59)
	await _walk(Vector3(-5.4, 0.02, 8.4), -PI / 2.0, func(at: Vector3) -> bool: return at.x > -2.3, "the canopy bridge")
	await _arrive(60)
	await _walk(Vector3(0, 0.02, 2.4), PI, func(at: Vector3) -> bool: return at.z > 6.0, "the crown bridge")


## Goes there without the ride.
func _arrive(level: int) -> void:
	await game.floors.load_floor(level)
	game.elevator.place_at(level)


func _walk(from: Vector3, yaw: float, arrived: Callable, what: String) -> void:
	var up := Vector3.UP * Building.elevation(game.floors.level)
	game.player.place(from + up, yaw, 0.0)
	await physics_frames(3)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return arrived.call(game.player.global_position), 6.0, what)
	Input.action_release(&"forward")
	check(absf(game.player.global_position.y - up.y) < 0.1, "fell off " + what)
