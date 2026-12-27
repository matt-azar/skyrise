extends TestSuite
## The hall for gymnastics and climbing on level 19.

var _news: Array[Dictionary] = []


func _enter() -> void:
	await start_on(19)
	_news.clear()


func heard(what: StringName, details: Dictionary) -> void:
	_news.append({"what": what, "details": details})


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.find_child(id, true, false) as Node3D


func _put(x: float, z: float, toward: Vector3) -> void:
	var ground := Building.elevation(19)
	game.player.place(Vector3(x, ground + 0.08, z), atan2(-(toward.x - x), -(toward.z - z)), 0.0)
	await get_tree().create_timer(0.6).timeout # The camera may still be coming back.


func _mount(rig: GymHallRig, x: float, z: float) -> void:
	await _put(x, z, rig.desk.global_position)
	await use(rig.desk, String(rig.name))
	check(rig.riding(), "%s: nobody got on" % rig.name)


func test_climbing_to_a_bell() -> void:
	await _enter()
	var wall := _prop("S1HallClimbingWall") as GymHallClimbingWall
	check(wall.hold_count() > 200, "only %d holds" % wall.hold_count())
	for route: int in 4:
		await _put(-3.0 - float(GymHallClimbingWall.ROUTES[route].path[1]), -6.7, Vector3(-3.0 - float(GymHallClimbingWall.ROUTES[route].path[1]), 0, -5))
		wall.desk.use(game.player)
		check(wall.phase == GymHallClimbingWall.Phase.CLIMB, "not on the wall")
		await get_tree().create_timer(0.6).timeout # The camera may still be coming back.
		check(not wall.reach(wall.hold_count() + route), "the bell rang from the ground")
		var deadline := Time.get_ticks_msec() + 60000
		while wall.phase == GymHallClimbingWall.Phase.CLIMB and Time.get_ticks_msec() < deadline:
			var best := -1
			for id: int in wall.hold_count() + 4:
				var hold := wall.spot_of(id)
				var is_bell := id >= wall.hold_count()
				if is_bell and id != wall.hold_count() + route:
					continue
				if (is_bell or wall._holds[id].route == route) and wall._hand_for(id) >= 0 and not id in wall.hands:
					if best < 0 or hold.y > wall.spot_of(best).y:
						best = id
			wall.reach(best)
			await get_tree().process_frame
		check(wall.phase == GymHallClimbingWall.Phase.TOP, "route %d ended at %s with grip %.2f" % [route, wall._eye, wall.grip])
		print("route %d: %.1f s, grip %.2f" % [route, wall.seconds, wall.grip])
		wall.let_go()
		await wait_until(func() -> bool: return not wall.riding(), 20.0, "coming down")
		check(game.player.station == null, "still on the rope")
		await physics_frames(10)
		check(game.player.is_on_floor(), "not standing after the climb")
	check(not is_nan(GymClub.best("climb")), "no time was kept")


func test_grip_runs_out() -> void:
	await _enter()
	var wall := _prop("S1HallClimbingWall") as GymHallClimbingWall
	await _put(-3.0, -6.7, Vector3(-3, 0, -5))
	wall.desk.use(game.player)
	await physics_frames(2)
	wall.grip = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(wall.phase == GymHallClimbingWall.Phase.LOWER or not wall.riding(), "still hanging with no grip")
	await wait_until(func() -> bool: return not wall.riding(), 10.0, "the rope to let them down")


func test_trampoline() -> void:
	await _enter()
	add_to_group(GymClub.LISTENERS)
	var bed := _prop("S1HallTrampoline") as GymHallTrampoline
	# Up the wedge on foot.
	await _put(0.5, -11.2, Vector3(-5, 0, -11.2))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.x < -3.4, 10.0, "walking onto the trampoline")
	Input.action_release(&"forward")
	await physics_frames(90)
	var rest := bed.to_local(game.player.global_position).y
	check(absf(rest - GymHallTrampoline.TOP) < 0.06, "standing at %.2f on the bed" % rest)
	await press(&"fire")
	var flipped := false
	for frame: int in 60 * 40:
		await get_tree().physics_frame
		if bed._touching and game.player.velocity.y >= -1.0 and bed._press < bed._bottom - 0.3 and bed._fell > 1.4:
			await press(&"fire")
		if not flipped and bed.streak >= 5 and game.player.velocity.y > 5.0:
			flipped = true
			check(bed.flip(1.0), "no time to turn over at speed %.1f" % game.player.velocity.y)
		if bed.streak >= 12:
			break
	check(bed.streak >= 12, "only %d in a row" % bed.streak)
	check(bed.highest > 3.0 and bed.highest < 4.6, "went %.2f m up" % bed.highest)
	check(flipped, "never turned over")
	await wait_until(func() -> bool: return not bed._flying and absf(game.player.velocity.y) < 0.3 and bed._player != null and bed._fell < 1.4, 30.0, "coming to rest")
	equal(roundi(GymClub.best("trampoline")), 12, "bounces kept")
	check(_news.any(func(news: Dictionary) -> bool: return news.what == &"record" and news.details.id == "trampoline"), "nobody heard of the record")
	# Into the pit, and out again.
	game.player.place(_prop("S1HallFoamPit").global_position + Vector3(-0.3, 3, 0), -PI / 2.0, 0.0)
	await physics_frames(90)
	check(bed.to_local(game.player.global_position).y < 0.35, "standing on top of the foam")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.x > -5.0, 15.0, "wading out of the pit")
	Input.action_release(&"forward")


func test_bars_and_rings() -> void:
	await _enter()
	var bar := _prop("S1HallHighBar") as GymHallBars
	await _mount(bar, 3.0, -10.1)
	for frame: int in 60 * 60:
		await get_tree().process_frame
		if absf(bar.angle) < 0.25:
			bar.push()
		if bar.giants >= 1:
			break
	check(bar.giants >= 1, "never went right round")
	bar.let_go()
	await wait_until(func() -> bool: return not bar.riding(), 8.0, "landing")
	await physics_frames(20)
	check(game.player.is_on_floor(), "fell through the mat")
	var judge := _prop("S1HallJudgeTable")
	await wait_until(func() -> bool: return (judge.get("shown") as Array) != [0, 0, 0], 5.0, "a score")
	var bars := _prop("S1HallUnevenBars") as GymHallBars
	await _mount(bars, 5.0, -10.1)
	for frame: int in 60 * 30:
		await get_tree().process_frame
		if absf(bars.angle) < 0.25:
			bars.push()
		if bars.speed > 3.5 and bars.angle > 0.4:
			break
	bars.let_go()
	await wait_until(func() -> bool: return bars.phase == GymHallBars.Phase.SWING and bars.bar == 1, 3.0, "the other bar")
	bars.desk.leave()
	var rings := _prop("S1HallRings") as GymHallRings
	await _mount(rings, 1.75, -9.4)
	for frame: int in 60 * 12:
		await get_tree().process_frame
		if absf(rings.angle) < 0.05:
			rings.push()
	check(absf(rings.angle) <= GymHallRings.FARTHEST + 0.01 and absf(rings.speed) + absf(rings.angle) > 0.1, "the rings hang still")
	await press(&"forward")
	await wait_until(func() -> bool: return rings.held > 0.2, 4.0, "pressing up")
	await press(&"extra")
	check(not rings.riding(), "still on the rings")


func test_rope_beam_and_vault() -> void:
	await _enter()
	var rope := _prop("S1HallRope") as GymHallClimbingRope
	await _mount(rope, 0.75, -11.9)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return rope.height >= GymHallClimbingRope.HIGHEST - 0.03, 25.0, "the top of the rope")
	Input.action_release(&"forward")
	await press(&"extra")
	await wait_until(func() -> bool: return not rope.riding(), 8.0, "sliding down")
	var beam := _prop("S1HallBeam") as GymHallBeam
	await _mount(beam, 1.9, -12.45)
	Input.action_press(&"forward")
	while beam.riding() and beam.crossings == 0:
		beam.lean = 0.0
		await get_tree().process_frame
	Input.action_release(&"forward")
	equal(beam.crossings, 1, "crossings")
	beam.lean = 1.0
	await wait_until(func() -> bool: return beam.phase != GymHallBeam.Phase.TURN, 5.0, "turning round")
	beam.lean = 1.0
	await wait_until(func() -> bool: return not beam.riding(), 5.0, "falling off")
	check(game.player.global_position.y < Building.elevation(19) + 0.3, "standing on air")
	var vault := _prop("S1HallVault") as GymHallRig
	for good: bool in [true, false]:
		await _mount(vault, 4.4, -13.98)
		await get_tree().create_timer(0.2).timeout
		await press(&"fire")
		if good:
			await wait_until(func() -> bool: return float(vault.get("_z")) < 1.35, 6.0, "the springboard")
			vault.call(&"jump")
			await get_tree().create_timer(0.36).timeout
			await press(&"fire")
		await wait_until(func() -> bool: return not vault.riding(), 8.0, "the vault")
		if good:
			check(game.player.global_position.x < -6.0, "landed at %s" % game.player.global_position)
			check(float(vault.get("takeoff")) > 0.4, "takeoff %.2f" % float(vault.get("takeoff")))
	# A push just after the hands come down still counts, and a missing one is named.
	for late: bool in [true, false]:
		await _mount(vault, 4.4, -13.98)
		await get_tree().create_timer(0.2).timeout
		await press(&"fire")
		await wait_until(func() -> bool: return float(vault.get("_z")) < 1.35, 6.0, "the springboard")
		vault.call(&"jump")
		if late:
			await wait_until(func() -> bool: return float(vault.get("_clock")) < 0.1 and vault.get("phase") == 4, 3.0, "the horse")
			await press(&"fire")
			await get_tree().process_frame
			check(float(vault.get("push_off")) > 0.0, "a push on the horse did nothing")
		await wait_until(func() -> bool: return not vault.riding(), 8.0, "the vault")
		if not late:
			equal(vault.call(&"fault"), "You did not push off the horse.", "what went wrong")


func test_small_things() -> void:
	await _enter()
	var mats := _prop("S1HallTumbling") as GymHallRig
	await _mount(mats, 0.4, -7.75)
	for move: int in [1, 2, 4, 3]:
		mats.call(&"begin", move)
		await get_tree().create_timer(1.6).timeout
		if move == 4:
			await press(&"extra")
			await get_tree().create_timer(1.0).timeout
	mats.desk.leave()
	var horse := _prop("S1HallPommelHorse") as GymHallRig
	horse.desk.use(game.player)
	for frame: int in 60 * 12:
		await get_tree().process_frame
		var side := float(horse.call(&"side"))
		if absf(side) > 0.8 and not horse.get("_hit"):
			await press(&"left" if side < 0.0 else &"right")
		if int(horse.get("circles")) >= 6:
			break
	check(int(horse.get("circles")) >= 6, "%d swings on the horse" % int(horse.get("circles")))
	horse.desk.leave()
	var clubs := _prop("S1HallClubs") as GymHallRig
	clubs.desk.use(game.player)
	clubs.call(&"toss")
	for frame: int in 60 * 10:
		await get_tree().process_frame
		if float((clubs.get("_air") as Array)[int(clubs.call(&"_next"))]) < 0.03:
			clubs.call(&"toss")
	check(int(clubs.get("catches")) >= 8, "%d catches" % int(clubs.get("catches")))
	clubs.desk.leave()
	await get_tree().process_frame
	# Everything with a handle does something and nothing breaks.
	for id: String in ["ChalkBowl", "KitRack", "HarnessRack", "HeightChart", "FirstAid", "JudgeTable", "TapePlayer", "FoamPit"]:
		var prop := _prop("S1Hall" + id)
		check(prop != null, "no " + id)
		for thing: Node in prop.find_children("*", "Interactable", true, false):
			if not thing is ActivityStation and (thing as Interactable).enabled:
				(thing as Interactable).use(game.player)
				await physics_frames(4)
				var item := Hands.of(game.player).item
				if item != null and item.on_use.is_valid():
					item.on_use.call(game.player)
					await physics_frames(12)
				Hands.of(game.player).discard()
	var tape := _prop("S1HallTapePlayer")
	tape.call(&"play")
	check(bool(tape.get("playing")), "the tape does not play")
	await get_tree().create_timer(6.0).timeout
	check((tape.get("_speaker") as AudioStreamPlayer3D).playing, "no music")
	tape.call(&"stop")


func test_wall_bars_count_whole_lifts() -> void:
	await _enter()
	var bars: GymHallRig
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if node is GymHallRig and (node.get_script() as Script).resource_path.ends_with("hall_wall_bars.gd"):
			bars = node as GymHallRig
			break
	check(bars != null, "no wall bars")
	bars.desk.use(game.player)
	var keys := bars.desk.hint
	await physics_frames(5)
	for i: int in 5:
		await press(&"fire")
	equal(bars.get(&"lifts"), 1, "lifts from pressing while the legs are up")
	await wait_until(func() -> bool: return float(bars.get(&"_legs")) < 0.05, 5.0, "the legs to come down")
	await press(&"fire")
	equal(bars.get(&"lifts"), 2, "lifts")
	bars.desk.leave()
	bars.desk.use(game.player)
	equal(bars.desk.hint, keys, "the keys the next time")
	bars.desk.leave()
