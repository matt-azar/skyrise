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


func test_what_hangs_on_the_walls() -> void:
	await start_game()
	await game.floors.load_floor(8)
	await physics_frames(3)
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	var neon := props.get_node(^"NeonBilliards") as BarNeon
	check(neon.on, "the billiards sign should start lit")
	props.get_node(^"LightPanel").call(&"flip", 2, false)
	check(not neon.on, "the counter's switch did not put out the billiards sign")
	# The photographs climb the wall beside the stairs, in reach of whoever climbs too.
	for id: String in ["Stair1962", "Stair1969", "Stair1976", "UpStair1983"]:
		var frame := props.get_node(NodePath(id)) as Node3D
		var climbed := clampf((12.0 - frame.position.z) / 6.2 * 4.0, 0.0, 4.0)
		var eye := Vector3(-6.9, Building.elevation(8) + climbed + 1.6, frame.global_position.z)
		game.player.place(eye - Vector3.UP * 1.6)
		await look_at_point(frame.to_global(Vector3(0, 0.23, 0.02)))
		await physics_frames(3)
		check(game.player.target is PropStation, "%s can't be looked at from the stairs" % id)
	var pins := props.get_node(^"SignedPins") as Prop
	game.player.place(pins.to_global(Vector3(0.56, -1.2, 1.2)))
	await look_at_point(pins.to_global(Vector3(0.56, 0.2, 0.1)))
	await physics_frames(3)
	await press(&"interact")
	check(Captions.showing(pins).contains("Gutter Balls"), "said: " + Captions.showing(pins))
