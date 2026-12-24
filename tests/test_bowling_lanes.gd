extends TestSuite
## The bowling lanes: the rules, the pins, the machine and the score sheet.

const PROPS := "res://game/props/generated/"
const AT := Vector3(200, 0, 0) # Clear of whatever floor is loaded.


func test_bowling_scores() -> void:
	equal(_total(_many(10, 12)), 300, "a perfect game")
	equal(_total(_many(5, 21)), 150, "all spares of five")
	equal(_total(_many(0, 20)), 0, "all gutters")
	equal(_total(_many(9, 1) + _many(0, 1) + _many(1, 18)), 27, "nine and then ones")
	equal(_total([10, 7, 3, 9, 0, 10, 0, 8, 8, 2, 0, 6, 10, 10, 10, 8, 1]), 167, "a well known game")
	equal(_total([1, 4, 4, 5, 6, 4, 5, 5, 10, 0, 1, 7, 3, 6, 4, 10, 2, 8, 6]), 133, "another well known game")
	equal(_total(_many(0, 18) + _many(10, 1) + [3, 4]), 17, "a strike in the tenth")
	equal(BowlingScore.totals(_whole(_many(10, 9))), _whole([30, 60, 90, 120, 150, 180, 210]), "totals of nine strikes")
	equal(BowlingScore.totals(_whole([9, 1])), _whole([]), "a spare waits for a ball")
	equal(BowlingScore.totals(_whole([9, 1, 4])), _whole([14]), "a spare after its ball")


func test_bowling_frames_and_marks() -> void:
	check(not BowlingScore.is_over(_whole(_many(10, 11))), "eleven strikes ended the game")
	check(BowlingScore.is_over(_whole(_many(10, 12))), "twelve strikes did not end the game")
	check(BowlingScore.is_over(_whole(_many(3, 20))), "an open tenth did not end the game")
	check(not BowlingScore.is_over(_whole(_many(5, 20))), "a spare in the tenth ended the game")
	equal(BowlingScore.frame_now(_whole([])), 0, "first frame")
	equal(BowlingScore.frame_now(_whole([4])), 0, "second ball's frame")
	equal(BowlingScore.frame_now(_whole([4, 3])), 1, "frame after two balls")
	equal(BowlingScore.frame_now(_whole([10])), 1, "frame after a strike")
	equal(BowlingScore.frame_now(_whole(_many(10, 11))), 9, "bonus ball's frame")
	check(not BowlingScore.full_rack(_whole([4])), "a full rack for the second ball")
	check(BowlingScore.full_rack(_whole(_many(10, 10))), "no full rack after a strike in the tenth")
	check(not BowlingScore.full_rack(_whole(_many(10, 10) + [4])), "a full rack inside the tenth")
	check(BowlingScore.full_rack(_whole(_many(0, 19) + [10])), "no full rack after a spare in the tenth")
	equal(BowlingScore.marks([10]), ["X"] as Array[String], "strike")
	equal(BowlingScore.marks([0, 10]), ["-", "/"] as Array[String], "spare with one ball")
	equal(BowlingScore.marks([10, 9, 1]), ["X", "9", "/"] as Array[String], "strike and spare in the tenth")
	equal(BowlingScore.marks([9, 1, 10]), ["9", "/", "X"] as Array[String], "spare and strike in the tenth")
	equal(BowlingScore.best_possible(_whole(_many(10, 9))), 300, "best after nine strikes")
	equal(BowlingScore.best_possible(_whole([9, 0])), 279, "best after an open frame")
	check(BowlingLane.is_split([7, 10] as Array[int]), "seven ten is a split")
	check(BowlingLane.is_split([4, 6, 7, 9, 10] as Array[int]), "the Greek church is a split")
	check(not BowlingLane.is_split([2, 4, 5, 8] as Array[int]), "the bucket is not a split")
	check(not BowlingLane.is_split([1, 2, 10] as Array[int]), "the washout is not a split")


func test_bowling_swing_is_forgiving() -> void:
	var good := BowlingLane.throw_from(BowlingLane.SWEET)
	equal(good.y, 0.0, "slip of a perfect swing")
	equal(BowlingLane.throw_from(BowlingLane.SWEET + 0.05).y, 0.0, "slip just past perfect")
	check(good.x > 7.5, "a perfect swing is slow")
	var quick := BowlingLane.throw_from(0.05)
	check(quick.x > 4.0 and quick.y > 0.02, "a tap should be slow and slide right")
	check(BowlingLane.throw_from(BowlingLane.SWING_END).y < -0.02, "a late ball should pull left")


## Racks side by side: one left alone, and the rest hit in the pocket or head on.
func test_bowling_pins_fall_like_pins() -> void:
	BowlingPlay.fine()
	seed(11)
	var strikes := 0
	var racks: Array[BowlingPins] = []
	var balls: Array[BowlingRoller] = []
	for i: int in 13:
		var lane := Node3D.new()
		lane.position = AT + Vector3(i * 4, 0, 0)
		add_child(lane)
		lane.add_child(BowlingBed.new())
		var pins := BowlingPins.new()
		lane.add_child(pins)
		pins.wake()
		racks.append(pins)
		if i > 0:
			var ball := BowlingRoller.new(14, lane)
			lane.add_child(ball)
			ball.roll(Vector3(0.05 + randf_range(-0.02, 0.02), BowlingPlay.TOP + BowlingPlay.BALL, -12), 6.8, 0.0, 0.0)
			balls.append(ball)
	await get_tree().create_timer(4.5).timeout
	equal(racks[0].standing().size(), 10, "pins standing in a rack left alone")
	for pin: BowlingPin in racks[0].pins:
		check(pin.position.distance_to(BowlingPlay.spot(pin.number)) < 0.002, "pin %d wandered" % pin.number)
	for i: int in range(1, 13):
		var left := racks[i].standing()
		check(left.size() <= 5, "a pocket hit left %s" % [left])
		strikes += int(left.is_empty())
		for pin: BowlingPin in racks[i].pins:
			check(absf(pin.position.x) < 1.0 and pin.position.y > -0.6, "pin %d escaped to %s" % [pin.number, pin.position])
	check(strikes >= 3, "only %d strikes from 12 pocket hits" % strikes)
	for ball: BowlingRoller in balls:
		check(ball.place().z < BowlingPlay.DECK_END and ball.place().z > BowlingPlay.PIT_END - 0.1, "a ball ended at %s" % ball.place())
	for pins: BowlingPins in racks:
		pins.get_parent().queue_free()
	BowlingPlay.coarse()
	equal(Engine.physics_ticks_per_second, 60, "physics steps afterwards")


func test_bowling_a_ball_through_the_station() -> void:
	var lane := await _lane("open", 1)
	var home := await _add("bowling_ball_return", AT + Vector3(0.875, 0, 3.25)) as BowlingBallReturn
	game.player.place(AT + Vector3(0, 0.05, 1.2), 0.0, -0.1)
	await physics_frames(5)
	equal(game.player.target, lane.post, "looking down the lane")
	await press(&"interact")
	equal(game.player.station, lane.post, "station in use")
	lane.post.pressed.emit(_key(KEY_1))
	equal(lane.players.size(), 1, "players")
	await wait_until(lane.is_free, 8.0, "the machine to be ready")
	await get_tree().create_timer(0.3).timeout
	await _hold(BowlingLane.SWEET)
	await wait_until(func() -> bool: return lane.thrown != null, 2.0, "the ball to leave the hand")
	check(12 not in home.balls, "the ball did not come off the rack")
	equal(Engine.physics_ticks_per_second, BowlingPlay.FINE_TICKS, "physics steps while rolling")
	await wait_until(func() -> bool: return lane.thrown == null, 10.0, "the pins to settle")
	equal(Engine.physics_ticks_per_second, 60, "physics steps after rolling")
	var rolls: Array[int] = lane.players[0].rolls
	equal(rolls.size(), 1, "balls on the sheet")
	check(rolls[0] > 0, "a straight ball missed everything")
	await wait_until(lane.is_free, 10.0, "the machine to finish")
	equal(lane.pins.standing().size(), 10 if rolls[0] == 10 else 10 - rolls[0], "pins set down")
	await wait_until(func() -> bool: return 12 in home.balls, 10.0, "the ball to come back")
	# Walk away, and the game is still there.
	await press(&"leave")
	var saved: Variant = JSON.parse_string(JSON.stringify(lane.capture()))
	var other := await _add_lane("open", 1, AT + Vector3(20, 0, 0))
	other.restore(saved)
	equal(other.players[0].rolls, rolls, "game after coming back")
	equal(other.pins.standing(), lane.pins.standing(), "pins after coming back")


func test_bowling_machine_keeps_moved_pins() -> void:
	var lane := await _lane("open", 1)
	var pin := lane.pins.pins[6]
	lane.pins.rack([7, 10] as Array[int])
	pin.position.x += 0.03
	lane.setter.cycle([7, 10] as Array[int], true)
	await get_tree().create_timer(1.9).timeout
	check(pin.position.y > 0.3, "the pin was not lifted")
	await wait_until(func() -> bool: return not lane.setter.busy, 8.0, "the machine to finish")
	check(pin.position.distance_to(BowlingPlay.spot(7) + Vector3(0.03, 0, 0)) < 0.001, "the pin was moved to %s" % pin.position)


func test_bowling_ivys_game() -> void:
	var lane := await _lane("ivy", 4)
	var sheet := await _add("bowling_telescore", AT + Vector3(0, 0, -2.8), {"number": 4}) as BowlingTelescore
	await physics_frames(2)
	equal(lane.players[0].name, "Ivy", "name on the sheet")
	equal(BowlingScore.frame_now(lane.players[0].rolls), 9, "Ivy's frame")
	var marks := sheet.sheet.find_children("*", "Control", true, false).filter(
			func(node: Node) -> bool: return node is BowlingSheet.Mark)
	equal(marks.size(), 1 + 9 + 7, "marks on Ivy's sheet")
	for down: int in [10, 10, 9]:
		lane.call(&"_count", BowlingPins.everyone().slice(0, 10 - down))
		await wait_until(lane.is_free, 9.0, "the machine to finish")
	equal(lane.ivy_total, 299, "Ivy's score")
	await get_tree().create_timer(0.6).timeout
	var saved: Dictionary = JSON.parse_string(JSON.stringify(lane.capture()))
	check(not String(saved.note).is_empty(), "nothing in the eleventh box")
	lane.call(&"_new_game", ["You"] as Array[String])
	equal(lane.ivy_total, 299, "Ivy's score after a new game")
	equal(lane.players[0].rolls.size(), 0, "balls in the new game")


func test_bowling_against_the_house() -> void:
	var lane := await _lane("open", 2)
	lane.call(&"_new_game", ["You", "House"] as Array[String])
	(lane.players[0].rolls as Array[int]).append(3)
	lane.set(&"_up", [1, 2, 3, 4, 5, 6, 7] as Array[int])
	lane.call(&"_count", [1, 2, 3, 4] as Array[int])
	equal(lane.turn, 1, "whose turn it is")
	await wait_until(func() -> bool: return lane.thrown != null, 14.0, "the house to bowl")
	await wait_until(func() -> bool: return lane.players[1].rolls.size() == 1, 12.0, "the house's ball")


func test_bowling_practice_and_bumpers() -> void:
	var lane := await _lane("practice", 5)
	equal(lane.pins.standing(), BowlingScore.whole(BowlingSheet.LEAVES[0][1]), "the first leave")
	lane.call(&"_set_leaf", 7)
	await wait_until(lane.is_free, 9.0, "the leave to be set")
	equal(lane.pins.standing(), [7, 10] as Array[int], "seven ten")
	lane.call(&"_practiced", [] as Array[int])
	equal(lane.converted, [7] as Array[int], "leaves picked up")
	var bumped := await _add_lane("bumpers", 3, AT + Vector3(10, 0, 0))
	bumped.bowl(0.3, 7.0, 0.05, 0.0, 10, BowlingLane.By.LOOSE)
	var ball := bumped.thrown
	await wait_until(func() -> bool: return bumped.thrown == null or ball.place().z < -17.0, 8.0, "the ball to reach the pins")
	check(bumped.thrown != null and not ball.in_gutter, "the bumpers let the ball into the gutter")


func test_bowling_gutter_takes_a_wide_ball() -> void:
	var lane := await _lane("open", 1)
	lane.bowl(0.3, 7.0, 0.05, 0.0, 10, BowlingLane.By.LOOSE)
	var ball := lane.thrown
	await wait_until(func() -> bool: return lane.thrown == null or ball.place().z < -17.5, 8.0, "the ball to reach the end")
	check(lane.thrown != null and ball.in_gutter, "a wide ball stayed on the lane")
	await wait_until(func() -> bool: return lane.thrown == null, 8.0, "the ball to be gone")
	equal(lane.pins.standing().size(), 10, "pins after a gutter ball")


func test_bowling_balls_in_hand() -> void:
	var lane := await _lane("open", 1)
	var rack := await _add("bowling_ball_rack", AT + Vector3(0, 0, 3.4)) as BowlingBallRack
	game.player.place(AT + Vector3(0, 0.05, 1.0), 0.0, -0.4)
	rack.call(&"_use", game.player, 5)
	var hands := Hands.of(game.player)
	check(Hands.has(rack, "bowling_ball:12"), "no 12 lb ball in hand")
	equal(rack.balls[5], 0, "place left on the rack")
	await physics_frames(3)
	await press(Hands.USE)
	equal(hands.item, null, "in hand after bowling it")
	await wait_until(func() -> bool: return lane.thrown != null, 3.0, "the lane to take the loose ball")
	equal(lane.thrown.pounds, 12, "weight of the ball")
	# One set down rolls like a ball, and can be picked up again.
	hands.take(BowlingBall.new(8))
	hands.put_down()
	var dropped := game.floors.floor_root.find_children("Dropped*", "", true, false).back() as Hands.Dropped
	check((dropped.get_node(^"Shape") as CollisionShape3D).shape is SphereShape3D, "a dropped ball is a box")


func test_bowling_foul_line_cosmic_and_closed() -> void:
	var lane := await _lane("closed", 6)
	equal(lane.post, null, "station on a closed lane")
	check(not lane.is_free(), "a closed lane is free")
	var open := await _add_lane("open", 1, AT + Vector3(10, 0, 0))
	await _add("bowling_mirror_ball", AT + Vector3(10, 0, -6))
	game.player.place(AT + Vector3(10, 0.05, 0.5), 0.0, 0.0)
	await physics_frames(4)
	var before: int = BowlingLane._quiet_until
	game.player.place(AT + Vector3(10, 0.05, -1.5), 0.0, 0.0)
	await physics_frames(6)
	check(BowlingLane._quiet_until > before, "no foul past the line")
	get_tree().call_group("bowling_cosmic", "set_cosmic", true)
	check(open.is_cosmic and bool(open.capture().cosmic), "cosmic bowling is not remembered")
	get_tree().call_group("bowling_cosmic", "set_cosmic", false)


func _lane(kind: String, number: int) -> BowlingLane:
	await start_game()
	return await _add_lane(kind, number, AT)


func _add_lane(kind: String, number: int, at: Vector3) -> BowlingLane:
	return await _add("bowling_lane", at, {"kind": kind, "number": number}) as BowlingLane


func _add(prop: String, at: Vector3, values := {}) -> Prop:
	var made := (load(PROPS + prop + ".tscn") as PackedScene).instantiate() as Prop
	for key: String in values:
		made.set(key, values[key])
	made.position = at
	game.floors.floor_root.add_child(made)
	await physics_frames(2)
	return made


## Holds the swing for some seconds, as a finger would.
func _hold(seconds: float) -> void:
	Input.action_press(&"fire")
	await get_tree().create_timer(seconds).timeout
	Input.action_release(&"fire")


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _many(pins: int, count: int) -> Array:
	var rolls := []
	rolls.resize(count)
	rolls.fill(pins)
	return rolls


func _whole(rolls: Array) -> Array[int]:
	return BowlingScore.whole(rolls)


func _total(rolls: Array) -> int:
	return BowlingScore.total(_whole(rolls))
