extends TestSuite
## The billiard hall: pool, shuffleboard, darts and what stands around them.

const UP := 40.0
const FOLDER := "res://game/props/generated/bowling_"


func test_stop_shot_and_spin() -> void:
	for spin: Array in [[-0.07, -0.03, 0.03], [0.4, 0.15, 0.9], [-0.4, -0.9, -0.12]]:
		var sim := TableSim.pool()
		sim.put(0, Vector3(-0.4, 0, 0))
		sim.put(1, Vector3(-0.2, 0, 0))
		sim.strike(0, Vector3.RIGHT, 2.2, Vector2(0, spin[0]))
		var met := -0.2 - TableSim.BALL_RADIUS * 2.0
		# Before it can come back from a cushion.
		for i: int in 40:
			sim.advance(0.05)
			if sim.ball(0).velocity == Vector3.ZERO:
				break
		var went := sim.ball(0).at.x - met
		check(went > spin[1] and went < spin[2], "tip at %s left the cue ball %s past the hit" % [spin[0], went])


func test_momentum_and_angle() -> void:
	var sim := TableSim.pool()
	sim.put(0, Vector3(-0.3, 0, 0))
	sim.put(1, Vector3(0, 0, 0.0286))
	sim.strike(0, Vector3.RIGHT, 2.0, Vector2(0, 0.4))
	while sim.ball(1).velocity == Vector3.ZERO:
		sim.advance(0.001)
	var along := sim.ball(0).velocity + sim.ball(1).velocity
	check(absf(along.x - 2.0) < 0.05 and absf(along.z) < 0.02, "momentum went from (2, 0) to %s" % along)
	var cut := rad_to_deg(sim.ball(1).velocity.signed_angle_to(Vector3.RIGHT, Vector3.UP))
	check(absf(cut - 30.0) < 1.0, "a half-ball hit sent it off at %s degrees" % cut)


func test_side_spin_turns_off_a_cushion() -> void:
	var ends: Array[float] = []
	for side: float in [-0.5, 0.0, 0.5]:
		var sim := TableSim.pool()
		sim.put(0, Vector3(0.4, 0, 0))
		sim.strike(0, Vector3.RIGHT, 1.8, Vector2(side, 0))
		sim.settle()
		ends.append(sim.ball(0).at.z)
	check(absf(ends[1]) < 0.001, "a plain ball came back crooked: %s" % ends[1])
	check(ends[0] < -0.05 and ends[2] > 0.05, "side did not turn the ball: %s" % [ends])


func test_break() -> void:
	for seed_number: int in 4:
		var sim := TableSim.pool()
		PoolRack.fill(sim, PoolRules.EIGHT, seed_number)
		sim.strike(0, Vector3(1, 0, 0.002 * seed_number), 9.0, Vector2(0, 0.1))
		var energy := sim.energy()
		var spent := 0.0
		while sim.is_moving() and spent < 30.0:
			sim.advance(0.02)
			spent += 0.02
			var now := sim.energy()
			check(now <= energy + 1e-4, "energy grew from %s to %s" % [energy, now])
			energy = now
			_check_places(sim)
		check(spent < 30.0, "the balls never came to rest")
		var spread := 0.0
		var up := sim.left()
		for id: int in up:
			spread += absf(sim.ball(id).at.x - 0.635) + absf(sim.ball(id).at.z)
		check(spread / up.size() > 0.35, "the rack hardly moved: %s" % (spread / up.size()))


func test_same_shot_same_end() -> void:
	var ends: Array[Array] = []
	for frame: float in [1.0 / 60.0, 1.0 / 37.0, 0.25]:
		var sim := TableSim.pool()
		PoolRack.fill(sim, PoolRules.NINE, 5)
		sim.strike(0, Vector3(1, 0, 0.02), 7.0)
		while sim.is_moving():
			sim.advance(frame)
		ends.append(sim.capture())
	check(ends[0] == ends[1] and ends[0] == ends[2], "the frame rate changed the shot")


func test_pockets() -> void:
	# From every side, a ball sent at the middle of a pocket goes in.
	for i: int in 6:
		for speed: float in [1.2, 3.0, 6.0]:
			var sim := TableSim.pool()
			sim.put(0, Vector3(0.1, 0, 0.05))
			sim.strike(0, sim.pockets[i].mouth - sim.ball(0).at, speed)
			sim.settle()
			check(not sim.is_up(0), "missed pocket %d at %s m/s, now at %s" % [i, speed, sim.ball(0).at])
	var hanging := TableSim.pool()
	PoolRack.leave(hanging)
	hanging.settle()
	check(hanging.is_up(8), "the eight fell in by itself")
	hanging.strike(0, hanging.ball(8).at - hanging.ball(0).at, 1.4)
	hanging.settle()
	check(not hanging.is_up(8), "the hanging eight stayed up")


func test_nothing_escapes() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i: int in 60:
		var sim := TableSim.pool()
		for id: int in 5:
			var at := Vector3(dice.randf_range(-1.2, 1.2), 0, dice.randf_range(-0.6, 0.6))
			if sim.is_free(at) or id == 0:
				sim.put(id, at.clamp(Vector3(-1.2, 0, -0.6), Vector3(1.2, 0, 0.6)))
		sim.strike(0, Vector3.RIGHT.rotated(Vector3.UP, dice.randf() * TAU), dice.randf_range(3, 9), Vector2(dice.randf_range(-0.5, 0.5), dice.randf_range(-0.5, 0.5)))
		sim.settle()
		check(not sim.is_moving(), "still moving")
		_check_places(sim)


func test_rules_of_eight() -> void:
	var rules := PoolRules.new()
	var all: Array[int] = []
	all.assign(range(1, 16))
	var after := rules.judge(all, 1, [] as Array[int], false)
	equal(rules.turn, 1, "turn after a dry break")
	after = rules.judge(all, 3, [2] as Array[int], false)
	check(after.again and rules.groups == ([1, 0] as Array[int]), "the house should be on solids: %s" % [rules.groups])
	after = rules.judge(all, 11, [] as Array[int], false)
	check(after.foul and rules.turn == 0, "hitting the wrong group should be a foul")
	after = rules.judge(all, 9, [10] as Array[int], true)
	check(after.foul and rules.turn == 1, "a scratch should end the turn")
	rules.turn = 0
	var last: Array[int] = [1, 8, 9]
	equal(rules.targets(last), [9] as Array[int], "stripes to shoot at")
	rules.judge(last, 9, [9] as Array[int], false)
	last = [1, 8]
	equal(rules.targets(last), [8] as Array[int], "to shoot at with no stripes left")
	rules.judge(last, 8, [8] as Array[int], false)
	equal(rules.winner, 0, "winner on the eight")
	rules = PoolRules.new()
	rules.is_break = false
	rules.judge(all, 1, [8] as Array[int], false)
	equal(rules.winner, 1, "winner when the eight goes too early")


func test_what_to_shoot_at() -> void:
	var rules := PoolRules.new()
	equal(rules.duty([1, 8, 9]), "Shoot at solids or stripes.", "an open table")
	rules.groups = [1, 0]
	equal(rules.duty([1, 8, 9]), "Shoot at stripes.", "with stripes left")
	equal(rules.duty([1, 8]), "Shoot the eight.", "with none left")
	rules.game = PoolRules.NINE
	equal(rules.duty([4, 7, 9]), "Hit the 4 first.", "nine-ball")


func test_rules_of_nine() -> void:
	var rules := PoolRules.new()
	rules.game = PoolRules.NINE
	var all: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	check(rules.judge(all, 1, [4] as Array[int], false).again, "a ball on the break should keep the turn")
	check(rules.judge(all, 2, [] as Array[int], false).foul, "the lowest ball must be hit first")
	equal(rules.turn, 1, "turn after a foul")
	equal(rules.judge(all, 3, [9] as Array[int], false).respot, 9, "the nine after a foul")
	rules.judge(all, 1, [9] as Array[int], false)
	equal(rules.winner, 0, "winner on a combination")


func test_house_can_play() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var potted := 0
	var fouls := 0
	const TRIES := 40
	for i: int in TRIES:
		var sim := TableSim.pool()
		sim.put(0, Vector3(dice.randf_range(-1.1, 1.1), 0, dice.randf_range(-0.55, 0.55)))
		for id: int in [1, 2, 3, 9, 10, 11]:
			var at := Vector3(dice.randf_range(-1.2, 1.2), 0, dice.randf_range(-0.6, 0.6))
			if sim.is_free(at):
				sim.put(id, at)
		var rules := PoolRules.new()
		rules.is_break = false
		rules.groups = [1, 0]
		rules.turn = 1
		var before := sim.left()
		var shot := PoolHouse.shots(sim, rules.targets(before), false)[0]
		PoolHouse.fumble(shot, dice, PoolTable.UNSTEADY)
		sim.strike(0, shot.direction, shot.speed, shot.tip)
		sim.settle()
		var first := -1
		for event: TableSim.Event in sim.take_events():
			if event.kind == TableSim.HIT and first < 0:
				first = event.other if event.ball == 0 else event.ball
		if PoolRules.group_of(first) != 0 or not sim.is_up(0):
			fouls += 1
		elif sim.left().size() < before.size():
			potted += 1
	print("house potted %d and fouled %d of %d" % [potted, fouls, TRIES])
	check(potted > TRIES * 0.35 and potted < TRIES * 0.9, "the house potted %d of %d" % [potted, TRIES])
	check(fouls < TRIES * 0.25, "the house fouled %d of %d" % [fouls, TRIES])


func test_pool_through_the_station() -> void:
	var table := await _put("pool_table", Vector3(0, 0, 6)) as PoolTable
	await _sit_at(table, Vector3(0, 0, 1.5))
	equal(table.phase, PoolTable.Phase.MENU, "phase on arriving")
	await _answer(1)
	equal(table.phase, PoolTable.Phase.PLACE, "phase when breaking")
	await _tap_fire()
	equal(table.phase, PoolTable.Phase.AIM, "phase after setting the ball down")
	var aim: float = table.get(&"_aim")
	_move_mouse(Vector2(3, 0))
	await get_tree().process_frame
	var fine: float = absf(float(table.get(&"_aim")) - aim)
	check(fine > 0.0001 and fine < 0.003, "a small nudge turned the aim by %s" % fine)
	_move_mouse(Vector2(-3, 0))
	await _hold_fire(1.6)
	equal(table.phase, PoolTable.Phase.STROKE, "phase after letting go")
	var speed: float = table.get(&"_speed")
	check(speed > 6.0, "a full pull gave %s m/s" % speed)
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return table.phase == PoolTable.Phase.ROLL, 5.0, "the break")
	await wait_until(func() -> bool: return table.phase != PoolTable.Phase.ROLL and table.phase != PoolTable.Phase.PAUSE, 20.0, "the balls to stop")
	# The house plays on by itself until it is the player's turn, or the game ends.
	table.rules.turn = 1
	table.call(&"_next_turn")
	await wait_until(func() -> bool: return table.phase == PoolTable.Phase.ROLL, 10.0, "the house to shoot")
	var saved := table.capture()
	check(saved.balls != table.sim.capture() or table.sim.is_moving(), "saving in the middle of a shot")
	await wait_until(func() -> bool: return table.phase != PoolTable.Phase.ROLL, 20.0, "the house's shot")
	Engine.time_scale = 1.0
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	table.restore(JSON.parse_string(JSON.stringify(saved)))
	equal(table.sim.capture().size(), 16, "balls after coming back")


func test_a_whole_game_ends() -> void:
	# The house against itself, with nobody watching.
	for kind: String in [PoolRules.EIGHT, PoolRules.NINE]:
		var sim := TableSim.pool()
		var dice := RandomNumberGenerator.new()
		dice.seed = 8
		PoolRack.fill(sim, kind, 2)
		var rules := PoolRules.new()
		rules.game = kind
		var in_hand := false
		var shots := 0
		while rules.winner < 0 and shots < 120:
			shots += 1
			var before := sim.left()
			var shot := PoolHouse.shots(sim, rules.targets(before), in_hand)[0]
			if in_hand and shot.place != Vector3.INF:
				sim.put(0, shot.place)
			if shots == 1:
				shot.speed = 9.0
			PoolHouse.fumble(shot, dice, PoolTable.UNSTEADY)
			sim.strike(0, shot.direction, shot.speed, shot.tip)
			sim.settle()
			var first := -1
			var potted: Array[int] = []
			for event: TableSim.Event in sim.take_events():
				if event.kind == TableSim.HIT and first < 0:
					first = event.other if event.ball == 0 else event.ball
				elif event.kind == TableSim.DROP and event.ball != 0:
					potted.append(event.ball)
			var scratched := not sim.is_up(0)
			var outcome := rules.judge(before, first, potted, scratched)
			if scratched:
				sim.put(0, PoolRack.free_spot(sim, PoolRack.HEAD, 0))
			if outcome.respot >= 0:
				sim.put(outcome.respot, PoolRack.free_spot(sim, PoolRack.FOOT, outcome.respot))
			in_hand = outcome.foul
		print("%s took %d shots" % [kind, shots])
		check(rules.winner >= 0, "%s never ended" % kind)


func test_the_unfinished_game() -> void:
	var table := await _put("pool_table", Vector3(0, 0, 6), {"starts": "left"}) as PoolTable
	equal(table.sim.left(), [8] as Array[int], "balls left hanging")
	await _sit_at(table, Vector3(0, 0, 1.5))
	await _answer(1)
	equal(table.phase, PoolTable.Phase.AIM, "phase when going on with it")
	# The aim starts on the eight. Straight through it, both go down.
	await _hold_fire(0.9)
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return table.phase == PoolTable.Phase.PAUSE, 15.0, "the shot to end")
	equal([table.wins, table.losses], [0, 0], "score after losing somebody else's game")
	await wait_until(func() -> bool: return table.phase == PoolTable.Phase.AIM, 15.0, "another try")
	equal(table.sim.left(), [8] as Array[int], "balls set up again")
	# Low on the cue ball, it stays up.
	Input.action_press(&"extra")
	_move_mouse(Vector2(0, 75))
	Input.action_release(&"extra")
	Engine.time_scale = 1.0
	await _hold_fire(0.9)
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return table.phase == PoolTable.Phase.PAUSE, 15.0, "the second shot to end")
	equal(table.wins, 1, "wins")
	check(Captions.showing(table).contains("You win."), "said: " + Captions.showing(table))


func test_shuffleboard() -> void:
	var sim := TableSim.shuffleboard()
	for spot: Array in [[1, 2.13], [2, 1.9], [3, 1.4], [5, 1.7], [6, 0.9]]:
		sim.put(spot[0], Vector3(spot[1], 0, float(spot[0]) * 0.08 - 0.25))
	equal(PuckShuffleboard.tally(sim), [0, 6] as Array[int], "side and points")
	sim.strike(1, Vector3.RIGHT, 1.0)
	sim.settle()
	check(not sim.is_up(1), "a puck should fall off the end")
	var board := await _put("shuffleboard", Vector3(0, 0, 6)) as PuckShuffleboard
	await _sit_at(board, Vector3(0, 0, 1.4))
	await _answer(1)
	equal(board.phase, PuckShuffleboard.Phase.AIM, "phase when starting")
	check(Captions.showing(board).contains("farthest puck"), "said: " + Captions.showing(board))
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return board._power > 0.05, 3.0, "the pull to begin")
	var short := board._line.basis.z.length()
	await wait_until(func() -> bool: return board._power > 0.4, 3.0, "a longer pull")
	check(board._line.basis.z.length() > short + 0.2, "the line did not grow with the pull")
	await press(&"extra")
	Input.action_release(&"fire")
	await get_tree().process_frame
	equal(board.phase, PuckShuffleboard.Phase.AIM, "phase after starting over")
	await _hold_fire(1.1)
	equal(board.phase, PuckShuffleboard.Phase.SLIDE, "phase after pushing")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return board.phase == PuckShuffleboard.Phase.AIM, 12.0, "the house's puck")
	var mine := board.sim.ball(1)
	check(mine.state != TableSim.ON_TABLE or mine.at.x > 0.5, "the first puck stopped at %s" % mine.at)
	Engine.time_scale = 1.0
	await press(&"leave")
	equal(board.phase, PuckShuffleboard.Phase.IDLE, "phase after leaving")


func test_dart_beds() -> void:
	for spot: Array in [[Vector2(0, 0.103), "Treble 20"], [Vector2(0, 0.166), "Double 20"], [Vector2(0.003, 0.002), "Bull"], [Vector2(0.012, 0), "25"],
			[Vector2(0.13, 0), "6"], [Vector2(0, -0.13), "3"], [Vector2(-0.13, 0), "11"], [Vector2(0.04, 0.12), "1"], [Vector2(-0.04, 0.12), "5"], [Vector2(0.18, 0), "Miss"]]:
		equal(DartRules.bed_at(spot[0]).words(), spot[1], "bed at %s" % spot[0])
	var seen := {}
	for number: int in DartRules.ORDER:
		seen[number] = true
	equal(seen.size(), 20, "numbers on the board")
	var rules := DartRules.new(DartRules.DOWN_DOUBLE)
	rules.left = 40
	rules.begin_turn()
	check(rules.throw(DartRules.bed_at(Vector2(0, 0.13))).hit and rules.left == 20, "a 20 from 40")
	check(rules.throw(DartRules.bed_at(Vector2(0, 0.13))).bust and rules.left == 40, "a plain 20 cannot finish")
	rules = DartRules.new(DartRules.CLOCK)
	for number: int in range(1, 22):
		var way := DartRules.ORDER.find(number) * TAU / 20.0
		rules.throw(DartRules.bed_at(Vector2(sin(way), cos(way)) * (0.13 if number < 21 else 0.0)))
	check(rules.done and rules.darts == 21, "around the clock took %d darts" % rules.darts)


func test_darts_through_the_station() -> void:
	var board := await _put("darts", Vector3(0, 0, 4)) as DartBoard
	await _sit_at(board, Vector3(0, 0, 1.6), Vector3(0.6, 1.72, 0.1))
	await _answer(1)
	Engine.time_scale = 2.0
	for i: int in 3:
		await _hold_fire(0.7)
		await wait_until(func() -> bool: return board.phase in [DartBoard.Phase.AIM, DartBoard.Phase.PULL_OUT], 5.0, "the dart to land")
	equal(board.phase, DartBoard.Phase.PULL_OUT, "phase after three darts")
	check(board.rules.left < 301 or Captions.showing(board).contains("Miss"), "nothing scored")
	var stuck: Vector3 = (board.get(&"_darts")[0] as Node3D).position
	check(absf(stuck.z - DartBoard.MIDDLE.z) < 0.02, "the dart is at %s" % stuck)
	await get_tree().create_timer(0.6).timeout
	await _tap_fire()
	equal(board.phase, DartBoard.Phase.AIM, "phase after pulling them out")


func test_cues_and_beads() -> void:
	var rack := await _put("cue_rack", Vector3(0, 0, 4)) as PoolCueRack
	var handles: Array = rack.get(&"_handles")
	(handles[0] as Interactable).use(game.player)
	check(Hands.has(rack, "cue"), "no cue in hand")
	Hands.of(game.player).item.on_use.call(game.player)
	(handles[PoolCueRack.EMPTY] as Interactable).use(game.player)
	check(Hands.has(rack, "cue"), "the empty place should not keep a cue")
	(handles[0] as Interactable).use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after putting it back")
	var chairs := await _put("spectator_chairs", Vector3(3, 0, 5))
	var seats := chairs.find_children("*", "Seat", true, false)
	equal(seats.size(), 2, "seats")
	(seats[0] as Seat).use(game.player)
	equal(game.player.seat, seats[0], "sitting in")
	game.player.stand()
	var beads := await _put("score_beads", Vector3(0, 0, 5)) as ScoreBeads
	ScoreBeads.count_near(rack, 1)
	equal(beads.counts, [0, 1] as Array[int], "beads")
	var lamp := await _put("pool_lamp", Vector3(0, 0, 6)) as PoolLamp
	lamp.pull()
	equal(lamp.capture(), false, "the lamp after a pull")


func _put(kind: String, at: Vector3, values := {}) -> Node3D:
	if game == null:
		await start_game()
		# A floor of its own, well above whatever stands on the real one.
		var ground := StaticBody3D.new()
		Blocks.add_shape(ground, "Shape", Vector3(30, 0.2, 30), Vector3(0, UP - 0.1, 0))
		game.floors.floor_root.add_child(ground)
	var prop := (load(FOLDER + kind + ".tscn") as PackedScene).instantiate() as Node3D
	for key: String in values:
		prop.set(key, values[key])
	game.floors.floor_root.add_child(prop)
	prop.global_position = game.floors.floor_root.global_position + at + Vector3.UP * UP
	await physics_frames(2)
	return prop


## Walks up to a game and starts it with the use key.
func _sit_at(prop: TableGame, from: Vector3, focus := Vector3(0, 0.86, 0.0)) -> void:
	game.player.place(prop.to_global(from) + Vector3.UP * 0.02)
	# Loading leaves a long frame behind, and several physics steps can share it.
	await get_tree().process_frame
	await get_tree().process_frame
	await look_at_point(prop.to_global(focus))
	await get_tree().process_frame
	await physics_frames(2)
	equal(game.player.target, prop.desk, "looking at the game")
	await press(&"interact")
	equal(game.player.station, prop.desk, "station in use")
	await get_tree().process_frame


func _answer(number: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + number) as Key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _move_mouse(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	event.screen_relative = by
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _hold_fire(seconds: float) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_press(&"fire")
	await get_tree().create_timer(seconds).timeout
	Input.action_release(&"fire")
	await get_tree().process_frame
	await get_tree().process_frame


func _tap_fire() -> void:
	await _hold_fire(0.05)


func clean_up() -> void:
	Engine.time_scale = 1.0
	Input.action_release(&"fire")
	await super()


func _check_places(sim: TableSim) -> void:
	for i: int in sim.balls.size():
		var one := sim.balls[i]
		if one.state != TableSim.ON_TABLE:
			continue
		check(absf(one.at.x) < TableSim.HALF.x + 0.07 and absf(one.at.z) < TableSim.HALF.y + 0.07,
				"ball %d escaped to %s" % [one.id, one.at])
		for j: int in range(i + 1, sim.balls.size()):
			var two := sim.balls[j]
			if two.state == TableSim.ON_TABLE:
				check(one.at.distance_to(two.at) > TableSim.BALL_RADIUS * 2.0 - 0.0015, "balls %d and %d overlap" % [one.id, two.id])
