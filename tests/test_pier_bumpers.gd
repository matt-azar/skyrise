extends PierSuite
## The bumper cars and the Tea Party: driving, bouncing, scoring, spinning, and getting off halfway.

const STEP := 1.0 / 60.0


func test_pier_bumpers_a_car_cannot_leave_the_floor() -> void:
	var rink := PierBumpersRink.new()
	var car := rink.add(Vector2.ZERO, 0.0)
	var knocks: Array[float] = []
	rink.bumped.connect(func(_a: int, b: int, speed: float, _at: Vector2, _by_a: bool, _by_b: bool) -> void:
		equal(b, -1, "nothing but the curb to hit")
		knocks.append(speed))
	car.throttle = 1.0
	for i: int in 90:
		rink.advance(STEP)
	check(knocks.size() >= 1 and knocks[0] > 2.0, "it should reach the north curb at speed: %s" % [knocks])
	check(car.at.y < -1.5, "it drove the wrong way")
	seed(5)
	for i: int in 3000: # Blind driving for 50 seconds, from corner to corner
		if i % 40 == 0:
			car.steer = randf_range(-1, 1)
			car.throttle = 1.0 if randf() < 0.8 else -1.0
		rink.advance(STEP)
		for side: float in [-1.0, 1.0]:
			var end := (car.at + car.ahead() * side * PierBumpersRink.REACH).abs()
			check(end.x < PierBumpersRink.HALF.x - PierBumpersRink.RADIUS + 0.03 and end.y < PierBumpersRink.HALF.y - PierBumpersRink.RADIUS + 0.03, "outside at %s" % car.at)
	car.throttle = 0.0
	for i: int in 240:
		rink.advance(STEP)
	check(rink.is_still(), "it never stops")


func test_pier_bumpers_cars_bounce_off_each_other() -> void:
	var rink := PierBumpersRink.new()
	var a := rink.add(Vector2(-2, 0), -PI / 2.0) # Heading east.
	var b := rink.add(Vector2(1, 0.35), 0.0)
	a.speed = Vector2(2.8, 0)
	a.throttle = 1.0
	var seen: Array[bool] = []
	rink.bumped.connect(func(_a: int, _b: int, speed: float, _at: Vector2, by_a: bool, by_b: bool) -> void:
		if seen.is_empty():
			check(speed > 2.0, "a slow hit: %f" % speed)
			seen.append_array([by_a, by_b]))
	for i: int in 200:
		rink.advance(STEP)
		if not seen.is_empty():
			break
	equal(seen, [true, false] as Array[bool], "who hit whom")
	check(b.speed.x > 1.2, "the other car was not thrown: %s" % b.speed)
	check(absf(b.spin) > 0.2, "a hit off its middle should turn it")
	check(a.speed.x < 1.2, "the car that hit was not stopped: %s" % a.speed)
	for i: int in 200:
		rink.advance(STEP)
		check(a.at.distance_to(b.at) > 2.0 * PierBumpersRink.RADIUS - 0.08, "one car is inside the other")


func test_pier_bumpers_a_round_with_nobody_driving() -> void:
	var ride := await enter("BumpersRink") as PierBumpersRide
	var booth := game.floors.floor_root.get_node("Generated/Props/BumpersBooth") as PierBumpersBooth
	check(not ride.is_processing(), "the cars should rest at first")
	await stand(booth, Vector3(-0.42, 0, 0.95))
	await use(booth.switch, "the knife switch")
	check(ride.is_running(), "the switch did nothing")
	var before := ride.rink.cars.map(func(car: PierBumpersRink.Car) -> Vector2: return car.at)
	await run(ride, 8.0)
	var moved := 0
	for i: int in 8:
		moved += int(ride.rink.cars[i].at.distance_to(before[i]) > 0.5)
	check(moved >= 6, "only %d cars drove" % moved)
	equal(ride.hits, 0, "hits with nobody driving")
	booth.switch.use(game.player)
	check(not ride.is_running(), "the switch did not stop them")
	await run(ride, 6.0)
	check(not ride.is_processing(), "the ride still works although it stands still")


func test_pier_bumpers_driving_scoring_and_leaving() -> void:
	seed(3)
	var ride := await enter("BumpersRink") as PierBumpersRide
	await stand(ride, Vector3(0, 0, 4.2))
	await use(ride.seat, "the gate")
	check(ride.mine >= 0 and ride.mine != PierBumpersRide.SHY, "no car for the player")
	check(ride.is_running(), "getting in should start a round")
	check(Captions.showing(ride).contains("hits you make count"), "nothing says what counts")
	var own := ride.rink.cars[ride.mine]
	var start := own.at
	Input.action_press(&"forward")
	await get_tree().process_frame
	await run(ride, 3.0)
	check(own.at.distance_to(start) > 0.5 or own.loose > 0.0, "the car did not go")
	await get_tree().create_timer(0.6).timeout # The camera takes a moment to get there.
	check(game.player.camera.global_position.distance_to(ride.cars[ride.mine].global_position) < 1.8, "the player's eyes are not in the car")
	# Chase whoever is nearest until a few hits count.
	for i: int in 900:
		var prey := -1
		for j: int in 8:
			if j != ride.mine and (prey < 0 or ride.rink.cars[j].at.distance_to(own.at) < ride.rink.cars[prey].at.distance_to(own.at)):
				prey = j
		var way := ride.rink.cars[prey].at - own.at
		var off := wrapf(atan2(-way.x, -way.y) - own.yaw, -PI, PI)
		Input.action_release(&"left")
		Input.action_release(&"right")
		if absf(off) > 0.15:
			Input.action_press(&"left" if off > 0.0 else &"right")
		ride._process(STEP)
		if ride.hits >= 3:
			break
	for key: StringName in [&"left", &"right", &"forward"]:
		Input.action_release(key)
	check(ride.hits >= 3, "only %d hits" % ride.hits)
	equal(ride.best, ride.hits, "the best")
	var board := game.floors.floor_root.get_node("Generated/Props/BumpersBoard")
	equal(board.call(&"reading", "hits"), "%03d" % ride.hits, "hits on the board")
	ride.time_left = PierBumpersRide.LAST_CALL + 0.01
	ride._process(STEP)
	check(Captions.showing(ride).contains("seconds left"), "the round would end without a warning")
	ride.time_left = 60.0
	var other := ride.mine
	await press(&"extra")
	check(ride.mine != other and ride.mine != PierBumpersRide.SHY, "Q should give another car")
	ride._ridden = 31.0
	await press(&"leave")
	equal(ride.mine, -1, "the player's car after leaving")
	check(game.player.station == null, "still in the ride")
	check(ride.is_running(), "the round should go on without them")
	check(pier().has_ridden("bumpers"), "the card was not punched")
	check(game.player.global_position.distance_to(ride.to_global(Vector3(0, 0, 4.2))) < 0.3, "the player was moved")
	var best := ride.best
	var saved: Variant = ride.capture()
	ride.best = 0
	ride.restore(saved)
	equal(ride.best, best, "the best after loading")
	await run(ride, 100.0)
	check(not ride.is_running() and not ride.is_processing(), "the round never ended")


## Number 44 is much harder to hit than any other car, even for somebody who does nothing else.
func test_pier_bumpers_one_car_keeps_away() -> void:
	var shy := _hunted(true)
	var plain := _hunted(false)
	check(shy < plain * 0.75 and shy < 60, "it was hit %d times in three minutes, and another car %d" % [shy, plain])


func _hunted(is_shy: bool) -> int:
	seed(8)
	var rink := PierBumpersRink.new()
	rink.add(Vector2(0, 1.5), 0.0)
	rink.add(Vector2(1.2, -1.0), 0.5)
	if is_shy:
		rink.tune(rink.cars[1])
	var prey := PierBumpersDriver.new(0.0, is_shy)
	var hunter := PierBumpersDriver.new(1.0, false)
	var count: Array[int] = [0, -100] # Hits, and the step of the last one
	var now: Array[int] = [0]
	rink.bumped.connect(func(_a: int, b: int, _speed: float, _at: Vector2, by_a: bool, _by_b: bool) -> void:
		if b >= 0:
			count[0] += int(by_a and now[0] - count[1] > 21)
			count[1] = now[0])
	for i: int in 10800:
		now[0] = i
		hunter.mood = PierBumpersDriver.Mood.CHASE
		hunter._prey = 1
		hunter._think = 1.0
		hunter.drive(rink, 0, -1, STEP)
		prey.drive(rink, 1, 0 if is_shy else -1, STEP)
		rink.advance(STEP)
	return count[0]


func test_pier_bumpers_a_cup_spins() -> void:
	var tea := await enter("BumpersTea") as PierBumpersTea
	await _to(38)
	var out := Vector3(sin(PI / 4.0), 0, cos(PI / 4.0))
	await stand(tea, out * 4.9)
	await use(tea.seat, "the gate")
	check(tea.mine >= 0 and tea.is_running(), "nothing started")
	await run(tea, 7.0)
	equal(tea.speed, 1.0, "the table's speed")
	Input.action_press(&"right")
	await get_tree().process_frame
	await run(tea, 5.0)
	Input.action_release(&"right")
	var spun: float = tea.spins[tea.mine]
	check(spun < -2.0 and spun >= -PierBumpersTea.MOST_SPIN, "holding D should spin it clockwise: %f" % spun)
	var cup: Node3D = tea._cups[tea.mine]
	await get_tree().create_timer(0.6).timeout
	var eye := game.player.camera.global_position
	check(eye.distance_to(cup.to_global(PierBumpersTea.EYE)) < 0.2, "the player's eyes are not in the cup")
	await run(tea, 4.0)
	check(absf(tea.spins[tea.mine]) < absf(spun) * 0.4, "it should slow down again")
	await run(tea, 20.0)
	await press(&"leave") # Halfway
	check(game.player.station == null and tea.mine == -1, "still in the cup")
	check(tea.is_running(), "the ride should go on")
	check(pier().has_ridden("teacups"), "the card was not punched")
	await stand(tea, out * 4.9)
	check(game.player.is_on_floor(), "the player is not on their feet at the gate")
	await run(tea, 60.0)
	check(not tea.is_running() and not tea.is_processing(), "the ride never ended")
	await _tea_for_one()
	await _cake()


func _tea_for_one() -> void:
	var laid := game.floors.floor_root.get_node("Generated/Props/BumpersSetA") as PierBumpersTeaSet
	laid.cups[0].use(game.player)
	var hands := Hands.of(game.player)
	check(hands.item != null and hands.item.id == PierBumpersTeaSet.CUP_ID, "no cup in hand")
	equal(hands.item.verb, "", "an empty cup has nothing to sip")
	laid._pour.use(game.player)
	await wait_until(func() -> bool: return laid._pour.enabled, 5.0, "the tea")
	equal(hands.item.verb, "Sip", "a full cup")
	hands.item.on_use.call(game.player)
	equal(int(hands.item.data.sips), PierBumpersTeaSet.HOLDS - 1, "sips left")
	laid.cups[0].use(game.player)
	check(hands.item == null, "the cup did not go back")
	var saved: Variant = laid.capture()
	equal(saved[0], PierBumpersTeaSet.HOLDS - 1, "sips saved")
	laid.restore([0, 2])
	equal(laid.capture(), [0, 2] as Array[int], "sips after loading")
	var poured := game.floors.floor_root.get_node("Generated/Props/BumpersSetD") as PierBumpersTeaSet
	poured.cups[0].use(game.player)
	equal(hands.item.verb, "Sip", "the reserved cup")
	poured.cups[0].use(game.player)
	check(hands.item == null, "the reserved cup did not go back")


func _cake() -> void:
	var cake := game.floors.floor_root.get_node("Generated/Props/BumpersCake")
	cake.call(&"_toggle", game.player)
	await get_tree().create_timer(1.6).timeout
	check(bool(cake.get(&"is_open")), "the glass stayed on")
	var saved: Variant = cake.call(&"capture")
	cake.call(&"restore", {})
	check(not bool(cake.get(&"is_open")), "a fresh cake is covered")
	cake.call(&"restore", saved)
	check(bool(cake.get(&"is_open")), "forgot that the glass was off")
	await get_tree().create_timer(1.0).timeout # Lets the last sounds go.


func _to(level: int) -> void:
	await ride_to(level)


## Runs a ride for some seconds without waiting for them.
func run(ride: Node, seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		if ride.is_processing():
			ride._process(STEP)
	await get_tree().process_frame
	await get_tree().physics_frame
