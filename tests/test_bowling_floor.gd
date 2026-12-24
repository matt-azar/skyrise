extends TestSuite
## The Eleventh Frame as a whole: parts that must find each other across the floor.


func test_the_counter_runs_the_lights() -> void:
	await start_game()
	await game.floors.load_floor(8)
	await physics_frames(3)
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	var panel := props.get_node(^"LightPanel")
	var mirrors := props.get_node(^"MirrorBall") as BowlingMirrorBall
	var neon := props.get_node(^"Sign") as BarNeon
	check(neon.on, "the sign should start lit")
	check(not mirrors.on, "the mirror ball should start still")
	panel.call(&"flip", 1, true)
	check(mirrors.on, "its switch did not start the mirror ball")
	panel.call(&"flip", 0, true)
	panel.call(&"flip", 1, false)
	check(mirrors.on, "cosmic bowling should keep the mirror ball turning")
	panel.call(&"flip", 0, false)
	check(not mirrors.on, "the mirror ball should have stopped")
	panel.call(&"flip", 2, false)
	check(not neon.on, "its switch did not put out the sign")
	check((props.get_node(^"UpNeonLounge") as BarNeon).on, "the lounge's own sign should stay lit")


func test_ball_returns_find_their_lanes() -> void:
	await start_game()
	await game.floors.load_floor(8)
	await physics_frames(3)
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	for i: int in 6:
		var lane := props.get_node("Lane%d" % (i + 1)) as BowlingLane
		check(lane != null and lane.number == i + 1, "lane %d is out of place" % (i + 1))
		check(absf(lane.global_position.y - Building.elevation(8)) < 0.001, "lane %d has sunk with the floor" % (i + 1))
	check(get_tree().get_nodes_in_group(&"bowling_jukebox").size() == 1, "the wall boxes need one jukebox")
