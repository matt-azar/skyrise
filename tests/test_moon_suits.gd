extends MoonSuite
## The moon base's suit room, airlock, porch, helmet and works.


func _handle(prop: Node3D, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, prompt])
	return null


## The prop, with the player as fresh from the elevator. The tests of other rooms share this game.
func _start(prop: String) -> Node3D:
	var found := await enter(prop)
	if game.player.station != null:
		game.player.station.leave()
	if game.player.seat != null:
		game.player.stand()
	Hands.of(game.player).discard()
	base().set_suited(false)
	var board := get_tree().get_first_node_in_group(&"moon_suits_board") as MoonSuitsBoard
	board.restore({"breakers": [true, true, true, true, true, true]})
	await physics_frames(30)
	return found


func test_moon_suits_ivys_suit_goes_out_and_comes_back() -> void:
	var rack := await _start("SuitsRack") as MoonSuitsRack
	var helmet := await enter("SuitsHelmet") as MoonSuitsHelmet
	await stand_on(4.2, 6.0)
	check(rack._suit.visible, "no suit on the seventh hook")
	await stand_on(0, 8.75)
	base().set_suited(true)
	await physics_frames(2)
	check(not rack._suit.visible, "the suit is on its hook and on the visitor")
	check(helmet._glass.visible, "no helmet")
	base().set_suited(false)
	await wait_until(func() -> bool: return not helmet._glass.visible, 3.0, "the helmet to come off")
	check(rack._suit.visible, "the suit did not come back")


func test_moon_suits_airlock_waits_for_who_stands_in_it() -> void:
	var lock := await _start("Airlock") as MoonAirlock
	lock.set_side(1)
	await stand_on(0, 10.34)
	lock.cycle()
	await physics_frames(200)
	check(lock.is_busy and lock._leaves[1].position.x > 1.2, "the hatch shut on somebody")
	await stand_on(0, 12.0) # Outside, and still in the suit when it shuts
	base().set_suited(true)
	await wait_until(func() -> bool: return not lock.is_busy, 12.0, "the airlock")
	check(base().suited, "lost the suit outside")
	await stand_on(0.95, 11.5)
	await use(_handle(lock, "Open the airlock") if lock.side == 1 else lock.find_children("*", "Interactable", true, false)[-1] as Interactable, "the button outside")
	await wait_until(func() -> bool: return not lock.is_busy, 12.0, "the airlock")
	equal(lock.side, 1, "the hatch open for whoever is outside")


func test_moon_suits_porch_ramp_goes_both_ways() -> void:
	var lock := await _start("Airlock") as MoonAirlock
	lock.set_side(1)
	base().set_suited(true)
	await stand_on(0, 9.6)
	game.player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z - MoonBase.middle.z > 15.5, 12.0, "walking down")
	Input.action_release(&"forward")
	await physics_frames(60)
	var low := game.player.global_position.y - MoonBase.middle.y
	check(low < -0.3, "still %.2f m up" % low)
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z - MoonBase.middle.z < 9.8, 12.0, "walking up")
	Input.action_release(&"forward")
	check(absf(game.player.global_position.y - MoonBase.middle.y) < 0.15, "not in the airlock")


func test_moon_suits_helmet_lamp_and_shadow() -> void:
	var helmet := await _start("SuitsHelmet") as MoonSuitsHelmet
	await stand_outside(0, 24)
	await physics_frames(10)
	check(helmet._figure.visible, "no shadow outside")
	await press(MoonSuitsHelmet.LAMP)
	check(helmet.is_lamp_on and helmet._light.visible, "no light")
	await stand_on(0, 4)
	await wait_until(func() -> bool: return not helmet.is_lamp_on, 2.0, "the lamp to go out indoors")
	check(not helmet._figure.visible, "a shadow indoors")
	base().set_suited(false)
	helmet.restore({"knows_lamp": true})
	equal(helmet.capture(), {"knows_lamp": true}, "what is remembered")


func test_moon_suits_lockers_open_and_remember() -> void:
	var lockers := await _start("SuitsLockers")
	await stand_on(-4.7, 3.0)
	await use(_handle(lockers, "Open the locker"), "a locker")
	await physics_frames(40)
	equal(lockers.capture() as Array, [true, false, true, false], "which lockers are open")
	lockers.restore([false, false, true, false])
	check(not (lockers._clothes[0] as Node3D).visible, "clothes are drawn behind a shut door")


func test_moon_suits_scale_and_dust() -> void:
	var scale := await _start("SuitsScale") as MoonSuitsScale
	await stand_on(-5.5, 6.15)
	await wait_until(func() -> bool: return absf(scale.pounds - Player.POUNDS) < 3.0, 6.0, "the weight on the Earth")
	await stand_on(0, 4)
	await wait_until(func() -> bool: return scale.pounds < 0.5, 6.0, "the scale to come back")
	var dust := await enter("SuitsDust") as MoonSuitsDust
	dust.restore({"dust": 1.0, "brushed": 2.0})
	await stand_on(2.4, 5.6)
	for i: int in 3:
		await use(_handle(dust, "Brush off the dust"), "the brush")
		await physics_frames(60)
	equal(dust.dust, 0.0, "dust left")
	equal((dust.capture() as Dictionary).brushed, 3, "times brushed")


func test_moon_suits_bags_can_score() -> void:
	var toss := await _start("SuitsToss") as MoonSuitsToss
	toss.restore(0.0)
	await stand_on(-3.75, 2.5)
	await use(toss._post, "the bags")
	var scored: Dictionary[int, bool] = {}
	for i: int in 5: # A hand that has worked it out
		var hole: Array = MoonSuitsToss.HOLES[i % 3]
		var goal := toss._on_board(hole[0], hole[1])
		var found := Vector2.ZERO
		var strong := 0.6
		var off := INF
		for k: int in 60:
			var aim := Vector2(-atan2(goal.x - MoonSuitsToss.HAND.x, goal.z - MoonSuitsToss.HAND.z), 0.3)
			var speed := MoonSuitsToss.throw_speed(aim, k / 60.0)
			var t := (goal.z - MoonSuitsToss.HAND.z) / speed.z
			var y := MoonSuitsToss.HAND.y + speed.y * t - 0.5 * MoonBase.GRAVITY * t * t
			if absf(y - goal.y) < off:
				off = absf(y - goal.y)
				found = aim
				strong = k / 60.0
		var had := toss.score
		toss.toss(found, strong)
		await wait_until(func() -> bool: return toss._flying < 0, 12.0, "the bag to land")
		if toss.score > had:
			scored[i % 3] = true
	check(scored.size() == 3, "only these holes can be hit: %s" % [scored.keys()])
	check(toss.best >= 85, "best is %d" % toss.best)
	toss._post.leave()
	equal(toss.capture(), toss.best, "remembered")


func test_moon_suits_power_goes_and_comes_back() -> void:
	var board := await _start("SuitsWorksBoard") as MoonSuitsBoard
	var cell := await enter("SuitsWorksCell") as MoonSuitsCell
	var pump := await enter("SuitsWorksPump") as MoonSuitsPump
	var heard: Array[bool] = []
	base().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"power":
			heard.append(about.on))
	await stand_on(10.4, -9.0)
	await use(_handle(board, "Open the main switch"), "the main switch")
	check(not board.is_on() and board.next_step() == 1, "still on")
	board.throw_main(true)
	board.throw_breaker(0, true)
	check(not board.main and not board.breakers[0], "power out of nothing")
	await stand_on(10.4, -3.1)
	await use(_handle(cell, "Start the fuel cell"), "the button, too early")
	check(not board.cell, "it runs on nothing")
	await stand_on(10.4, -4.3)
	await use(_handle(cell, "Open the oxygen"), "the oxygen")
	await use(_handle(cell, "Open the hydrogen"), "the hydrogen")
	equal(board.next_step(), 2, "after the valves")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(board.capture()))
	await stand_on(10.6, -2.3)
	for i: int in 5:
		await use(_handle(pump, "Pump"), "the pump")
		await wait_until(func() -> bool: return not pump._busy, 3.0, "a stroke")
	equal(board.next_step(), 3, "after the pump")
	await stand_on(10.4, -3.1)
	await use(_handle(cell, "Start the fuel cell"), "the button")
	equal(board.next_step(), 4, "after the start")
	await stand_on(10.4, -9.0)
	await use(_handle(board, "Close the main switch"), "the main switch")
	await stand_on(10.3, -8.1)
	for i: int in 6:
		await use(_handle(board, "Switch the %s breaker" % MoonSuitsBoard.NAMES[i].to_lower()), MoonSuitsBoard.NAMES[i])
	check(board.is_on() and board.next_step() == 0, "not all back")
	equal(heard, [false, true] as Array[bool], "news of the power")
	board.restore(kept)
	equal(board.next_step(), 2, "after coming back to it")
	board.restore({})


func test_moon_suits_music_box_and_air_and_water() -> void:
	var bench := await _start("SuitsWorksBench") as MoonSuitsBench
	bench.restore({"pins": [-1.0, -1.0, -1.0, -1.0]})
	await stand_on(8.6, -9.6)
	await use(bench._station, "the music box")
	equal(bench.train(), 1, "wheels turning with no wheels")
	for pin: int in 4:
		for i: int in 5:
			bench.try_wheel(pin, 1)
			if bench.train() >= pin + 2:
				break
	equal(bench.train(), 6, "wheels turning")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bench.capture()))
	await physics_frames(5)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bench.is_mended, 6.0, "the music")
	Input.action_release(&"fire")
	bench._station.leave()
	await physics_frames(60)
	bench.restore({})
	bench.restore(saved)
	equal(bench.train(), 6, "wheels after a save")
	var scrubber := await enter("SuitsWorksScrubber") as MoonSuitsScrubber
	scrubber.restore(["spent", "fresh"])
	await stand_on(7.7, -6.0)
	await use(_handle(scrubber, "Pull the spent cartridge"), "the spent one")
	await wait_until(func() -> bool: return scrubber._bin.enabled, 2.0, "the bin")
	await use(scrubber._bin, "the bin")
	await use(scrubber._rack, "the new ones")
	await use(scrubber._handles[0], "the slot")
	equal(scrubber.capture(), ["fresh", "fresh"] as Array[String], "cartridges")
	var water := await enter("SuitsWorksWater") as MoonSuitsWater
	await stand_on(7.2, -4.7)
	await use(_handle(water, "Take a cup"), "a cup")
	await use(water._tap, "the tap")
	await wait_until(func() -> bool: return not water.running, 3.0, "the cup to fill")
	var cup := Hands.carried(water)
	check(cup != null and cup.verb == "Drink", "nothing to drink")
	cup.on_use.call(game.player)
	equal(cup.data.water, 0.0, "water left")
	Hands.of(game.player).discard()
