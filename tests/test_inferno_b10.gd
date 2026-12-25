extends FinaleSuite
## Limbo, done the way a player does it: the wood, the ferry, the seven gates and the house.

var _stuck := ""


## Walks along places given as x and z, turning toward each one.
func _follow(way: Array, seconds: float, what: String) -> bool:
	var player := game.player
	Input.action_press(&"forward")
	var arrived := true
	for spot: Array in way:
		var to := act().to_global(Vector3(spot[0], 0, spot[1]))
		arrived = await wait_until(func() -> bool:
			var left := Vector2(to.x - player.global_position.x, to.z - player.global_position.z)
			player.yaw = atan2(-left.x, -left.y)
			_stuck = "at %s" % act().player_at()
			return left.length() < 0.35, seconds, "%s, to %s" % [what, spot])
		if not arrived:
			check(false, "stuck " + _stuck)
			break
	Input.action_release(&"forward")
	await physics_frames(3)
	return arrived


func _row() -> void:
	var ferry := act() as B10Ferry
	var from := ferry.over
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return ferry.state == B10Ferry.AWAY, 130.0, "the far side, from %.2f, at %.2f" % [from, ferry.over])
	Input.action_release(&"forward")
	await physics_frames(5)


## A floor becomes solid in one frame if a piece of the land is too large. See FloorManager._make_solid.
func test_inferno_limbo_land_is_in_pieces() -> void:
	await start_finale(-10)
	var count := 0
	for node: Node in FinaleGround.of(act()).find_children("*", "CollisionShape3D", true, false):
		var land := (node as CollisionShape3D).shape as ConcavePolygonShape3D
		if land != null:
			count += land.get_faces().size() / 3
			check(land.get_faces().size() / 3 < FinaleGround.MOST * 1.5, "a piece has %d triangles" % (land.get_faces().size() / 3))
	check(count > 300000, "only %d triangles to stand on" % count)


func test_inferno_limbo_wood_and_ferry() -> void:
	await start_game()
	Facts.put(Finale.OPEN, true, ["finale"])
	await go_to(-10)
	var ferry := act() as B10Ferry
	check(ferry != null, "no ferry")
	check(game.player.is_on_floor(), "the player isn't standing in the wood")
	check(not gate_to(-11).is_open(), "the way on is open before the river")
	# The lamp.
	var guide := prop("guide") as B10Lamp
	check(guide.is_waiting(), "nobody holds the lamp")
	await _follow([[0.4, 6], [0.3, 9.4]], 12.0, "to the guide")
	await use(guide.find_child("Take", true, false) as Interactable, "the lamp")
	check(Facts.has(Finale.LAMP) and not guide.is_waiting(), "the lamp wasn't taken")
	# Along the path, through the gate and out on the jetty.
	await _follow([[-1.2, 11], [-2.2, 18], [1.2, 25], [2, 32], [0.3, 39], [0, 46], [0, 54], [0.2, 62.4]], 14.0, "the path")
	await use(ferry.get(&"_take") as Interactable, "the pole")
	await wait_until(func() -> bool: return ferry.state == B10Ferry.ROWING, 12.0, "stepping into the boat")
	await physics_frames(120)
	check(ferry.over < 0.01, "the boat went without a stroke")
	var began := Engine.get_physics_frames()
	await _row()
	var took := float(Engine.get_physics_frames() - began) / Engine.physics_ticks_per_second
	check(took > 35.0 and took < 90.0, "the crossing took %.0f seconds" % took)
	check(ferry.strokes() >= 8, "it took only %d strokes" % ferry.strokes())
	check(Finale.act_is_done(-10) and gate_to(-11).is_open(), "the crossing didn't open the way on")
	check(ferry.player_at().z > 118.0 and game.player.is_on_floor() and not game.player.frozen, "the player isn't standing on the far shore: %s" % ferry.player_at())
	await wait_until(func() -> bool: return not (ferry.get(&"_boat") as Node3D).visible, 60.0, "the boat to go")
	check(not (ferry.get(&"_take") as Interactable).enabled or ferry.over < 0.5, "the pole is on this side")
	# Over the stream, through the seven gates and over the lawn to the way on.
	await _follow([[0, 128], [0, 133], [0, 138], [0, 160], [0, 177], [0, 200], [0, 236.2]], 24.0, "the seven gates")
	await walk_through(gate_to(-11))
	await walk_through(gate_to(-10))
	check(game.player.is_on_floor(), "the player isn't standing before the way on")
	check((act() as B10Ferry).player_at().z > 200.0, "coming back leads to the wrong shore")
	await end_finale()


func test_inferno_limbo_brings_back_who_falls() -> void:
	await start_finale(-10)
	var ferry := act() as B10Ferry
	for row: Array in [[Vector3(6, -3.6, 70), true], [Vector3(0, -3.6, 87), true], [Vector3(-9, -3.6, 104), false], [Vector3(30, -8.8, 150), false]]:
		game.player.place(ferry.to_global(row[0] as Vector3), 0.0)
		await wait_until(func() -> bool: return game.player.is_on_floor() and (ferry.player_at().z < 62.0 if row[1] else absf(ferry.player_at().z - 121.5) < 1.5), 8.0, "being brought back from %s" % row[0])
	await end_finale()


func test_inferno_limbo_again() -> void:
	await start_finale(-10)
	finale().finish(-10)
	await go_to(-10)
	var ferry := act() as B10Ferry
	await physics_frames(10)
	equal(ferry.state, B10Ferry.MOORED, "the boat for somebody who comes again")
	check(ferry.over == 0.0 and (ferry.get(&"_boat") as Node3D).visible, "the boat isn't on the near side")
	check(gate_to(-11).is_open(), "the way on shut again")
	game.player.place(ferry.to_global(Vector3(0.2, -3.4, 62.4)), PI, 0.0)
	await physics_frames(5)
	await use(ferry.get(&"_take") as Interactable, "the pole")
	await wait_until(func() -> bool: return ferry.state == B10Ferry.ROWING, 12.0, "stepping into the boat")
	await _row()
	# After the whole journey the boat waits here too.
	finale().end()
	await wait_until(func() -> bool: return ferry.state == B10Ferry.MOORED, 90.0, "the boat on the far side")
	equal(ferry.over, 1.0, "where the boat waits")
	game.player.place(ferry.to_global(Vector3(0.1, -3.4, 122.6)), 0.0, 0.0)
	await physics_frames(5)
	await use(ferry.get(&"_take") as Interactable, "the pole on the far side")
	await wait_until(func() -> bool: return ferry.state == B10Ferry.ROWING, 12.0, "stepping in for the way back")
	await _row()
	check(ferry.player_at().z < 66.0 and game.player.is_on_floor(), "the way back ended at %s" % ferry.player_at())
	await end_finale()


func test_inferno_limbo_small_things() -> void:
	await start_finale(-10)
	var scene := prop("scene") as B10Scene
	var player := game.player
	player.place(scene.to_global(Vector3(0.6, -1.95, 47.4)), -PI / 2.0, 0.0)
	await physics_frames(5)
	for node: Node in scene.find_children("*", "Interactable", true, false):
		if (node as Node3D).position.x > 0.0:
			await use(node as Interactable, "a leaf of the gate")
			break
	check(true in (scene.get(&"_swinging") as Array), "the gate's leaf doesn't move")
	# The stream carries whoever walks on it, and answers with rings.
	player.place(scene.to_global(Vector3(0, -2.7, 131)), PI, 0.0)
	await _follow([[0, 135]], 8.0, "over the stream")
	check(not (scene.get(&"_rings") as Array).is_empty(), "no rings on the stream")
	# A sixth among the poets.
	var poets := prop("poets") as B10Circle
	player.place(poets.to_global(poets.spot(B10Circle.OPEN_AT)) + Vector3.UP * 0.05, PI, 0.0)
	await wait_until(func() -> bool: return poets.joined() >= 1.0, 8.0, "the light among the poets")
	player.place(poets.to_global(Vector3(0, 0.05, -7)), PI, 0.0)
	await wait_until(func() -> bool: return poets.joined() <= 0.0, 8.0, "the light to go")
	# The stones.
	for i: int in 4:
		var stone := prop("canto_%d" % (i + 1)) as FinaleCanto
		player.place(stone.to_global(Vector3(0, 0.35, 1.25)), stone.global_rotation.y, 0.0)
		await physics_frames(20)
		await look_at_point((stone.find_child("Read", true, false) as Node3D).global_position)
		equal(player.target, stone.find_child("Read", true, false), "canto %d can't be read" % (i + 1))
	await end_finale()


# At real speed: the dollhouse loads in the background.
func test_inferno_limbo_house_works() -> void:
	await start_finale(-10)
	var player := game.player
	player.place(act().to_global(Vector3(4.5, 0.05, 209.15)), PI / 2.0, 0.0)
	await physics_frames(3)
	# In at the door, through the tower and the listening room, and through the salon to the library.
	await _follow([[10.2, 209.15], [10.75, 203.0], [10.75, 201], [14, 201], [10.75, 201], [10.75, 207], [16.9, 210], [17, 214], [24, 213.8], [27, 213.8]], 14.0, "the rooms")
	var piano := prop("salon_piano")
	player.place(piano.to_global(Vector3(0.95, 0.03, 1.5)))
	await physics_frames(5)
	await use(piano.get(&"play") as Interactable, "the piano")
	check(player.station != null, "the piano can't be played")
	await press(&"leave")
	var door := prop("library_hidden_door") as Door
	player.place(door.to_global(Vector3(0.2, 0.03, 1.1)))
	await physics_frames(5)
	await use(door._handle, "On Drafts")
	check(door.is_open, "the hidden bookcase stays shut")
	var console := prop("listening_console")
	console.call("start", true)
	console.set("place", 0.1) # The last song had ended.
	console.call("lower")
	await wait_until(func() -> bool: return console.call("is_playing"), 6.0, "a record to play")
	console.call("lift")
	var house := prop("model_dollhouse") as PenthouseDollhouse
	player.place(house.to_global(Vector3(0.5, 0.03, 2.2)))
	await wait_until(house.is_built, 20.0, "the dollhouse")
	await physics_frames(3)
	check(house.storeys[0].rooms.has("salon"), "no salon in the dollhouse")
	var tower := prop("model_tower")
	tower.call(&"turn_to", 4)
	(tower.get_node(^"Station") as PropStation).leave()
	var rack := prop("study_phone").get_node(^"Station") as PropStation
	rack.use(player)
	check(player.station == rack, "the telephone in the study can't be used")
	await press(&"leave")
	await get_tree().create_timer(0.8).timeout # The last sounds end first.
	await end_finale()
