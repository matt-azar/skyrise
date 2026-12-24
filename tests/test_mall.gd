extends TestSuite
## The Perpetua Galleria: its escalators, and saves from before it was built.

const LOWEST := 14


func test_escalators_carry_people() -> void:
	await start_game()
	await ride_to(LOWEST)
	var player := game.player
	var low := Building.elevation(LOWEST)
	for storey: int in 3:
		var ground := low + storey * 4.0
		player.place(Vector3(-6.15, ground + 0.15, 12.35), 0.0, 0.0)
		await wait_until(func() -> bool: return player.global_position.z < 4.45, 16.0, "the way up from storey %d" % storey)
		check(absf(player.global_position.y - ground - 4.0) < 0.06, "carried to the wrong height: %s" % player.global_position)
		await wait_until(func() -> bool: return game.floors.level == LOWEST + storey + 1, 1.0, "the level to follow")
		player.place(Vector3(6.15, ground + 4.02, 5.3), PI, 0.0)
		await wait_until(func() -> bool: return player.global_position.y < ground + 0.06, 16.0, "the way down to storey %d" % storey)
		await physics_frames(20)
		check(absf(player.global_position.y - ground) < 0.06, "left the escalator at the wrong height: %s" % player.global_position)


func test_a_stopped_escalator_is_stairs() -> void:
	await start_game()
	await ride_to(LOWEST)
	var player := game.player
	var stairs := game.floors.floor_root.get_node(^"Generated/Props/S0EscalatorDown") as Prop
	(stairs.find_children("*", "Interactable", true, false)[0] as Interactable).use(player)
	equal(stairs.call(&"capture"), false, "running after the button")
	await get_tree().create_timer(1.0).timeout
	var at := Vector3(6.15, Building.elevation(LOWEST) + 1.4, 10.2)
	player.place(at, 0.0, 0.0)
	await physics_frames(20)
	var before := player.global_position
	await physics_frames(30)
	check(player.global_position.distance_to(before) < 0.02, "still moving")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.z < 4.3, 8.0, "walking up it")
	Input.action_release(&"forward")


func test_old_food_court_saves_move_along() -> void:
	await start_game()
	var old := {"version": 1, "facts": {}, "stations": {},
			"player": {"level": 3, "in_elevator": false, "at": [2.0, 0.0, 6.0], "yaw": 0.0, "pitch": 0.0},
			"floors": {"3": {"Generated/Props/Fountain": 9, "Generated/Props/Muzak": 1}}}
	var file := FileAccess.open(Save.path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	await start_game(false)
	equal(game.floors.level, LOWEST, "level")
	check(game.player.global_position.distance_to(Vector3(2.0, Building.elevation(LOWEST), 6.0)) < 0.2, "in the wrong place")
	equal(game.floors.floor_root.get_node(^"Generated/Props/Fountain").get(&"coins"), 9, "coins in the fountain")
	check(not Save.section("floors").has("3"), "the old floor is still in the save")
	# Whatever is built on level 3 later must be left alone.
	Save.section("floors")["3"] = {"new": 1}
	Save.write()
	Save.read()
	check(Save.section("floors").has("3"), "a second move took the new floor's state")
