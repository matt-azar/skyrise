extends TestSuite
## Swimming, in a basin made for the test.


func _basin() -> Water:
	var root := StaticBody3D.new()
	game.add_child(root)
	root.global_position = Vector3(500, 100, 0)
	for wall: Array in [[Vector3(10, 0.2, 6), Vector3(0, -3.1, 0)], [Vector3(0.4, 3.12, 6), Vector3(5.2, -1.44, 0)],
			[Vector3(0.4, 3.12, 6), Vector3(-5.2, -1.44, 0)], [Vector3(4, 0.2, 6), Vector3(7.4, 0.02, 0)],
			[Vector3(10, 3.12, 0.4), Vector3(0, -1.44, 3.2)], [Vector3(10, 3.12, 0.4), Vector3(0, -1.44, -3.2)]]:
		Blocks.add_shape(root, "Shape", wall[0], wall[1])
	var water := Water.new()
	water.size = Vector3(10, 3, 6)
	root.add_child(water)
	return water


func test_swimming() -> void:
	await start_game()
	var water := _basin()
	var player := game.player
	var surface := water.global_position.y
	player.place(water.global_position + Vector3(0, 1.5, 0), -PI / 2.0, 0.0)
	await wait_until(func() -> bool: return player.swimming, 3.0, "falling in")
	await physics_frames(240)
	await get_tree().process_frame
	check(absf(player.camera.global_position.y - surface - Player.FLOAT_EYES) < 0.08, "floating at %.2f" % (player.camera.global_position.y - surface))
	# Down with a dive, and up again when let go.
	player.pitch = -1.2
	Input.action_press(&"forward")
	await physics_frames(100)
	check(player.is_under_water(), "looking down and swimming should dive")
	Input.action_release(&"forward")
	player.pitch = 0.0
	await physics_frames(300)
	check(not player.is_under_water(), "should float up again")
	# Out over the edge.
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.y > surface, 10.0, "climbing out")
	Input.action_release(&"forward")
	await physics_frames(5)
	check(not player.swimming and is_inf(player.water), "still swimming on dry land")
	check(player.is_on_floor(), "should stand on the edge")
