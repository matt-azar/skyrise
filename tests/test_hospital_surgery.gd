extends TestSuite
## The operating room of Hale Memorial: Mr. Pemberton, the lamp, scrubbing in, and the
## teaching record.


func _enter() -> void:
	await start_on(39)
	await _stand(Vector3(-1.5, 0, -7.2))


func _thing(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + ("surgery_" + id).to_pascal_case()) as Prop


func _stand(at: Vector3, yaw := 0.0) -> void:
	if game.player.station != null:
		game.player.station.leave()
	game.player.place(game.floors.floor_root.global_position + at + Vector3(0, 0.02, 0), yaw, 0.0)
	await settle()


func _find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var found := node as Interactable
		if found.prompt.begins_with(prompt) and found.enabled and found.collision_layer != 0:
			return found
	check(false, "nothing says '%s' on %s" % [prompt, prop.name])
	return null


func _use(prop: Node, prompt: String) -> void:
	var found := _find(prop, prompt)
	if found != null:
		found.use(game.player)
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _patient() -> HospitalSurgeryPemberton:
	return _thing("pemberton") as HospitalSurgeryPemberton


func _again(prop: Prop) -> void:
	prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))


func test_hospital_surgery_reach() -> void:
	await _enter()
	for spot: Array in [
		[Vector3(-2.3, 0, -6.3), "scrub", "Scrub in"], [Vector3(-3.1, 0, -6.4), "scrub", "Turn on the tap"], [Vector3(-1.9, 0, -6.4), "scrub", "Turn the sand"],
		[Vector3(0.7, 0, -6.5), "gowns", "Put on the gown"], [Vector3(0.0, 0, -6.5), "gowns", "Put on the cap"], [Vector3(0.0, 0, -6.5), "gowns", "Put on the rubber"],
		[Vector3(-5.2, 0, -7.8), "sterilizer", "Open the ster"], [Vector3(-5.2, 0, -7.8), "sterilizer", "Let the steam"], [Vector3(-4.4, 0, -7.6), "lost", "Look through A TO F"], [Vector3(-4.4, 0, -7.6), "lost", "Open the small"],
		[Vector3(-0.8, 0, -8.0), "stretcher", "Push"], [Vector3(-2.35, 0, -10.0), "screen", "Switch the operating"], [Vector3(-2.6, 0, -10.0), "screen", "Call Dr"],
		[Vector3(-2.5, 0, -12.3), "pemberton", "Clear the throat"], [Vector3(-2.5, 0, -12.1), "pemberton", "Repair"], [Vector3(-2.5, 0, -12.1), "pemberton", "Pace"], [Vector3(-2.5, 0, -12.0), "pemberton", "Clear the stomach"],
		[Vector3(-2.5, 0, -11.9), "pemberton", "Stitch the seam"], [Vector3(-4.2, 0, -11.3), "pemberton", "Clear the knee"], [Vector3(-2.5, 0, -11.9), "pemberton", "Reset the"],
		[Vector3(-2.3, 0, -12.2), "lamp", "Take the lamp"], [Vector3(-0.5, 0, -12.0), "table", "Lie down"], [Vector3(0.3, 0, -10.4), "table", "Crank"], [Vector3(1.3, 0, -11.6), "table", "Tip"],
		[Vector3(-1.5, 0, -12.7), "gas", "Turn the oxygen"], [Vector3(-1.2, 0, -12.7), "gas", "Count backward"], [Vector3(-1.8, 0, -12.7), "gas", "Squeeze"],
		[Vector3(2.6, 0, -11.7), "tray", "Hand Dr"], [Vector3(2.6, 0, -12.2), "tray", "Play the"], [Vector3(2.7, 0, -13.5), "clocks", "Start operation"], [Vector3(2.7, 0, -13.5), "clocks", "Set sterilizer"],
		[Vector3(2.7, 0, -9.9), "swabs", "Hang"], [Vector3(2.7, 0, -9.7), "swabs", "Take a clean"], [Vector3(-5.7, 0, -9.9), "viewer", "Read the film"], [Vector3(-5.7, 0, -9.9), "viewer", "Switch the light"],
		[Vector3(-5.6, 0, -11.3), "cabinet_a", "Open"], [Vector3(-0.75, 0, -10.2), "bucket", "Kick"],
	]:
		await _stand(spot[0])
		var seen := false
		for node: Node in _thing(spot[1]).find_children("*", "Interactable", true, false):
			var thing := node as Interactable
			if not thing.enabled or thing.collision_layer == 0 or not thing.prompt.begins_with(spot[2]):
				continue
			var at := thing.global_position
			if thing is Seat:
				at += Vector3(0, 0.7, 0.5)
			await look_at_point(at)
			if game.player.target == thing:
				seen = true
				break
		check(seen, "cannot point at '%s' on %s, but at %s" % [spot[2], spot[1], game.player.target.prompt if game.player.target != null else "nothing"])


func test_hospital_surgery_frog_comes_out_by_hand() -> void:
	await _enter()
	await _stand(Vector3(-2.5, 0, -12.2))
	var patient := _patient()
	var place := patient.get_node(^"Throat") as PropStation
	await use(place, "the throat")
	equal(patient.active, "throat", "the operation under way")
	var work := patient.op("throat") as HospitalSurgeryOpLift
	work.move(Vector2(0, 0.03)) # Straight into the brass.
	check(work.touches == 1, "the rim did not ring")
	await _wait(0.6)
	for i: int in 260: # In along the middle.
		work.move(work.middle(minf(i / 240.0, 0.99)) - work.hand)
	work.press()
	equal(work.carried, 0, "what the forceps hold")
	for i: int in 260:
		work.move(work.middle(maxf(0.99 - i / 240.0, 0.0)) - work.hand)
	await wait_until(func() -> bool: return patient.done.has("throat"), 3.0, "the frog to come out")
	equal(work.touches, 1, "bells rung")
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "stepping back")
	_find(patient, "Wind the frog")
	_again(patient)
	check(patient.done.has("throat"), "forgot the frog")


func test_hospital_surgery_all_operations() -> void:
	await _enter()
	await _stand(Vector3(-2.5, 0, -12.2))
	var patient := _patient()
	# The heart: the wrong wheel, the right one, then the regulator.
	(patient.get_node(^"Heart") as PropStation).use(game.player)
	var heart := patient.op("heart") as HospitalSurgeryOpHeart
	for wheel: int in [0, 1]:
		heart.move((HospitalSurgeryOpHeart.LOOSE[wheel][2] as Vector2) - heart.hand)
		heart.press()
		equal(heart.carried, wheel, "the wheel in the tweezers")
		heart.move(HospitalSurgeryOpHeart.POST - heart.hand)
		heart.let_go()
		equal(heart.phase, wheel, "the heart's phase after a wheel")
	heart.move(Vector2((heart.target - heart.setting) / 9.0, 0))
	await wait_until(func() -> bool: return patient.done.has("heart"), 12.0, "an even heart")
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "stepping back from the heart")
	# The lungs: breathe with the lamp.
	(patient.get_node(^"Lungs") as PropStation).use(game.player)
	var lungs := patient.op("lungs") as HospitalSurgeryOpLungs
	await wait_until(func() -> bool:
		var up := lungs.wanted() > lungs.breath
		if up != lungs.holding:
			if up:
				lungs.press()
			else:
				lungs.let_go()
		return patient.done.has("lungs"), 60.0, "five good breaths")
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "stepping back from the lungs")
	# The stomach: lifted out at once here, then the cord.
	(patient.get_node(^"Stomach") as PropStation).use(game.player)
	var bag := patient.op("stomach") as HospitalSurgeryOpStomach
	bag.out.assign(["spoon", "butterfly"])
	bag._finish()
	check(bag.tying and not bag.is_done, "the bag was not opened for tying")
	for i: int in HospitalSurgeryOpStomach.EYELETS:
		bag.move(bag._eyelet(i) - bag.hand)
	equal(bag.threaded, 8, "eyelets threaded")
	await wait_until(func() -> bool:
		bag.move(Vector2(0, -0.001))
		return patient.done.has("stomach"), 20.0, "the bag to close")
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "stepping back from the stomach")
	# The seam.
	(patient.get_node(^"Close") as PropStation).use(game.player)
	var seam := patient.op("close") as HospitalSurgeryOpStitch
	for i: int in HospitalSurgeryOpStitch.NEEDED:
		seam.move(seam._mark(i, -1.0) - seam._tip())
		seam.press()
		seam.move(seam._mark(i, 1.0) - seam._tip())
		seam.let_go()
	check(patient.done.has("close"), "four stitches did not close him")
	check(String(patient.done["close"]).contains("neat"), "even stitches should be neat")
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "stepping back from the seam")
	for id: String in ["throat", "knee"]:
		(patient.get_node(NodePath(id.capitalize())) as PropStation).use(game.player)
		patient.op(id).solve()
		await wait_until(func() -> bool: return game.player.station == null, 5.0, "stepping back from the " + id)
	check(patient.is_well(), "six operations did not make him well")
	var remarks := Hospital.of(patient).remarks()
	check(remarks.any(func(line: Array) -> bool: return String(line[1]).contains("six practice")), "nothing on the chart")
	# The key opens the last drawer, and he can be wound back.
	await _use(patient, "Take the small key")
	var lost := _thing("lost") as HospitalSurgeryLost
	await _use(lost, "Open the small drawer")
	check(lost.opened, "the key does not fit")
	check(Hands.of(game.player).item == null, "the key is still in hand")
	game.player.station.leave()
	_again(patient)
	_again(lost)
	check(patient.is_well() and lost.opened, "forgot the work")
	await _use(patient, "Reset the")
	equal(patient.done.size(), 0, "operations done after winding him back")


func test_hospital_surgery_scrubbing_in() -> void:
	await _enter()
	var sink := _thing("scrub") as HospitalSurgeryScrub
	var screen := _thing("screen") as HospitalSurgeryScreen
	check(not screen.is_quiet(), "QUIET is lit before anybody washed")
	await _stand(Vector3(-2.3, 0, -6.3), PI)
	(sink.get_node(^"Station") as PropStation).use(game.player)
	Input.action_press(&"fire")
	await press(&"fire")
	sink._held = true
	await wait_until(func() -> bool: return sink.step == 1, 4.0, "wet hands")
	Input.action_release(&"fire")
	await press(&"fire")
	equal(sink.step, 2, "the step after soap")
	sink.scrub(1.0)
	sink._held = true
	await wait_until(func() -> bool: return sink.step == 4, 5.0, "rinsing")
	await wait_until(func() -> bool: return game.player.station == null, 4.0, "stepping back from the sink")
	var gowns := _thing("gowns")
	for what: String in ["Put on the gown", "Put on the cap", "Put on the rubber gloves"]:
		await _use(gowns, what)
	await wait_until(func() -> bool: return screen.is_quiet(), 3.0, "the QUIET light")
	equal(screen.readiness(), 4, "how ready")
	await _stand(Vector3(-1.5, 0, -10.2))
	await wait_until(func() -> bool: return (_thing("clocks") as HospitalSurgeryClocks).is_running(0), 3.0, "the clock to start")


func test_hospital_surgery_tray() -> void:
	await _enter()
	await _stand(Vector3(2.6, 0, -11.6), -PI / 2)
	var tray := _thing("tray") as HospitalSurgeryTray
	await use(tray.get_node(^"Station") as PropStation, "the instruments")
	for i: int in HospitalSurgeryTray.ASKS:
		await wait_until(func() -> bool: return not tray.wanted.is_empty(), 12.0, "request %d" % (i + 1))
		var asked := tray.wanted
		tray.hand_over(asked if i != 7 else ("mallet" if asked != "mallet" else "mirror"))
		if i == 7: # By now the cards are turned over.
			var card := HospitalSurgeryTray.IDS.find(asked)
			check(tray._cards[card].visible and not tray._cards[(card + 1) % 8].visible, "the right one is not pointed out")
	await wait_until(func() -> bool: return not tray.is_playing, 8.0, "the end of the record")
	equal(tray.right, HospitalSurgeryTray.ASKS - 1, "handed over rightly")
	equal(tray.best, tray.right, "the best score")
	await press(&"fire")
	check(tray.is_playing and tray.right == 0, "Space does not start it again")
	tray.is_playing = false
	tray._finish()
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "stepping back")
	_again(tray)
	equal(tray.best, HospitalSurgeryTray.ASKS - 1, "the best score later")


func test_hospital_surgery_counting_and_lying_down() -> void:
	await _enter()
	await _stand(Vector3(-1.3, 0, -12.6))
	var table := _thing("table") as HospitalSurgeryTable
	var gas := _thing("gas") as HospitalSurgeryGas
	await _use(gas, "Count backward")
	await wait_until(func() -> bool: return game.player.seat == table.seat, 20.0, "waking up on the table")
	await wait_until(func() -> bool: return not gas.is_counting, 8.0, "waking up")
	check((table.capture() as Dictionary).blanket, "no blanket")
	var lamp := _thing("lamp") as HospitalSurgeryLamp
	await wait_until(func() -> bool: return lamp.is_over(table.global_position), 6.0, "the lamp to come over")
	game.player.stand()
	table.crank()
	await _wait(1.2)
	_again(table)
	check(table.height > 0.3, "forgot how high the table is")
	lamp.swing_over()
	await wait_until(func() -> bool: return lamp.is_over(_patient().global_position), 6.0, "the lamp to go back")
	_again(lamp)
	check(lamp.is_over(_patient().global_position), "forgot where the lamp was")
	# Walking away ends the counting.
	await _use(gas, "Count backward")
	await _stand(Vector3(-1.5, 0, -6.8))
	await wait_until(func() -> bool: return not gas.is_counting, 8.0, "counting to end by itself")
	check(game.player.seat == null, "was laid down after walking away")


func test_hospital_surgery_other_things() -> void:
	await _enter()
	var steam := _thing("sterilizer") as HospitalSurgerySterilizer
	await _stand(Vector3(-5.2, 0, -7.8))
	await _use(steam, "Open the sterilizer")
	check(not steam.is_open, "opened under pressure")
	await _use(steam, "Let the steam out")
	await wait_until(func() -> bool: return steam.pressure < 0.1, 6.0, "the steam to go")
	await _use(steam, "Open the sterilizer")
	check(steam.is_open, "will not open")
	_again(steam)
	check(steam.is_open, "forgot it was open")
	var swabs := _thing("swabs") as HospitalSurgerySwabs
	await _use(swabs, "Take a clean swab")
	await _use(swabs, "Hang the swab up")
	equal([swabs.out, swabs.back], [1, 1], "the swab count")
	_again(swabs)
	equal(swabs.back, 1, "swabs back later")
	var cabinet := _thing("cabinet_b") as HospitalSurgeryCabinet
	await _use(cabinet, "Open the cabinet")
	await _use(cabinet, "Kidney dish")
	check(Captions.showing(cabinet).contains("dressings"), "the kidney dish has nothing to say")
	var viewer := _thing("viewer") as HospitalSurgeryViewer
	Hands.of(game.player).take(HospitalThings.make("hospital_film:quill"))
	await _use(viewer, "Clip up")
	equal(viewer.film, "quill", "the film on the box")
	_again(viewer)
	await get_tree().process_frame
	await _use(viewer, "Take the film")
	check(Hands.has(viewer, "hospital_film"), "the film did not come back")
	Hands.of(game.player).discard()
	var stretcher := _thing("stretcher") as HospitalSurgeryStretcher
	var from := stretcher.position.x
	await _stand(Vector3(-0.8, 0, -7.6))
	stretcher.push(game.player)
	await _wait(2.2)
	check(stretcher.position.x > from + 1.0, "the stretcher did not roll")
	for id: String in ["gas", "clocks", "scrub", "cabinet_a", "stretcher", "butterfly"]:
		_again(_thing(id))
	# The butterfly moves only unwatched, once it has been noticed.
	var butterfly := _thing("butterfly") as HospitalSurgeryButterfly
	butterfly.appear()
	await _stand(Vector3(-1.9, 0, -11.2))
	await look_at_point(butterfly.to_global(HospitalSurgeryButterfly.SPOTS[0][0] - HospitalSurgeryButterfly.HOME))
	await _wait(5.0)
	equal(butterfly.spot, 0, "the butterfly's place while watched")
	await _stand(Vector3(-1.5, 0, -9.6), PI)
	await wait_until(func() -> bool: return butterfly.spot > 0, 8.0, "the butterfly to move")
