extends TestSuite
## The Lapwing's boxing room and studio, on level 18.


func _enter(from: Vector3, yaw := 0.0) -> void:
	await start_game()
	await game.floors.load_floor(18)
	game.elevator.place_at(18)
	game.player.place(from + Vector3.UP * (Building.elevation(18) + 0.02), yaw, 0.0)
	await settle()


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.find_child(id, true, false) as Node3D
	check(found != null, "there is no " + id)
	return found


func _handle(of: Node3D, words: String) -> Interactable:
	for node: Node in of.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.contains(words):
			return node as Interactable
	check(false, "%s has nothing to %s" % [of.name, words])
	return null


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func test_climbs_in_and_leans_on_the_ropes() -> void:
	await _enter(Vector3(-5.5, 0, -7.6))
	var ropes := _prop("RingRopes")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z < -11.0, 12.0, "the climb into the ring")
	Input.action_release(&"forward")
	check(absf(game.player.global_position.y - Building.elevation(18) - 0.5) < 0.06, "the player is not on the canvas")
	game.player.yaw = PI / 2.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return ropes.call(&"bowed", 3) > 0.2, 8.0, "the ropes to give")
	await physics_frames(40)
	check(game.player.global_position.x > -7.1, "the player went through the ropes")
	Input.action_release(&"forward")


func test_punch_meter_and_combinations() -> void:
	await _enter(Vector3(-1.15, 0, -10.6))
	var bag := _prop("RingBagMeter") as GymRingBag
	var fists := GymRingFists.new()
	check(fists.strength(GymRingFists.BEST_AT) > fists.strength(0.1) and fists.strength(GymRingFists.BEST_AT) > fists.strength(1.4), "winding up does not matter")
	fists.free()
	(_handle(bag, "Hit") as PropStation).use(game.player)
	await _frames(3)
	bag._landed(0, 1.0)
	await _frames(20)
	check(bag.lean.y < -0.005, "the bag did not swing away")
	check(bag.last_pounds > 640.0, "nobody could beat the board: %s" % bag.last_pounds)
	check(GymClub.best("bag_punch") > 640.0, "the punch was not handed in")
	game.player.station.leave()
	var heavy := _prop("RingBagHeavy") as GymRingBag
	(_handle(heavy, "hit") as PropStation).use(game.player)
	heavy._start_calling()
	heavy._combo = [0, 0, 1]
	heavy._wait = 5.0
	for hand: int in [0, 0, 1]:
		heavy._check(hand)
	equal(heavy.right, 1, "combinations right")
	game.player.station.leave()


func test_speed_bag_in_time() -> void:
	await _enter(Vector3(-3.5, 0, -6.6))
	var bag := _prop("RingSpeedBag") as GymRingSpeedBag
	bag.set_process(false)
	check(bag.punch(), "the first punch")
	for i: int in 200:
		if not bag.going:
			break
		var wait := bag._beat
		while wait > 0.0:
			bag._process(minf(wait, 0.02))
			wait -= 0.02
		if bag.going:
			bag.punch()
	check(bag.count > 88 and bag.count < 125, "a perfect half minute gives %d" % bag.count)
	check(GymClub.best("speed_bag") == bag.count, "the count was not handed in")
	bag.punch()
	bag._process(0.05)
	check(not bag.punch(), "hitting too early counts")


func test_gerald() -> void:
	await _enter(Vector3(-5.5, 0, -7.6))
	var gerald := _prop("RingGerald") as GymRingGerald
	(_handle(gerald, "Spar") as PropStation).use(game.player)
	gerald.swing(0)
	await wait_until(func() -> bool: return gerald.doing == GymRingGerald.RECOVERING, 6.0, "the swing")
	equal(gerald.taken, 1, "punches taken standing still")
	Input.action_press(&"right")
	gerald.swing(0)
	await wait_until(func() -> bool: return gerald.doing == GymRingGerald.RECOVERING, 6.0, "the second swing")
	Input.action_release(&"right")
	equal(gerald.taken, 1, "punches taken after leaning away")
	gerald.hit(0, 1.0)
	check(gerald.given == 1, "the punch did not count")
	game.player.station.leave()
	# He faces whichever door was left by.
	game.player.place(Vector3(0.1, Building.elevation(18) + 0.02, -7.4), 0.0)
	gerald._mind_the_door()
	game.player.place(Vector3(4.0, Building.elevation(18) + 0.02, 6.0), 0.0)
	await _frames(4)
	for i: int in 14:
		gerald._mind_the_door()
	var way := gerald._turn.global_basis.z
	check(way.x > 0.5 and way.z > 0.3, "he faces %s, not the door" % way)


func test_rope_and_hoop() -> void:
	await _enter(Vector3(-1.2, 0, -7.0))
	var rope := _prop("RingSkippingRope") as GymRingRope
	(_handle(rope, "Skip") as PropStation).use(game.player)
	rope.set_process(false)
	rope.jump()
	for i: int in 300:
		if ceilf(rope._turn) - rope._turn < 0.2:
			rope.jump()
		rope._process(0.02)
	check(rope.jumps > 6, "only %d jumps" % rope.jumps)
	var had := rope.jumps
	for i: int in 60:
		rope._process(0.02)
	check(rope.jumps == 0 and rope.best >= had, "the rope never tripped anyone")
	game.player.station.leave()
	var hoops := _prop("RingHoops")
	(_handle(hoops, "hoop") as PropStation).use(game.player)
	hoops.set_process(false)
	for i: int in 500:
		var side := 1 if cos(float(hoops.get(&"_phase"))) > 0.0 else 0
		hoops.call(&"sway", side)
		hoops.call(&"_process", 0.02)
	check(int(hoops.get(&"turns")) > 8, "the hoop fell after %d turns" % hoops.get(&"turns"))


func test_mats_and_lights() -> void:
	await _enter(Vector3(2.6, 0, -9.6))
	var mat := _prop("RingMat1") as GymRingMat
	check(not mat.out and not (mat.get_node("Station") as PropStation).enabled, "the mat should be rolled up")
	mat.unroll()
	(mat.get_node("Station") as PropStation).use(game.player)
	await _frames(3)
	var pick := InputEventKey.new()
	pick.physical_keycode = KEY_1
	pick.pressed = true
	mat._pressed(pick)
	equal(mat.line, 0, "the first line of the class")
	for i: int in 14: # The whole tape.
		mat._voice.line = ""
		mat._teach(20.0)
	equal(mat.line, -1, "the class is over")
	for lesson: Array[Array] in [GymRingMat.BREATHING, GymRingMat.STRETCHING]:
		for step: Array in lesson:
			check(not Voice.text_of("gym_ring/" + step[0]).is_empty(), "no line " + step[0])
			check(GymRingMat.POSES.has(step[1]), "no pose " + step[1])
	game.player.station.leave()
	var lights := GymRingLights.of(mat)
	var dimmer := _prop("RingDimmer")
	_handle(dimmer, "Lights").use(game.player)
	equal(lights.level, 1.0, "one step brighter")
	_handle(dimmer, "Sunrise").use(game.player)
	lights._process(0.1)
	check(lights.rising, "no sunrise")
	for i: int in 95:
		lights._process(1.0)
	check(not lights.rising and lights._lamps[0].light_energy > 1.4, "morning never came")


func test_balls_roll_and_differ_in_the_mirror() -> void:
	await _enter(Vector3(5.2, 0, -8.95), -PI / 2.0)
	var ball := _prop("RingBallSky") as GymRingBall
	var from := ball.body.global_position
	await _frames(3)
	check(ball._twin.global_position.distance_to(from) > 0.2, "the mirror tells the truth")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return ball.body.global_position.distance_to(from) > 0.4, 8.0, "the ball to roll")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return ball.body.sleeping, 40.0, "the ball to come to rest")
	check(ball.body.global_position.y > Building.elevation(18), "the ball fell through the floor")
	(_handle(ball, "Sit") as PropStation).use(game.player)
	await _frames(10)
	check(game.player.station != null, "nobody can sit on it")
	game.player.station.leave()
	var medicine := _prop("RingMedicineBall") as GymRingBall
	_handle(medicine, "Pick").use(game.player)
	check(Hands.has(ball, GymRingBall.HELD) and not medicine.body.visible, "the medicine ball stayed where it was")
	Hands.of(game.player).item.on_use.call(game.player)
	await physics_frames(5)
	check(medicine.body.visible and medicine.body.linear_velocity.length() > 1.0, "it was not thrown")


func test_everything_answers() -> void:
	await _enter(Vector3(4.2, 0, -6.6))
	for node: Node in game.floors.floor_root.find_children("Ring*", "", true, false):
		if not node.get_parent().name == &"Props":
			continue
		for found: Node in node.find_children("*", "Area3D", true, false):
			var thing := found as Interactable
			if thing == null or not thing.enabled:
				continue
			check(not thing.prompt.is_empty(), "%s has no prompt" % node.name)
			thing.use(game.player)
			await _frames(2)
			if game.player.station != null:
				await _frames(4)
				game.player.station.leave()
			if game.player.seat != null:
				game.player.stand()
	await _frames(5)
	var held := Hands.of(game.player).item
	check(held != null, "nothing could be taken")


func test_the_box_step() -> void:
	await _enter(Vector3(4.2, 0, -9.0))
	var steps := _prop("RingSteps") as GymRingSteps
	for i: int in 6:
		steps.next = i
		var at: Vector2 = GymRingSteps.STEPS[i][0]
		var spot := steps.to_global(Vector3(at.x, 0.02, at.y))
		game.player.place(spot)
		steps.set_process(true)
		await wait_until(func() -> bool: return steps.next != i, 3.0, "foot %d" % (i + 1))
	equal(steps.boxes, 1, "boxes danced")
