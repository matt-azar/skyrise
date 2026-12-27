extends PierSuite
## The skill games of the Midway and the high striker, played with the player's own buttons.


func test_pier_throwing_bottles() -> void:
	var game_ := await _enter_game("ThrowingBottles") as PierThrowingBottles
	if game_ == null:
		return
	seed(5)
	# A ball into the cloth leaves the stack standing.
	game_.throw_at(Vector3(0.75, 1.5, -2.05))
	await wait_until(func() -> bool: return game_._state == PierThrowingBottles.READY, 8.0, "a wide ball to settle")
	equal(game_.down(), 0, "bottles down after a wide ball")
	equal(game_.balls_left, 2, "balls left")
	equal(Engine.physics_ticks_per_second, 60, "physics steps afterwards")
	# A good one through the buttons, at the bottom row.
	await _hold(PierThrowingGame.SWEET + 0.08)
	await wait_until(func() -> bool: return game_.balls_left == 1, 2.0, "the ball to leave the hand")
	await wait_until(func() -> bool: return game_._state != PierThrowingBottles.FLYING, 8.0, "the bottles to settle")
	check(game_.down() >= 2 or game_._state == PierThrowingBottles.STACKING, "a good ball only moved %d" % game_.down())
	if game_._state == PierThrowingBottles.READY:
		game_.throw_at(Vector3(0, 1.08, -2.05))
	await wait_until(func() -> bool: return game_._state == PierThrowingBottles.STACKING, 8.0, "the round to end")
	var won := pier().tickets()
	check(won >= 1 and won <= 15, "%d tickets for a round" % won)
	check(game_.best >= 2, "best score %d" % game_.best)
	await wait_until(func() -> bool: return game_._state == PierThrowingBottles.READY, 5.0, "the bottles to be stacked")
	equal(game_.down(), 0, "bottles down in a new stack")
	equal(game_.balls_left, 3, "balls in a new round")
	# A loss still pays one ticket for trying.
	for i: int in 3:
		game_.throw_at(Vector3(-0.8, 1.6, -2.05))
		await wait_until(func() -> bool: return game_._state != PierThrowingBottles.FLYING, 8.0, "a ball to settle")
	equal(pier().tickets(), won + 1, "tickets after missing everything")
	await wait_until(func() -> bool: return game_._state == PierThrowingBottles.READY, 5.0, "a new stack")
	# Leaving in the middle of a throw.
	game_.throw_at(Vector3(0, 1.1, -2.05))
	await physics_frames(4)
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	await wait_until(func() -> bool: return game_._state == PierThrowingBottles.READY and game_.balls_left == 3, 12.0, "the stall to tidy itself")
	await _rests(game_)
	equal(Engine.physics_ticks_per_second, 60, "physics steps after leaving")
	await _keeps_best(game_)


## Rounds without the player, to see that good aim wins. The bottles never fall the same way
## twice, even with a seed. A good arm takes down about 39 of 48 and clears one table in five, so
## this plays until three are cleared. 48 rounds without that means the game became too hard.
func test_pier_throwing_fair_bottles() -> void:
	var game_ := await _enter_game("ThrowingBottles") as PierThrowingBottles
	if game_ == null:
		return
	seed(3)
	var total := 0
	var cleared := 0
	var rounds := 0
	while rounds < 8 or (cleared < 3 and rounds < 48):
		rounds += 1
		game_.balls_left = 3
		var last := 0
		for i: int in 3:
			if game_._state != PierThrowingBottles.READY:
				break
			var left := game_.bottles.filter(func(bottle: RigidBody3D) -> bool: return bottle.position.y > PierThrowingBottles.PIT)
			var to: Vector3 = (left.front() as RigidBody3D).position + Vector3(0, 0.07 if last > 0 else 0.09, 0) if last > 0 else Vector3(randf_range(-0.03, 0.03), 1.13, -2.05)
			game_.throw_at(to + Vector3(randfn(0, 0.02), randfn(0, 0.02), 0))
			await wait_until(func() -> bool: return game_._state != PierThrowingBottles.FLYING, 8.0, "a ball to settle")
			last = game_.down()
		total += last
		cleared += int(last == 6)
		await wait_until(func() -> bool: return game_._state == PierThrowingBottles.READY, 6.0, "a new stack")
	print("bottles: %d of %d down, %d of %d cleared" % [total, rounds * 6, cleared, rounds])
	check(total * 48 >= 28 * rounds * 6, "a good arm only took down %d of %d" % [total, rounds * 6])
	check(cleared >= 3, "a good arm only cleared %d of %d tables" % [cleared, rounds])


func test_pier_throwing_rings() -> void:
	var game_ := await _enter_game("ThrowingRings") as PierThrowingRings
	if game_ == null:
		return
	seed(2)
	await _hold(PierThrowingGame.SWEET + 0.08)
	await wait_until(func() -> bool: return game_.rings_left == 5, 2.0, "the ring to leave the hand")
	await wait_until(func() -> bool: return game_._flying < 0, 6.0, "the ring to come down")
	# Dead on, for a win.
	while game_.rings_left > 0:
		game_.toss_at(game_.spot(22) + Vector3.UP * PierThrowingRings.TALL if game_.rings_left > 2 else game_.spot(24) + Vector3.UP * PierThrowingRings.TALL)
		await wait_until(func() -> bool: return game_._flying < 0, 6.0, "the ring to come down")
	check(game_.caught >= 4, "%d rings caught from dead on" % game_.caught)
	check(pier().tickets() >= 8, "%d tickets for a good round" % pier().tickets())
	check(game_.best >= 4, "best of %d" % game_.best)
	await wait_until(func() -> bool: return game_.rings_left == 6, 4.0, "a new round")
	var had := pier().tickets()
	for i: int in 6: # All of them over the end.
		game_.toss_at(Vector3(0.9, 1.0, -2.4))
		await wait_until(func() -> bool: return game_._flying < 0, 6.0, "a ring to land")
	equal(pier().tickets(), had + 1, "tickets for missing everything")
	await wait_until(func() -> bool: return game_.rings_left == 6, 4.0, "another round")
	game_.toss_at(game_.spot(24) + Vector3.UP * PierThrowingRings.TALL)
	await wait_until(func() -> bool: return game_._flying < 0, 6.0, "a ring to land")
	check(game_.post.hint.begins_with("Points  %d" % game_.points), "said: " + game_.post.hint)
	game_._clear()
	# Chance has a hand in it: a middling aim gets some and not all.
	var held := 0
	for i: int in 60:
		var at := game_.spot(randi() % 45) + Vector3(randfn(0, 0.022), PierThrowingRings.TALL, randfn(0, 0.026))
		game_.rings_left = 6
		var before := game_.caught
		game_.toss_at(at)
		while game_._flying >= 0:
			game_._fly(1.0 / 240.0)
		held += game_.caught - before
		game_._clear()
	print("rings: %d of 60 with a middling aim" % held)
	check(held >= 15 and held <= 45, "%d of 60 rings caught with a middling aim" % held)
	game_._clear()
	game_.toss_at(game_.spot(22))
	await press(&"leave")
	await wait_until(func() -> bool: return game_.rings_left == 6 and game_._flying < 0, 8.0, "the stall to tidy itself")
	await _rests(game_)
	await _keeps_best(game_)


func test_pier_throwing_darts() -> void:
	var game_ := await _enter_game("ThrowingDarts") as PierThrowingDarts
	if game_ == null:
		return
	await _hold(0.9)
	await wait_until(func() -> bool: return game_.darts_left == 4, 2.0, "the dart to leave the hand")
	await wait_until(func() -> bool: return game_._flying < 0, 3.0, "the dart to land")
	while game_.darts_left > 0:
		var full := range(40).filter(func(i: int) -> bool: return game_._shown[i] > 0.0)
		game_.throw_at(game_.spot(full[0] as int))
		await wait_until(func() -> bool: return game_._flying < 0, 3.0, "the dart to land")
	check(game_.popped >= 4, "%d balloons popped from dead on" % game_.popped)
	check(pier().tickets() >= 6, "%d tickets for a good round" % pier().tickets())
	await wait_until(func() -> bool: return game_.darts_left == 5 and game_._filling < 0.0, 6.0, "the balloons to fill")
	check(game_._shown.min() > 0.4, "a balloon stayed empty")
	var had := pier().tickets()
	for i: int in 5:
		game_.throw_at(Vector3(1.0, 2.3, -2.51))
		await wait_until(func() -> bool: return game_._flying < 0, 3.0, "the dart to land")
	equal(pier().tickets(), had + 1, "tickets for missing everything")
	await wait_until(func() -> bool: return game_.darts_left == 5 and game_._filling < 0.0, 6.0, "a new round")
	# A limp one gives when it is hit near its edge.
	game_.air[0] = 0.5
	game_._shown[0] = 0.5
	game_.throw_at(game_.spot(0) + Vector3(0.047, 0, 0))
	await wait_until(func() -> bool: return game_._flying < 0, 3.0, "the dart to land")
	equal(game_.popped, 0, "limp balloons popped at the edge")
	await press(&"leave")
	await wait_until(func() -> bool: return game_.darts_left == 5 and game_._filling < 0.0, 6.0, "the stall to tidy itself")
	await _rests(game_)
	await _keeps_best(game_)


func test_pier_throwing_gallery() -> void:
	var game_ := await _enter_game("ThrowingGallery") as PierThrowingGallery
	if game_ == null:
		return
	var eye := Vector3(0, 1.6, 0.3)
	# Everything can be hit, and does what it should.
	for row: PierThrowingGallery.Row in game_.rows:
		var duck := range(row.over.size()).filter(func(i: int) -> bool: return absf(row.at(i).x) < 1.6)[0] as int
		equal(game_.shoot(eye, row.at(duck) + Vector3(0, 0.06, 0) - eye), "duck", "a shot at a duck")
		check(row.is_down[duck], "the duck is still up")
		await wait_until(func() -> bool: return not row.is_down[duck], 20.0, "the duck to come round again")
	equal(game_.points, 3, "points for one of each duck")
	equal(game_.shoot(eye, PierThrowingGallery.STARS[0] - eye), "star", "a shot at a star")
	equal(game_.shoot(eye, game_._pipe_at(2) + Vector3(0, 0.06, 0) - eye), "pipe", "a shot at a pipe")
	equal(game_.shoot(eye, game_._pipe_at(2) + Vector3(0, 0.06, 0) - eye), "", "a shot at a broken pipe")
	equal(game_.shoot(eye, PierThrowingGallery.BELL - eye), "bell", "a shot at the bell")
	equal(game_.shoot(eye, PierThrowingGallery.BELL - eye), "", "a second shot at the bell")
	equal(game_.shoot(eye, Vector3(0.3, 1.0, -2.2) - eye), "", "a shot at the waves")
	equal(game_.points, 11, "points so far")
	# The rest of the round with the trigger.
	for i: int in 14:
		await wait_until(func() -> bool: return game_._pump <= 0.0, 3.0, "the rifle to be pumped")
		await press(&"fire")
		if i == 3:
			await wait_until(func() -> bool: return game_._pump <= 0.0, 3.0, "the rifle to be pumped")
			await press(&"extra")
			equal(game_.rifle, 1, "the next rifle")
	equal(game_.shots_left, 0, "shots left")
	check(pier().tickets() >= 3, "%d tickets for %d points" % [pier().tickets(), game_.points])
	check(game_.best >= 11, "best score %d" % game_.best)
	await wait_until(func() -> bool: return game_.shots_left == 14, 5.0, "a new round")
	check(false not in game_.pipes and game_.bell_open and game_.points == 0, "the targets were not put back")
	# Every shot into the scenery.
	var had := pier().tickets()
	game_._aim = Vector2(0, -0.36)
	for i: int in 14:
		await wait_until(func() -> bool: return game_._pump <= 0.0, 3.0, "the rifle to be pumped")
		await press(&"fire")
	equal(pier().tickets(), had + 1, "tickets for missing everything")
	await wait_until(func() -> bool: return game_.shots_left == 14, 5.0, "another round")
	await wait_until(func() -> bool: return game_._pump <= 0.0, 3.0, "the rifle to be pumped")
	await press(&"fire")
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	await wait_until(func() -> bool: return game_.shots_left == 14, 5.0, "the round to be put away")
	check(not game_._gun.visible and game_._on_counter[game_.rifle].visible, "the rifle is not back on the counter")
	# Nobody about, nothing moves.
	await stand(game_, Vector3(0, 0, 0.9))
	game.player.place(Vector3(-15, game.player.global_position.y, 14.5))
	game.player.frozen = true
	await _rests(game_)
	check(not game_._chain.playing, "the chain still runs with nobody there")
	await _keeps_best(game_)


func test_pier_throwing_striker() -> void:
	var game_ := await _enter_game("ThrowingStriker", Vector3(0, 0, 0.75)) as PierThrowingStriker
	if game_ == null:
		return
	check(not pier().has_ridden("striker"), "the card was punched before the first swing")
	# At the top of the lamps, with the buttons.
	Input.action_press(&"fire")
	Input.parse_input_event(_fire(true))
	await wait_until(func() -> bool: return PierThrowingStriker.lamps_after(game_._held - PierThrowingStriker.LIFT) > 0.985, 6.0, "the lamps to reach the top")
	Input.parse_input_event(_fire(false))
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return game_.bells == 1, 4.0, "the bell")
	equal(pier().tickets(), 10, "tickets for the bell")
	check(pier().has_ridden("striker"), "the card was not punched")
	await wait_until(func() -> bool: return game_._state == PierThrowingStriker.READY, 6.0, "the puck to come down")
	# A tap, and something in between.
	await press(&"fire")
	await wait_until(func() -> bool: return game_._state == PierThrowingStriker.READY, 6.0, "the puck to come down")
	equal(game_.rank, 0, "rank for a tap")
	equal(pier().tickets(), 11, "tickets for a tap")
	game_.swing(0.55)
	var top := [0.0]
	await wait_until(func() -> bool:
		top[0] = maxf(top[0] as float, game_._height)
		return game_._state == PierThrowingStriker.READY, 6.0, "the puck to come down")
	equal(game_.rank, 4, "rank for a bit more than half")
	check(absf((top[0] as float) / PierThrowingStriker.TALL - 0.55) < 0.03, "the puck went up %.2f m" % [top[0]])
	# Leaving with the mallet up, and with the puck on its way.
	Input.parse_input_event(_fire(true))
	await physics_frames(20)
	await press(&"leave")
	Input.parse_input_event(_fire(false))
	equal(game_._state, PierThrowingStriker.READY, "after leaving with the mallet up")
	await get_tree().create_timer(0.6).timeout # The camera comes back first.
	await _use(game_)
	game_.swing(0.8)
	await physics_frames(20)
	await press(&"leave")
	await wait_until(func() -> bool: return game_._state == PierThrowingStriker.READY, 6.0, "the puck to come down by itself")
	equal(pier().tickets(), 20, "tickets for the swing that was left")
	await _rests(game_)
	await _keeps_best(game_)


func test_pier_throwing_barker() -> void:
	var horn := await enter("ThrowingHorn")
	if horn == null:
		return
	await stand(horn, Vector3(1.4, -3.1, 0.0))
	await wait_until(func() -> bool: return not (horn.get("spoken") as Array).is_empty(), 8.0, "the barker to speak")
	check(not Captions.showing(horn).is_empty(), "no subtitle")
	var first := (horn.get("spoken") as Array).duplicate()
	await get_tree().create_timer(3.0).timeout
	equal(horn.get("spoken"), first, "remarks after three more seconds")
	for i: int in 9:
		horn.set("_wait", 0.0)
		horn.call(&"_listen")
	var all := horn.get("spoken") as Array
	equal(all.size(), 10, "remarks before one comes again")
	for line: String in all:
		equal(all.count(line), 1, "times he said " + line)


## Goes up to a game and starts it the way a player does.
func _enter_game(prop: String, from := Vector3(0, 0, 0.8)) -> PierThrowingGame:
	var game_ := await enter(prop) as PierThrowingGame
	if game_ == null:
		return null
	pier().award(-pier().tickets())
	await stand(game_, from)
	await _use(game_)
	await get_tree().create_timer(0.5).timeout
	return game_


func _use(game_: PierThrowingGame) -> void:
	game.player.pitch = 0.0
	await use(game_.post, "the game")
	equal(game.player.station, game_.post, "station in use")


func _fire(down: bool) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"fire"
	event.pressed = down
	return event


func _hold(seconds: float) -> void:
	Input.parse_input_event(_fire(true))
	await get_tree().create_timer(seconds).timeout
	Input.parse_input_event(_fire(false))


## With nobody playing, a game stops working every frame.
func _rests(game_: PierThrowingGame) -> void:
	await wait_until(func() -> bool: return not game_.is_processing(), 5.0, "the game to rest")


func _keeps_best(game_: PierThrowingGame) -> void:
	var saved: Variant = JSON.parse_string(JSON.stringify(game_.capture()))
	var had := game_.best
	check(had > 0, "no best score")
	game_.best = 0
	game_.restore(saved)
	equal(game_.best, had, "best score after coming back")
