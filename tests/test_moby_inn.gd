extends MobySuite
## The Spouter-Inn: the painting, the bar, the bench, skittles, the bed and Queequeg's things.


func _hold(seconds: float) -> void:
	Input.action_press(&"fire")
	await get_tree().create_timer(seconds).timeout
	Input.action_release(&"fire")
	await physics_frames(2)


func _start(prop: Node3D, at: Vector3) -> PropStation:
	var station := prop.get_node("Station") as PropStation
	await stand(prop, at)
	await use(station, station.prompt)
	await physics_frames(3)
	check(station.in_use(), "%s should start" % station.prompt)
	return station


func _leave(station: PropStation) -> void:
	station.leave()
	await get_tree().create_timer(0.8).timeout # The camera comes back.


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false) + prop.find_children("*", "StaticBody3D", true, false):
		if node is Interactable and (node as Interactable).prompt == prompt and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "nothing to '%s' on %s" % [prompt, prop.name])
	return null


func test_the_painting_is_worked_out() -> void:
	var painting := await enter("InnPainting", 2) as MobyInnPainting
	var shutter := await enter("InnShutter", 2)
	var station := await _start(painting, Vector3(0, 0, 1.6))
	# Wiping with the mouse and the button held.
	Input.action_press(&"fire")
	for i: int in 90:
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = Vector2(28 if i / 15 % 2 == 0 else -28, -4 if i < 45 else 6)
		motion.relative = motion.screen_relative
		station.pressed.emit(motion)
		await get_tree().process_frame
	Input.action_release(&"fire")
	check(painting.wiped() > 0.03, "wiping should clear the smoke, not %.3f" % painting.wiped())
	for y: int in range(-7, 8):
		for x: int in range(-12, 13):
			painting.rub(Vector2(x, y) * 0.1)
	await wait_until(func() -> bool: return painting.had >= 1, 6, "the Black Sea in a midnight gale")
	Input.action_press(&"right")
	await get_tree().create_timer(2.3).timeout
	Input.action_release(&"right")
	await wait_until(func() -> bool: return painting.had >= 3, 10, "the blasted heath")
	await get_tree().create_timer(4.0).timeout
	equal(painting.had, 3, "the winter scene needs the window")
	await _leave(station)
	await stand(shutter, Vector3(0, 0, 0.9))
	await use(_handle(shutter, "Open the little window"), "the little window")
	check(painting.is_window_open, "the window should light the painting")
	await _start(painting, Vector3(0, 0, 1.6))
	await wait_until(func() -> bool: return painting.had >= 5, 12, "the stream of Time")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return painting.is_known, 12, "the whale")
	Input.action_release(&"back")
	var state: Variant = JSON.parse_string(JSON.stringify(painting.capture()))
	painting.is_known = false
	painting.restore(state)
	check(painting.is_known and painting.wiped() > 0.4, "the painting should stay clean and known")


func test_a_drink_goes_on_the_slate() -> void:
	var bar := await enter("InnBar", 2) as MobyInnBar
	var station := await _start(bar, Vector3(-0.2, 0, 1.0))
	await _hold(2.4)
	check(bar.level > 0.2 and bar.level < 0.9, "it should be part full, not %.2f" % bar.level)
	var cost := bar.price()
	check(cost >= 1 and cost <= 5, "a mark costs a penny, not %d" % cost)
	await press(&"use_held")
	await wait_until(func() -> bool: return bar.drunk == 1, 6, "the drink")
	equal(int(ship().memory.get("inn_pence", 0)), cost, "the pence on the slate")
	await _hold(5.5)
	equal(bar.price(), 12, "the Cape Horn measure")
	await _leave(station)
	var desk := await enter("InnDesk", 2)
	check("You   %dd" % cost in String((desk.get("_slate") as Label3D).text), "the slate should show it")
	await stand(desk, Vector3(0, 0, 0.8))
	await use(_handle(desk, "Sign for a bed"), "the register")
	check(bool(desk.get("is_signed")), "the name should be in the register")


func test_the_bench_and_its_shavings() -> void:
	var bench := await enter("InnBench", 2)
	var station := await _start(bench, Vector3(0, 0, 0.95))
	for i: int in 8:
		Input.action_press(&"right")
		await get_tree().create_timer(0.95).timeout
		Input.action_release(&"right")
		Input.action_press(&"left")
		await get_tree().create_timer(0.7).timeout
		Input.action_release(&"left")
	check(bool(bench.get("has_hit_knot")), "the plane should meet the knot after %d strokes" % int(bench.get("strokes")))
	await _leave(station)
	await use(_handle(bench, "Gather the shavings"), "the shavings")
	check(Hands.has(self, "shavings"), "the shavings should be in hand")
	await _feed_the_fire()
	await stand(bench, Vector3(0, 0, 0.95))
	(bench.get_node("Bed") as Seat).use(game.player)
	await physics_frames(5)
	check((bench.get_node("Bed") as Seat).sitter != null, "it should be possible to lie on the bench")
	game.player.stand()


func _feed_the_fire() -> void:
	var hearth := await enter("InnHearth", 2)
	await stand(hearth, Vector3(0, 0, 1.2))
	var before := float(hearth.get("fuel"))
	await use(_handle(hearth, "Feed the fire"), "the fire")
	check(float(hearth.get("fuel")) > before and not Hands.has(self, "shavings"), "shavings should feed the fire")
	await use(_handle(hearth, "Take a log"), "the basket")
	await use(_handle(hearth, "Feed the fire"), "the fire")
	check(float(hearth.get("fuel")) > 0.97, "a log should feed it well")


# At real speed.
func test_skittles_can_be_won() -> void:
	var alley := await enter("InnSkittles", 2) as MobyInnSkittles
	await _start(alley, Vector3(0.9, 0, 0))
	await _hold(0.95)
	equal(alley.state, MobyInnSkittles.ROLL, "letting go should throw")
	await wait_until(func() -> bool: return alley.throws == 1, 9, "the first throw")
	check(alley.score > 0, "a straight ball should knock down pins")
	var first := alley.score
	for i: int in 2:
		alley.throw(0.8)
		await wait_until(func() -> bool: return alley.state == MobyInnSkittles.AIM, 9, "the next throw")
	equal(alley.throws, 0, "three throws make a game")
	check(int(ship().memory.get("inn_skittles", 0)) >= first, "the best score should be on the slate")
	equal(alley.standing(), 9, "the pins should stand again")


func test_a_night_in_the_bed() -> void:
	var bed := await enter("InnBed", 3) as MobyInnBed
	var hat := await enter("InnBedroomHat", 3)
	await stand(bed, Vector3(-1.6, 0, 1.0))
	(bed.get_node("Pillow1") as Seat).use(game.player)
	await physics_frames(5)
	await _use_from_bed(_handle(bed, "Close your eyes"))
	await wait_until(func() -> bool: return bed.nights == 1, 12, "the night")
	await wait_until(func() -> bool: return not bed.asleep, 8, "the morning")
	check(ship().has_logged("bed"), "the bed should be in the log")
	check(bed.is_held, "an arm should lie over the sleeper")
	check(bool(hat.get("is_out")), "the hat should have gone out")
	check(not game.player.frozen, "the player should be free again")
	await _use_from_bed(_handle(bed, "Say “Queequeg!”"))
	bed.restore(JSON.parse_string(JSON.stringify(bed.capture())))
	equal(bed.nights, 1, "the nights should be kept")
	game.player.stand()
	await stand_on(3, -9.6, 0.4)
	await wait_until(func() -> bool: return not bed.is_held, 5, "the arm lets go unseen")


## Like use(), from where a sleeper's eyes are.
func _use_from_bed(thing: Interactable) -> void:
	await get_tree().create_timer(0.8).timeout
	var way := (thing.global_position - game.player.camera.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()
	equal(game.player.target, thing, "pointing at '%s' from the bed" % thing.prompt)
	await press(&"interact")


func test_yojo_gets_his_offering() -> void:
	var chair := await enter("InnBedroomChair", 3)
	var shrine := await enter("InnBedroomFireplace", 3) as MobyInnYojo
	await stand(chair, Vector3(0, 0, -0.9))
	await use(_handle(chair, "Feel in the pocket"), "the pocket")
	check(Hands.has(self, "shavings"), "there should be shavings in the pocket")
	await stand(shrine, Vector3(0, 0, 1.2))
	await use(_handle(shrine, "Take away the painted board"), "the board")
	await get_tree().create_timer(1.3).timeout
	await use(_handle(shrine, "Look at the little figure"), "Yojo")
	await wait_until(func() -> bool: return shrine.offered == 1, 9, "the offering")
	check(not Hands.has(self, "shavings"), "the shavings should be burnt")


func test_queequegs_things() -> void:
	var book := await enter("InnBedroomBook", 3) as MobyInnBook
	var station := await _start(book, Vector3(0, 0, 0.8))
	book.counted = 46
	await _hold(1.4)
	check(book.counted == 50, "he stops at fifty, not %d" % book.counted)
	await _leave(station)
	var wallet := await enter("InnBedroomWallet", 3) as MobyInnWallet
	await stand(wallet, Vector3(0, 0, 0.8))
	await use(_handle(wallet, "Open the wallet"), "the wallet")
	check(wallet.is_out, "the silver should be out")
	var pipe := await enter("InnBedroomPipe", 3) as MobyInnPipe
	await stand(pipe, Vector3(0, 0, 0.9))
	await use(_handle(pipe, "Take up the pipe"), "the pipe")
	check(Hands.has(self, "tomahawk_pipe"), "the pipe should be in hand")
	await press(&"use_held")
	equal(pipe.told, 1, "a puff should bring back a piece of the story")
	check("Rokovoko" in Captions.showing(self), "it should begin with Rokovoko")
	Hands.of(game.player).discard()
	await physics_frames(3)
	_handle(pipe, "Take up the pipe")
	var glass := await enter("InnBedroomMirror", 3) as MobyInnShave
	await _start(glass, Vector3(0, 0, 0.8))
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return glass.is_lathered or glass.left() == 0, 2, "lather")
	await wait_until(func() -> bool: return glass.left() == 0, 6, "a smooth chin")
	Input.action_release(&"right")
	Input.action_release(&"fire")


func test_supper_and_the_mat() -> void:
	var table := await enter("InnSupper", 2) as MobyInnSupper
	await stand(table, Vector3(0, 0, 1.15))
	for i: int in 3:
		await use(_handle(table, "Take a dumpling"), "a dumpling")
	equal(table.eaten, 3, "three dumplings")
	var mat := await enter("InnBedroomMat", 3)
	await stand(mat, Vector3(0, 0, 1.0))
	await use(_handle(mat, "Try on the door mat"), "the mat")
	check(Hands.has(self, "door_mat"), "the mat should be on")
	await use(_handle(mat, "Hang up the door mat"), "the peg")
	check(not Hands.has(self, "door_mat"), "the mat should be back")
