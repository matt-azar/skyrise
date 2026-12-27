extends TestSuite
## Crater Nine, the golf course on level 17, and Perchance, the bed shop on level 15.

const Lane := preload("res://game/props/mall/golf/lane.gd")
## A first putt for each hole: degrees, power, and where the moving parts are.
const FIRST: Array[Array] = [[85.7, 0.73, 0.5], [180.2, 0.93, 0.0], [0.5, 0.465, 6.45], [182.1, 0.445, 0.65], [161.4, 0.94, 1.2], [-77.15, 0.555, 6.05], [90.0, 0.55, 0.0], [-90.15, 0.605, 2.7], [180.0, 0.68, 0.0]]


func test_all_nine_holes_can_be_finished() -> void:
	await _arrive(17)
	var course := _prop("GolfCourse")
	var lanes: Array[RefCounted] = course.get(&"lanes")
	course.call(&"play_hole", 0, game.player)
	equal(game.player.station, null, "putting with no putter")
	_handle(_prop("GolfCounter"), "Take a putter").use(game.player)
	check(Hands.has(self, "golf_putter"), "no putter in hand")
	Engine.time_scale = 3.0
	for hole: int in 9:
		(course.get(&"_handles")[hole] as Interactable).use(game.player)
		var station := course.get_node(^"Station") as PropStation
		equal(game.player.station, station, "station in use on hole %d" % (hole + 1))
		lanes[hole].clock = FIRST[hole][2]
		var way := deg_to_rad(FIRST[hole][0])
		var hard: float = FIRST[hole][1]
		for stroke: int in 8:
			if hole == 6 or hole == 5: # Wait for the way to be clear.
				lanes[hole].clock = 0.0
			course.call(&"putt", way, hard)
			await wait_until(func() -> bool: return course.get(&"doing") != 3, 40.0, "the ball on hole %d" % (hole + 1))
			if (course.get(&"card") as Array)[hole] > 0:
				break
			var to: Vector2 = lanes[hole].cup - lanes[hole].at
			way = to.angle()
			hard = (sqrt(1.5 * to.length()) + 0.3) / 5.2
		var strokes: int = (course.get(&"card") as Array)[hole]
		check(strokes > 0 and strokes <= int(lanes[hole].data.par) + 1, "hole %d took %d" % [hole + 1, strokes])
		await wait_until(func() -> bool: return game.player.station == null and course.get(&"doing") == 0, 60.0, "the end of hole %d" % (hole + 1))
	Engine.time_scale = 1.0
	equal((course.get(&"stars") as Array).size(), 1, "stars on the ceiling")
	var rounds: Array = course.get(&"rounds")
	equal(rounds.size(), 1, "rounds on the board")
	equal(rounds[0], course.call(&"total"), "the round's score")
	var board: Array = course.call(&"board")
	equal(board[0][0], "IVY", "top of the board")
	check(board.any(func(row: Array) -> bool: return row[0] == "YOU"), "not on the board")
	var saved: Variant = JSON.parse_string(JSON.stringify(course.call(&"capture")))
	course.call(&"new_card")
	equal(course.call(&"total"), 0, "a new card")
	course.call(&"restore", saved)
	equal(course.call(&"total"), rounds[0], "the card after loading")
	check((course.call(&"card_text") as String).contains(str(rounds[0])), "the total is not on the card")


func test_putting_by_hand() -> void:
	await _arrive(17)
	var course := _prop("GolfCourse")
	_handle(_prop("GolfCounter"), "Take a putter").use(game.player)
	(course.get(&"_handles")[0] as Interactable).use(game.player)
	await physics_frames(5)
	var before: float = course.get(&"aim")
	Input.action_press(&"right")
	await get_tree().create_timer(0.3).timeout
	Input.action_release(&"right")
	check(course.get(&"aim") > before + 0.05, "D did not aim")
	Input.action_press(&"fire")
	await get_tree().create_timer(0.5).timeout
	equal(course.get(&"doing"), 2, "charging")
	check(course.get(&"power") > 0.2, "no power")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return course.get(&"doing") == 3, 2.0, "the putt")
	equal(course.get(&"strokes"), 1, "strokes")
	# Walking away mid-roll leaves the ball where it stops.
	await press(&"leave")
	await wait_until(func() -> bool: return course.get(&"doing") != 3, 15.0, "the ball to stop")
	var lane: RefCounted = course.get(&"lanes")[0]
	check(lane.at.distance_to(lane.tee) > 0.3, "the ball did not go anywhere")
	(course.get(&"_handles")[0] as Interactable).use(game.player)
	check(game.player.station != null, "could not go back to the ball")
	check(game.player.station.hint.contains("Stroke 2, par 2"), "the stroke is not shown")
	# After a splash away from the tee, the next putt points at the cup.
	var dry := lane.at as Vector2
	course.set(&"aim", 0.0)
	lane._putt_from = dry
	lane.state = Lane.Now.WET
	course.set(&"doing", 3)
	course.set_physics_process(false)
	lane.rate = 0.0
	course.call(&"_roll", 0.0)
	course.set_physics_process(true)
	check(absf(angle_difference(course.get(&"aim"), (lane.cup - lane.at).angle())) < 0.01, "the aim after a splash")
	game.player.station.leave()


## Many wild putts: none may leave its lane or roll for ever.
func test_balls_stay_in() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	for hole: Dictionary in Building.read_json("res://data/mall_golf.json").holes:
		var lane := Lane.new(hole)
		for i: int in 40 if hole.id != "event_horizon" else 6:
			lane.clock = random.randf() * 8.0
			lane.putt(Vector2.from_angle(random.randf() * TAU), 0.3 + 0.7 * random.randf())
			lane.finish()
			check(lane._allowed(lane.at), "%s: the ball got out at %s" % [hole.id, lane.at])
			if lane.state != Lane.Now.STILL:
				lane.place(lane.tee)


func test_the_black_light_shows_writing() -> void:
	await _arrive(17)
	var hidden := _prop("GolfHidden")
	game.player.place(Vector3(-13.0, _floor(17) + 0.05, -13.4), 0.0, 0.0)
	await get_tree().create_timer(0.4).timeout
	equal(hidden.call(&"showing", 5), 0.0, "writing seen without the light")
	_handle(_prop("GolfCounter"), "black light").use(game.player)
	check(Hands.has(self, "golf_torch"), "no black light in hand")
	await get_tree().create_timer(1.2).timeout
	check(hidden.call(&"showing", 5) > 0.5, "the writing stays hidden")
	Hands.of(game.player).item.on_use.call(game.player)
	await get_tree().create_timer(1.2).timeout
	check(hidden.call(&"showing", 5) < 0.2, "the writing shows with the light off")


func test_ground_control() -> void:
	await _arrive(17)
	var console := _prop("GolfConsole")
	_handle(console, "Mill speed").use(game.player)
	var course := _prop("GolfCourse")
	await get_tree().process_frame
	equal(course.get(&"lanes")[2].rate, 1.8, "the mill's speed")
	var telescope := _prop("GolfTelescope").get_node(^"Station") as PropStation
	telescope.use(game.player)
	await get_tree().create_timer(0.7).timeout
	await press(&"fire")
	equal(telescope.field_of_view, 10.0, "zoom")
	telescope.leave()


func test_naps_change_the_shop() -> void:
	await _arrive(15)
	var shop := _prop("BedsShop")
	var cloud := _prop("BedsCloud")
	var beds := game.get_tree().get_nodes_in_group(&"mall_bed")
	var station := cloud.get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await get_tree().create_timer(0.9).timeout
	for nap: int in 2:
		var before := beds.map(func(bed: Node) -> int: return bed.get(&"dressed"))
		await press(&"fire")
		check(shop.get(&"asleep"), "not asleep")
		await wait_until(func() -> bool: return not shop.get(&"asleep"), 15.0, "waking up")
		var changed := range(beds.size()).filter(func(i: int) -> bool: return beds[i].get(&"dressed") != before[i])
		equal(changed.size(), 1, "beds changed by a nap")
	equal(shop.get(&"naps"), 2, "naps")
	station.leave()
	for prop: String in ["BedsShop", "BedsCloud", "BedsSheep", "BedsMachine"]:
		var state: Variant = JSON.parse_string(JSON.stringify(_prop(prop).call(&"capture")))
		_prop(prop).call(&"restore", state)


func test_the_commodore_bends() -> void:
	await _arrive(15)
	var bed := _prop("BedsCommodore")
	var station := bed.get_node(^"Station") as PropStation
	station.use(game.player)
	await physics_frames(5)
	var before: float = bed.get(&"head_up")
	Input.action_press(&"forward")
	await get_tree().create_timer(1.0).timeout
	Input.action_release(&"forward")
	check(bed.get(&"head_up") > before + 5.0, "the head stayed down")
	await _number(1)
	await wait_until(func() -> bool: return bed.get(&"head_up") < 0.1, 6.0, "lying flat")
	await _number(5)
	check(bed.get(&"_shaking"), "no massage")
	station.leave()
	check(not bed.get(&"_shaking"), "still shaking with nobody in it")


func test_pillows_tags_and_sheep() -> void:
	await _arrive(15)
	var station := _prop("BedsPillowBar").get_node(^"Station") as PropStation
	station.use(game.player)
	for key: int in 6:
		await _number(key + 1)
		await get_tree().create_timer(0.1).timeout
	station.leave()
	check(Hands.has(self, "prescription"), "no prescription")
	for bed: String in ["Cloud", "Plank", "Tide", "Commodore", "Lookout", "Regular"]:
		_handle(_prop("Beds" + bed), "Tear off").use(game.player)
	var desk := _prop("BedsDesk")
	equal(_prop("BedsShop").get(&"torn"), 63, "tags torn off")
	_handle(desk, "Lift the phone").use(game.player)
	check((desk.get(&"_voice") as Voice).is_speaking(), "nobody on the phone")
	var sheep := _prop("BedsSheep")
	var before: int = sheep.get(&"count")
	for round_number: int in 6:
		_handle(sheep, "Count a sheep").use(game.player)
		await wait_until(func() -> bool: return not sheep.get(&"_busy"), 5.0, "the sheep")
	equal(sheep.get(&"count"), before + 6, "sheep counted")


func test_every_handle_can_be_used() -> void:
	for level: int in [17, 15]:
		await _arrive(level)
		var uses := 0
		for round_number: int in 2:
			for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
				if not String(prop.name).begins_with("Golf" if level == 17 else "Beds"):
					continue
				for node: Node in prop.find_children("*", "Interactable", true, false):
					if not is_instance_valid(node) or node is ActivityStation or node is Seat:
						continue
					(node as Interactable).use(game.player)
					uses += 1
					if game.player.station != null:
						await get_tree().process_frame
						game.player.station.leave()
			await get_tree().create_timer(1.5).timeout
		check(uses > (40 if level == 17 else 60), "only %d handles on level %d" % [uses, level])


func _arrive(level: int) -> void:
	await start_on(level)


func _floor(level: int) -> float:
	return Building.elevation(level)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.containsn(prompt):
			return node as Interactable
	check(false, "nothing says '%s'" % prompt)
	return null


func _number(key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + key) as Key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
