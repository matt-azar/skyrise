extends TestSuite
## The club's pool: swimming lengths, diving, floating things, the gallery and the pump room.

const GROUND := 72.0


func _enter(level := 19) -> GymPool:
	await start_on(level)
	var pool := GymPool.of(game)
	check(pool != null, "no pool")
	return pool


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


func _put(x: float, y: float, z: float, yaw: float, pitch := 0.0) -> void:
	game.player.place(Vector3(x, GROUND + y, z), yaw, pitch)


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has no '%s'" % [prop.name, prompt])
	return null


func test_a_length_is_timed() -> void:
	var pool: GymPool = await _enter()
	_put(16.85, 2.9, -12.1, PI)
	await wait_until(func() -> bool: return game.player.swimming, 3.0, "swimming")
	await physics_frames(20)
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await wait_until(func() -> bool: return int(pool.laps.lanes[2].lengths) == 1, 20.0, "one length")
	check(game.player.swimming, "should swim right up to the shallow wall, at %s" % game.player.global_position)
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return int(pool.laps.lanes[2].lengths) == 2, 20.0, "a second length")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	var best := GymClub.best("swim_length")
	check(best > 10.0 and best < 16.0, "a length took %.1f s" % best)
	equal(GymClub.best("swim_lengths"), 2.0, "lengths in a row")
	check(is_nan(GymClub.best("swim_breath")), "that was not under water")
	equal((_prop("S1PoolBoard").call(&"row", 2) as Array)[0], 2, "the board")


func test_steps_and_standing() -> void:
	var pool: GymPool = await _enter()
	# Walk down the steps in the corner, stand, and walk out again.
	_put(11.3, 4.02, 13.4, 0.0)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y < GROUND + 2.75, 8.0, "walking down the steps")
	Input.action_release(&"forward")
	await physics_frames(20)
	check(not game.player.swimming and pool.swimmer() != null, "should wade in the shallow end")
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await physics_frames(40)
	check(game.player.swimming, "sprinting should start to swim")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	await physics_frames(90)
	check(not game.player.swimming, "a swimmer who stops should stand up")
	check(game.player.is_on_floor(), "feet on the bottom")
	_put(11.3, 2.72, 9.6, PI)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y > GROUND + 3.95, 8.0, "walking out")
	check(game.player.global_position.y > GROUND + 3.9, "stuck at %s, swimming %s" % [game.player.global_position, game.player.swimming])
	Input.action_release(&"forward")
	await physics_frames(3)
	check(pool.swimmer() == null and pool.is_wet(), "out, and dripping")


func test_ladder_and_edge() -> void:
	await _enter()
	var ladder := _prop("S1PoolLadderEast")
	_put(17.6, 2.3, -7.4, -PI / 2.0)
	await physics_frames(60)
	_handle(ladder, "Use the ladder").use(game.player)
	await physics_frames(10)
	check(game.player.global_position.y > GROUND + 3.9 and game.player.is_on_floor(), "the ladder leads out")
	_handle(ladder, "Use the ladder").use(game.player)
	await physics_frames(40)
	check(game.player.swimming, "and back in")


func test_racing_dive() -> void:
	var pool: GymPool = await _enter()
	var block := _prop("S1PoolBlock3")
	var station := block.get_node(^"Station") as PropStation
	_put(16.85, 4.02, -14.0, PI)
	station.use(game.player)
	await wait_until(func() -> bool: return not block.is_processing(), 6.0, "the beep")
	await press(&"fire")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the dive")
	await physics_frames(4)
	check(game.player.swimming, "should swim on from the dive")
	check(game.player.global_position.z > -9.5, "a racing dive goes far, not %.1f" % game.player.global_position.z)
	check(not is_nan(pool.laps.shown_seconds(2)), "the clock of lane 3 should run")


func test_springboard() -> void:
	var pool: GymPool = await _enter()
	var seen: Array = []
	pool.judged.connect(func(marks: Array[float], title: String) -> void: seen.append([marks, title]))
	var board := _prop("S1PoolSpringboard")
	var station := board.get_node(^"Station") as PropStation
	_put(13.1, 4.02, -14.5, PI)
	station.use(game.player)
	await physics_frames(10)
	await press(&"fire")
	var highest := 0.0
	for i: int in 420: # Press at every landing.
		await get_tree().physics_frame
		highest = maxf(highest, station.view.position.y + station.position.y - 0.95 - 1.67)
		if board.get(&"_contact") >= 0.0 and board.get(&"_pressed") > 0.4:
			await press(&"fire")
	check(highest > 0.7, "bouncing should go higher, reached %.2f" % highest)
	await press(&"forward")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "the dive")
	await physics_frames(4)
	check(game.player.swimming, "should swim after the dive")
	equal(seen.size(), 1, "judged once")
	equal(seen[0][1], "Forward dive", "the dive")
	check(seen[0][0][0] > 5.0, "a straight dive is not bad: %s" % [seen[0][0]])


func test_platform() -> void:
	var pool: GymPool = await _enter(20)
	# Straight off the end, on foot.
	_put(14.35, 8.03, -14.2, PI)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return pool.swimmer() != null, 8.0, "walking off the end")
	Input.action_release(&"forward")
	await physics_frames(60)
	check(game.player.global_position.y > GROUND + 0.2, "through the bottom")
	var seen: Array = []
	pool.judged.connect(func(_marks: Array[float], title: String) -> void: seen.append(title))
	_put(14.35, 8.03, -13.8, PI)
	await physics_frames(3)
	(_prop("S2PoolPlatform").get_node(^"Station") as PropStation).use(game.player)
	await physics_frames(5)
	await press(&"right")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "the jump")
	equal(seen, ["Cannonball"], "the dive")


func test_things_float_and_sink() -> void:
	var pool: GymPool = await _enter()
	_put(9.6, 4.02, -6.0, -PI / 2.0, -0.2)
	await physics_frames(3)
	Hands.of(game.player).take(GymPoolGear.ball())
	(Hands.of(game.player).item.on_use).call(game.player)
	Hands.of(game.player).take(GymPoolGear.dive_rings())
	(Hands.of(game.player).item.on_use).call(game.player)
	await physics_frames(420)
	var ball: Hands.Dropped = null
	for body: Hands.Dropped in pool.things.bodies():
		if body.item.id == &"polo_ball":
			ball = body
	var at := pool.to_local(ball.global_position)
	check(at.y > GymPool.WATER_Y - 0.25 and at.y < GymPool.WATER_Y + 0.05, "the ball should float, not lie at %s" % at)
	var rings := get_tree().get_nodes_in_group(GymPoolDiveRing.GROUP)
	equal(rings.size(), 5, "rings thrown")
	for ring: Node3D in rings:
		check(ring.global_position.y < GROUND + 2.9 and ring.global_position.y > GROUND + 0.2, "a ring should lie on the bottom, not at %s" % ring.global_position)
		(ring as GymPoolDiveRing).take(game.player)
	check(Hands.has(game, "dive_rings"), "all five in hand again")


func test_the_count_in_lane_two() -> void:
	var pool: GymPool = await _enter()
	var board := _prop("S1PoolBoard")
	equal((board.call(&"row", 1) as Array)[0], 63, "the board")
	pool.laps.length_swum.emit(1, 40.0, false)
	equal(pool.ivy.count, 64, "the count after one more length")
	check(Facts.has(GymPoolIvy.FACT), "remembered")
	await ride_to(12)
	await ride_to(19)
	var pages := _prop("S1PoolLog").get_children().filter(func(node: Node) -> bool: return node is Document)
	equal((pages[-1] as Document).text, "gym_pool/log_64", "the log on the next visit")


func test_pump_room_changes_the_pool() -> void:
	var pool: GymPool = await _enter(18)
	_put(9.4, 0.02, 9.0, PI)
	await physics_frames(3)
	_handle(_prop("PoolWaves"), "Move the lever").use(game.player)
	check(pool.settings.waves > 0.0, "waves")
	_handle(_prop("PoolBoiler"), "Turn the heat").use(game.player)
	equal(pool.settings.heat, 90.0, "heat")
	_handle(_prop("PoolAir"), "Turn the air valve").use(game.player)
	check(pool.settings.air, "air")
	_handle(_prop("PoolFilters"), "Backwash filter 2").use(game.player)
	await wait_until(func() -> bool: return pool.settings.clarity < 0.9, 8.0, "a clean filter")
	_handle(_prop("PoolPump1"), "Switch the pump").use(game.player)
	check(not pool.settings.pump, "both pumps off")
	_handle(_prop("S1PoolSwitches"), "Pool lamps").use(game.player)
	check(not pool.settings.lamps, "lamps")
	# The test for chlorine, from the first step to the last.
	var bench := _prop("PoolTestBench")
	var station := bench.get_node(^"Station") as PropStation
	station.use(game.player)
	for step: int in 7:
		await wait_until(func() -> bool: return not bench.get(&"_busy"), 5.0, "the test kit")
		await press(&"fire")
	await wait_until(func() -> bool: return bench.get(&"_step") == 3 and not bench.get(&"_busy"), 5.0, "the color")
	station.leave()
	# It is all still so after coming back.
	await game.floors.load_floor(1)
	await game.floors.load_floor(18)
	pool = GymPool.of(game)
	equal(pool.settings.heat, 90.0, "heat kept")
	check(not pool.settings.lamps and pool.settings.air and pool.settings.clarity < 0.9, "settings kept")


func test_everything_can_be_used() -> void:
	await _enter()
	_put(9.4, 4.02, 7.0, PI)
	await physics_frames(3)
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not "Pool" in prop.name:
			continue
		for node: Node in prop.find_children("*", "Area3D", true, false):
			var thing := node as Interactable
			if thing == null or not thing.enabled or thing.is_queued_for_deletion():
				continue
			thing.use(game.player)
			await physics_frames(2)
			if game.player.station != null:
				await physics_frames(4)
				game.player.station.leave()
			game.player.stand()
	var held := Hands.of(game.player).item
	for id: String in ["kickboard", "buoy", "duck", "ball", "ring_buoy", "towel", "hook", "megaphone", "dive_rings"]:
		Hands.of(game.player).take(GymPoolGear.make(id))
		held = Hands.of(game.player).item
		if held.on_use.is_valid():
			held.on_use.call(game.player)
		await physics_frames(2)
	Hands.of(game.player).discard()
	await physics_frames(5)


func test_board_tells_the_keys_again_and_why_a_dive_failed() -> void:
	var pool: GymPool = await _enter()
	var station := _prop("S1PoolSpringboard").get_node(^"Station") as PropStation
	var keys := station.hint
	_put(13.1, 4.02, -14.5, PI)
	station.use(game.player)
	check(Captions.showing(game).contains("[Space] to spin"), "nothing says how to spin")
	await physics_frames(10)
	await press(&"forward")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "the dive")
	equal(station.hint, keys, "the board's keys after a dive")
	await get_tree().create_timer(2.0).timeout
	check(not Captions.showing(game).contains("flat"), "a good dive was called flat")
	pool.judge(3.0, GymPoolDive.FLOP)
	await wait_until(func() -> bool: return Captions.showing(game).contains("You landed flat."), 4.0, "the reason for the low marks")
