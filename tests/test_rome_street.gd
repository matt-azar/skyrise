extends RomeSuite
## The street: the cobbler, the cookshop, the baker, the poet Cinna, and the smaller things between.


## Puts the player on their feet, once the camera has come back from whatever they were doing.
func stand(prop: Node3D, at: Vector3) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	await super(prop, at)


func _held() -> Held:
	return Hands.of(game.player).item


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


## Starts a prop's station through the keyboard, standing at `at` from the prop.
func _start(prop: Node3D, at: Vector3) -> PropStation:
	await stand(prop, at)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, String(prop.name))
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.0, "the station to be ready")
	return station


func test_rome_street_cobbler_mends_a_pair() -> void:
	var bench := await enter("StreetCobbler") as RomeStreetCobbler
	var rack := await enter("StreetShoeRack") as RomeStreetShoeRack
	await stand(rack, Vector3(-0.6, 0, 1.0))
	await use(_handle(rack, "Take the senator"), "the senator's boots")
	check(Hands.has(game.player, "rome_shoes"), "no shoes in hand")
	var station := await _start(bench, Vector3(0, 0, 0.8))
	equal(bench.pair, 0, "pair on the bench")
	equal(_held(), null, "in hand at the bench")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bench.step == RomeStreetCobbler.Step.CUT, 4.0, "the old sole to come off")
	Input.action_release(&"fire")
	await press(&"right")
	equal(bench.leather, 1, "hide")
	await wait_until(func() -> bool: return bench.get(&"_busy") <= 0.0, 1.0, "the shears")
	await press(&"fire")
	equal(bench.step, RomeStreetCobbler.Step.PUNCH, "after cutting")
	var tries := 0
	while bench.step == RomeStreetCobbler.Step.PUNCH and tries < 60:
		tries += 1
		var walk := func() -> float: return bench.get(&"_walk")
		await wait_until(func() -> bool: return bench.get(&"_busy") <= 0.0 and absf(walk.call() - roundf(walk.call())) < 0.12 and bench.punches[roundi(walk.call()) % RomeStreetCobbler.HOLES] < -1.0, 12.0, "a mark")
		await press(&"fire")
	equal(bench.step, RomeStreetCobbler.Step.STITCH, "after punching")
	# Leave in the middle, and find it as it was.
	await press(&"leave")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.restore(saved)
	equal(bench.step, RomeStreetCobbler.Step.STITCH, "step after a break")
	station = await _start(bench, Vector3(0, 0, 0.8))
	for i: int in RomeStreetCobbler.HOLES:
		await wait_until(func() -> bool: return absf(bench.get(&"_beat")) < 0.06, 3.0, "the beat")
		await press(&"left" if i % 2 == 0 else &"right")
	equal(bench.stitches.min(), 1.0, "loosest stitch")
	equal(bench.step, RomeStreetCobbler.Step.TACK, "after stitching")
	for i: int in RomeStreetCobbler.TACKS:
		await wait_until(func() -> bool: return bench.get(&"_busy") <= 0.0 and bench.get(&"_swing") <= 0.0, 2.0, "the hammer")
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return bench.get(&"_lift") > 0.8, 3.0, "the hammer to rise")
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return bench.struck.size() > i, 2.0, "the blow")
	check(bench.neatness() > 0.8, "careful work was judged %s" % bench.neatness())
	await wait_until(func() -> bool: return not station.in_use() and _held() != null, 4.0, "the finished pair")
	await stand(rack, Vector3(0.1, 0, 4.6))
	await use(_handle(rack, "Hang them up"), "the rail")
	equal(rack.pairs[0].at, RomeStreetShoeRack.At.RAIL, "where the boots are")
	check(rome().has_played("1.1"), "scene 1.1 was not counted")
	rack.restore(JSON.parse_string(JSON.stringify(rack.capture())))
	equal(rack.pairs[0].at, RomeStreetShoeRack.At.RAIL, "where the boots are after a save")
	equal(rack.pairs[0].leather, 1, "their leather after a save")


func test_rome_street_cobbler_forgives_everything() -> void:
	var bench := await enter("StreetCobbler") as RomeStreetCobbler
	await _start(bench, Vector3(0, 0, 0.8))
	check(bench.pair >= 0, "no pair was found on the shelf")
	bench.call(&"_go", RomeStreetCobbler.Step.PUNCH)
	for i: int in RomeStreetCobbler.HOLES:
		bench.set(&"_walk", i + 0.45)
		bench.punch()
	for i: int in RomeStreetCobbler.HOLES:
		bench.set(&"_beat", -0.4)
		bench.stitch(1)
	equal(bench.step, RomeStreetCobbler.Step.TACK, "after bad stitches")
	for i: int in RomeStreetCobbler.TACKS:
		bench.strike(1.2)
	equal(bench.step, RomeStreetCobbler.Step.DONE, "after bad blows")
	check(bench.neatness() < 0.5, "bad work was judged %s" % bench.neatness())


func test_rome_street_crowd_wears_out_its_shoes() -> void:
	var rack := await enter("StreetShoeRack") as RomeStreetShoeRack
	rack.carry(RomeStreetShoe.CROWD, true, game.player)
	var first := rack.ticket(RomeStreetShoe.CROWD)
	check(rack.hang(game.player), "the citizen's sandals would not hang")
	await stand(await enter("StreetFountain"), Vector3(0, 0, 2))
	await look_at_point(game.player.global_position * 2.0 - rack.global_position) # The other way.
	await wait_until(func() -> bool: return rack.pairs[RomeStreetShoe.CROWD].at == RomeStreetShoeRack.At.SHELF, 12.0, "the pair to come back")
	check(rack.ticket(RomeStreetShoe.CROWD) != first, "the same citizen came back")


func test_rome_street_cookshop() -> void:
	var counter := await enter("StreetCounter")
	var pot := await enter("StreetHearth") as RomeStreetPot
	await stand(pot, Vector3(0.7, 0, 1.0))
	for goods: String in ["Add the onions", "Add the sausage"]:
		await use(_handle(pot, goods), goods)
		await wait_until(func() -> bool: return not pot.get(&"_busy"), 2.0, "it to land")
	equal(pot.recipe().title, "The good stew", "recipe")
	pot.restore(JSON.parse_string(JSON.stringify(pot.capture())))
	equal(pot.recipe().title, "The good stew", "recipe after a save")
	await stand(counter, Vector3(-1.0, 0, -0.85))
	await use(_handle(counter, "Ladle"), "the stew")
	await wait_until(func() -> bool: return _held() != null and _held().title == "The good stew", 2.0, "a full bowl")
	for i: int in 5:
		await press(Hands.USE)
	equal(_held().verb, "", "what an empty bowl does")
	await stand(counter, Vector3(1.2, 0, -0.85))
	await use(_handle(counter, "Leave the dish"), "the tub")
	equal(_held(), null, "in hand after washing up")
	for jar: String in ["Pour a cup", "Take a dish"]:
		await stand(counter, Vector3(-0.1, 0, 0.9))
		await use(_handle(counter, jar), jar)
		await wait_until(func() -> bool: return _held() != null and not _held().verb.is_empty(), 2.0, "something in it")
		Hands.of(game.player).discard()
		await physics_frames(2)


func test_rome_street_bread() -> void:
	var table := await enter("StreetDough") as RomeStreetDough
	var oven := await enter("StreetOven") as RomeStreetOven
	var station := await _start(table, Vector3(0, 0, 0.85))
	for i: int in RomeStreetDough.PUSHES:
		await press(&"left" if i % 2 == 0 else &"right")
	equal(table.step, RomeStreetDough.Step.CUT, "after kneading")
	for i: int in 4:
		await wait_until(func() -> bool: return table.get(&"_busy") <= 0.0, 1.0, "the knife")
		await press(&"fire")
	await wait_until(func() -> bool: return not station.in_use() and oven.inside.size() == 1, 3.0, "the loaf in the oven")
	oven.inside[0] = 0.5
	oven.restore(JSON.parse_string(JSON.stringify(oven.capture())))
	await stand(oven, Vector3(0, 0, 1.4))
	await use(_handle(oven, "Take out the golden"), "the oven")
	equal(_held().title, "Loaf of bread", "in hand")
	for i: int in RomeStreetLoaf.WEDGES:
		await press(Hands.USE)
	equal(_held().verb, "", "what no bread does")


func test_rome_street_poet() -> void:
	var desk := await enter("StreetVerse") as RomeStreetVerse
	var door := await enter("StreetDoor") as RomeStreetDoor
	await _start(desk, Vector3(0, 0, 0.8))
	for i: int in RomeStreetVerse.LINES.size():
		while desk.chosen[i] != 0:
			await press(&"right")
		await press(&"back")
	equal(desk.good(), 6, "good lines")
	await press(&"fire")
	check(desk.signed, "the verse is not signed")
	await wait_until(func() -> bool: return door.pounding, 5.0, "the crowd")
	check(not door.is_open, "the crowd is at an open door")
	var station := await _start(door, Vector3(0, 0, 1.1))
	# Walk away once, to see that nothing breaks.
	await press(&"leave")
	station = await _start(door, Vector3(0, 0, 1.1))
	var voice := door.get(&"_voice") as Voice
	var answers := 0
	while door.pounding and answers < 900:
		answers += 1
		if voice.is_speaking():
			voice.set(&"_left", 0.0)
		if int(door.get(&"_offering")) > 0:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_1
			key.pressed = true
			Input.parse_input_event(key)
		await physics_frames(4)
	check(not station.in_use(), "still at the door")
	equal(door.visits, 1, "visits")
	check(desk.torn, "they left the poem")
	check(rome().has_played("3.3"), "scene 3.3 was not counted")
	await use(_handle(door, "Open the door"), "the door")
	check(door.is_open, "the door is stuck")


func test_rome_street_dream_comes_and_goes() -> void:
	var bed := await enter("StreetBed") as RomeStreetBed
	var feast := await enter("StreetFeast") as RomeStreetFeast
	var door := await enter("StreetDoor") as RomeStreetDoor
	await stand(bed, Vector3(0, 0, 0.95))
	var station := bed.get_node(^"Station") as PropStation
	await use(station, "the bed")
	await wait_until(func() -> bool: return feast.get(&"_laid") != null, 4.0, "the feast")
	await press(&"leave")
	check(feast.get(&"_laid") == null, "the feast outlasted the dream")
	station.use(game.player)
	await wait_until(func() -> bool: return door.pounding, 20.0, "the pounding")
	await wait_until(func() -> bool: return not station.in_use(), 3.0, "waking up")
	equal(bed.dreams, 1, "dreams")
	check(feast.get(&"_laid") == null, "the feast is still there")


func test_rome_street_knucklebones() -> void:
	var step := await enter("StreetBones") as RomeStreetBones
	await _start(step, Vector3(0, 0, 0.9))
	Input.action_press(&"fire")
	await physics_frames(20)
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return step.throws == 1 and not step.get(&"_flying"), 3.0, "the throw")
	var all := step.nuts + step.theirs + step.pot
	step.faces.assign([1, 3, 4, 6])
	var before := step.nuts + step.pot
	step.call(&"_score", true)
	check(step.nuts >= before - 2, "Venus paid nothing")
	equal(step.nuts + step.theirs + step.pot, all, "nuts in all")
	step.nuts = 1
	step.faces.assign([1, 1, 1, 1])
	step.call(&"_score", true)
	check(step.nuts > 0, "the player was left with no nuts")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(step.capture()))
	step.restore(saved)
	equal(step.faces, [1, 1, 1, 1] as Array[int], "bones after a save")


func test_rome_street_images_silence_the_tribunes() -> void:
	var one := await enter("StreetImage1") as RomeStreetImage
	var two := await enter("StreetImage2") as RomeStreetImage
	var bench := await enter("StreetCobbler") as RomeStreetCobbler
	for image: RomeStreetImage in [one, two]:
		check(not bench.tribunes_are_gone(), "the tribunes went too soon")
		await stand(image, Vector3(0, 0, 1.0))
		await use(_handle(image, "Pull off"), "the scarf")
		check(not image.dressed, "the scarf stayed on")
	check(bench.tribunes_are_gone(), "the tribunes are still talking")
	await use(_handle(two, "Put the scarf"), "the scarf again")
	check(not bench.tribunes_are_gone(), "the tribunes did not come back")
	two.restore(false)
	check(not two.dressed, "a bare image was forgotten")


func test_rome_street_small_things() -> void:
	for id: String in ["KnockerPiazza", "KnockerNeck", "KnockerCorner", "KnockerCourt"]:
		var door := await enter("Street" + id) as RomeStreetKnocker
		await stand(door, Vector3(0, 0, 1.0))
		await use(_handle(door, "Knock"), id)
		await wait_until(func() -> bool: return door.knocks == 1, 4.0, "an answer at " + id)
		var answers: Array = Building.read_json(RomeStreetKnocker.WORDS)[door.who]
		for i: int in answers.size():
			await wait_until(func() -> bool: return not door.get(&"_busy"), 4.0, "quiet at " + id)
			door.knock()
	var washing := await enter("StreetWashing") as RomeStreetWashing
	await stand(washing, Vector3(3.76, 0, 1.0))
	await use(_handle(washing, "Pull"), "the washing line")
	check(washing.out, "the line didn't move")
	var fountain := await enter("StreetFountain") as RomeStreetFountain
	await stand(fountain, Vector3(0, 0, 1.2))
	await use(_handle(fountain, "Drink"), "the fountain")
	check(not Captions.showing(game.player).is_empty(), "the water has no taste")
	var mill := await enter("StreetMill") as RomeStreetMill
	await stand(mill, Vector3(1.2, 0, 0))
	await use(_handle(mill, "Push"), "the mill")
	equal(mill.turned, 1, "turns of the mill")
	var shutters := await enter("StreetShuttersNeck") as RomeStreetShutters
	await stand(shutters, Vector3(0, 0, 1.0))
	await use(_handle(shutters, "Close"), "the shutters")
	check(not shutters.open, "the shutters stayed open")
	var cat := await enter("StreetCat") as RomeStreetCat
	await stand(cat, Vector3(1.0, 0, 0))
	await use(_handle(cat, "Stroke"), "the cat")
	cat.restore(2.0)
	equal(cat.place, 2, "where the cat is")
	var painter := await enter("StreetPainter") as RomeStreetPainter
	await _start(painter, Vector3(0, 0, 1.3))
	await press(&"right")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return painter.shown == RomeStreetPainter.NOTICES[1].length(), 8.0, "the notice")
	Input.action_release(&"fire")
	painter.restore(3.0)
	equal(painter.notice, 3, "the notice after a save")


func test_rome_street_barber() -> void:
	var shop := await enter("StreetBarber") as RomeStreetBarber
	await stand(shop, Vector3(0, 0, 0.9))
	var seat := shop.find_children("*", "Seat", true, false)[0] as Seat
	await use(seat, "the stool")
	equal(game.player.seat, seat, "seat")
	await wait_until(func() -> bool: return int(shop.get(&"_snips")) >= RomeStreetBarber.SNIPS, 25.0, "the haircut")
	game.player.stand()
	await wait_until(func() -> bool: return shop.cuts == 1, 1.0, "the end of the haircut")
