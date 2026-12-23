extends TestSuite
## Brandt's office: the putting green, the safe and the games.


func test_putts() -> void:
	var putt := Office80Putt.new()
	var tee := Vector2(Office80Putt.CUP.x, Office80Putt.TEE)
	equal(_roll(putt, tee, 0.0, 2.25), Office80Putt.Result.MADE, "a good putt")
	equal(_roll(putt, tee, 0.0, 1.5), Office80Putt.Result.SHORT, "a timid putt")
	check(putt.at.z > Office80Putt.RAMP_FROM, "a timid putt stayed on the ramp at %.2f" % putt.at.z)
	equal(_roll(putt, tee, 0.09, 2.25), Office80Putt.Result.LONG, "a wild putt")
	equal(_roll(putt, tee, 0.0, 3.3), Office80Putt.Result.LONG, "a putt hit too hard")
	var made := 0
	var lips := 0
	for i: int in 9:
		if _roll(putt, tee, i * 0.0035, 2.3) == Office80Putt.Result.MADE:
			made += 1
		elif putt.lipped:
			lips += 1
	check(made >= 3 and made < 9, "%d of 9 went in" % made)
	check(lips > 0, "nothing lipped out")
	putt.tilt = 0.012
	_roll(putt, tee, 0.0, 2.25)
	check(putt.at.x < Office80Putt.CUP.x - 0.03, "the slope moved nothing: %.3f" % putt.at.x)


func test_putting_keeps_score() -> void:
	Facts.restore({})
	var player := _someone()
	var green := _prop("putting_green")
	(green.find_children("*", "PropStation", true, false)[0] as PropStation).use(player)
	green.set(&"_aim", atan2(Office80Putt.CUP.x - float(green.get(&"_tee")), Office80Putt.TEE - Office80Putt.CUP.y))
	green.set(&"_back", 2.25 / 7.9)
	green.call(&"_strike")
	for i: int in 400:
		green.call(&"_follow_ball", 0.016)
		if green.get(&"streak") == 1:
			break
	equal(green.get(&"streak"), 1, "streak after a good putt")
	equal(Facts.value("office80.putting.best"), 1, "the best")
	green.call(&"settle", Office80Putt.Result.LONG, false)
	equal(green.get(&"streak"), 0, "streak after a miss")
	player.station.leave()


func test_safe_lock() -> void:
	equal(_dial([10, 17, 86]).opens(), true, "the combination")
	equal(_dial([11, 16, 85]).opens(), true, "the combination, one off")
	equal(_dial([10, 20, 17, 86]).opens(), true, "the combination, after going a little too far")
	equal(_dial([10, 17, 40]).opens(), false, "a wrong last number")
	equal(_dial([50, 17, 86]).opens(), false, "a wrong first number")
	equal(_dial([50, 90, 10, 17, 86]).opens(), true, "the combination after a false start")


func test_safe_opens_and_remembers() -> void:
	var player := _someone()
	var safe := _prop("wall_safe")
	var station := safe.find_children("*", "PropStation", true, false)[0] as PropStation
	check(not station.enabled, "the dial can be reached through the picture")
	safe.call(&"_swing_picture")
	check(station.enabled, "the picture still hides the dial")
	station.use(player)
	_turn_to(safe.get(&"lock"), [10, 17, 86])
	safe.call(&"_try_handle")
	check(safe.get(&"unlocked"), "the safe stayed locked")
	station.leave()
	safe.call(&"_swing_door")
	safe.call(&"_open_envelope", player)
	check(not OfficePaper.sheet_of(Hands.of(player).item).is_empty(), "no time card")
	safe.call(&"_take_tape", player)
	check(Hands.has(player, "office80_tape"), "no cassette")
	var saved: Variant = JSON.parse_string(JSON.stringify(safe.call(&"capture")))
	var again := _prop("wall_safe")
	again.call(&"restore", saved)
	check(again.get(&"door_open") and again.get(&"picture_open"), "the safe forgot it was open")
	equal(again.get(&"_punched"), safe.get(&"_punched"), "the time card")


func test_cradle_passes_knocks_on() -> void:
	for count: int in [1, 2, 3]:
		var cradle := Office80Cradle.new()
		for i: int in count:
			cradle.angles[i] = -0.6
		var widest := PackedFloat64Array([0, 0, 0, 0, 0])
		for i: int in 330: # A little over half a swing.
			cradle.advance()
			for j: int in 5:
				widest[j] = maxf(widest[j], cradle.angles[j])
		for j: int in 5:
			var goes := j >= 5 - count
			check(widest[j] > 0.5 if goes else widest[j] < 0.12, "%d pulled: ball %d swung %.2f" % [count, j + 1, widest[j]])
		cradle.free()


## Steers the maze the way a careful person would.
func test_maze_can_be_won() -> void:
	var maze := Office80Maze.new(Building.read_json("res://data/office80/maze.json"))
	var goal := 1
	for i: int in 60 * 180:
		var wanted := (maze.path[goal] - maze.at).limit_length(0.02) * 3.2
		maze.tilt = maze.tilt.lerp(((wanted - maze.speed) * 0.9).limit_length(0.105), 0.11)
		maze.advance(1.0 / 60.0)
		if goal < maze.path.size() - 1 and maze.at.distance_to(maze.path[goal]) < 0.004:
			goal += 1
		if maze.won or maze.lost:
			break
	check(maze.won, "stuck or lost at point %d of %d, %s" % [goal, maze.path.size(), maze.at])
	maze.start()
	maze.tilt = Vector2(0.1, 0.03)
	maze.advance(6.0)
	check(not maze.won, "leaning on it wins")


func test_paper_goes_in() -> void:
	var player := _someone()
	var bin := _prop("paper_basketball") as Office80Bin
	Facts.restore({})
	player.place(Vector3(0, 0, 3.0), 0.0, deg_to_rad(8))
	await physics_frames(2)
	var best := 0.0
	var closest := 9.0
	for i: int in 60: # Finds the strength that lands in the middle.
		var at := player.camera.global_transform * Vector3(0.12, -0.12, -0.3)
		var speed := Office80PaperBall.pace(player.camera.global_basis, i / 60.0)
		while at.y > Office80Bin.HEIGHT or speed.y > 0.0:
			speed = Office80PaperBall.fall(speed, 0.004)
			at += speed * 0.004
		if absf(at.z) < closest:
			closest = absf(at.z)
			best = i / 60.0
	player.yaw = atan2(0.12, 3.0) # The hand is to the right of the eyes.
	player._update_camera(0.0)
	Office80PaperBall.crumple(player)
	(Hands.of(player).item.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is Office80PaperBall)[0] as Office80PaperBall).throw_it(player, best)
	await wait_until(func() -> bool: return bin.streak == 1, 2.5, "the throw to go in")
	Office80PaperBall.crumple(player)
	(Hands.of(player).item.get_child(0) as Office80PaperBall).throw_it(player, 0.05)
	await wait_until(func() -> bool: return bin.streak == 0, 3.0, "the miss to count")


func test_globe_and_words() -> void:
	for spot: Array in [[-100, 40, "United States"], [100, 62, "Soviet Union"], [12.5, 51.8, "East Germany"], [23, -3, "Zaire"], [-17, -26, "I. V."], [-40, 30, "the North Atlantic"], [-150, -30, "the South Pacific"], [75, -20, "the Indian Ocean"]]:
		equal(Office80Globe.place(spot[0], spot[1]), spot[2], "place at %s, %s" % [spot[0], spot[1]])
	var data := Office80Brandt.data()
	check((data.cards as Array).size() >= 40 and (data.answers as Array).size() >= 20 and (data.days as Array).size() == 31, "something is missing")
	var sheets: Array[Dictionary] = [preload("res://game/props/office80/wall_safe.gd").time_card("WED DEC 23|12:59 PM")]
	for sheet: Dictionary in sheets:
		var page := DocumentPage.new(sheet, 0)
		add_child(page)
		await get_tree().process_frame
		await get_tree().process_frame
		check(page.column.get_combined_minimum_size().y < page.size.y - DocumentPage.MARGIN * 1.5, "%s does not fit" % sheet.name)
		page.queue_free()


func test_everything_can_be_used() -> void:
	var player := _someone()
	for file: String in DirAccess.get_files_at("res://game/props/generated"):
		var kind := file.trim_prefix("office80_").get_basename()
		if not (Building.read_json("res://data/props/office80_brandt.json").props as Dictionary).has("office80_" + kind):
			continue
		var prop := _prop(kind)
		for node: Node in prop.find_children("*", "Area3D", true, false):
			var thing := node as Interactable
			if thing == null or not thing.enabled or thing.is_queued_for_deletion():
				continue
			thing.use(player)
			await get_tree().process_frame
			if player.station != null:
				for action: StringName in [&"right", &"fire", &"left", &"extra"]:
					for down: bool in [true, false]:
						var event := InputEventAction.new()
						event.action = action
						event.pressed = down
						if player.station != null:
							player.station._station_input(event)
				await get_tree().process_frame
			if player.station != null:
				player.station.leave()
			var held := Hands.of(player).item
			if held != null and held.on_use.is_valid():
				held.on_use.call(player)
				await get_tree().process_frame
				if player.station != null:
					player.station.leave()
		if prop.has_method(&"capture"):
			prop.call(&"restore", JSON.parse_string(JSON.stringify([prop.call(&"capture")]))[0])
		Hands.of(player).discard()
		prop.queue_free()
		await get_tree().process_frame


func _roll(putt: Office80Putt, from: Vector2, aim: float, pace: float) -> Office80Putt.Result:
	putt.hit(from, aim, pace)
	return putt.finish()


func _dial(stops: Array) -> Office80Lock:
	var lock := Office80Lock.new()
	_turn_to(lock, stops)
	return lock


func _turn_to(lock: Office80Lock, stops: Array) -> void:
	var way := 1
	for stop: int in stops:
		lock.turn(way)
		while lock.number != stop:
			lock.turn(way)
		way = -way


func _someone() -> Player:
	var player := (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	var ground := StaticBody3D.new()
	add_child(ground)
	Blocks.add_shape(ground, "Ground", Vector3(12, 0.1, 12), Vector3(0, -0.05, 0))
	return player


func _prop(kind: String) -> Prop:
	var prop := (load("res://game/props/generated/office80_%s.tscn" % kind) as PackedScene).instantiate() as Prop
	add_child(prop)
	return prop
