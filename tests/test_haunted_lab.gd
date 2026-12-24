extends TestSuite
## Dr. Merrow's laboratory, the cold room, the cellar and the wine, used the way
## a player would.

const LEVEL := 65


func test_haunted_lab_life_machine() -> void:
	var bench := await _go_to("LabChemistry", Vector3(0, 0, 1.0)) as HauntedChemistry
	if bench == null:
		return
	var station := bench.get_node(^"Bench") as PropStation
	station.use(game.player)
	for i: int in 3: # By hand: choose with the number keys.
		bench._choose(i)
		bench.pour(i)
		await wait_until(func() -> bool: return not bench._busy, 5.0, "the bottle to go back")
	check(bench.is_electrolyte(), "the recipe did not make electrolyte")
	await press(&"extra")
	check(Hands.has(game.player, HauntedLab.FLASK), "no flask in hand")
	equal(station.player, null, "at the bench after taking the flask")
	var machine := _props().get_node(^"LabMachine") as HauntedLifeMachine
	var house := HauntedHouse.of(machine)
	machine.throw()
	check(not machine.done, "it ran while dry")
	machine._funnel.use(game.player)
	check(machine.poured, "the electrolyte did not go in")
	equal(Hands.carried(machine), null, "in hand after pouring")
	var crank := machine.get_node(^"Crank") as PropStation
	_stand_at(machine, Vector3(1.9, 0, 2.2))
	crank.use(game.player)
	Input.action_press(&"fire")
	crank._armed = true
	await get_tree().create_timer(1.6).timeout
	Input.action_release(&"fire")
	check(machine.charge > 0.05, "cranking gave no charge")
	await press(&"leave")
	machine.wind(HauntedLifeMachine.FILL_SECONDS)
	equal(machine._lit, HauntedLifeMachine.JARS, "jars lit")
	var board := machine.get_node(^"Dials") as PropStation
	board.use(game.player)
	for i: int in 3:
		for turn: int in 9:
			if machine.dials[i] < int((HauntedLab.data().dials as Array)[i]):
				await press(&"forward")
		await press(&"right")
	await press(&"leave")
	check(machine.dials_right(), "the dials are at %s" % [machine.dials])
	check(not house.is_rested("ambrose"), "he rested too soon")
	await get_tree().create_timer(0.9).timeout # The switch springs back up.
	machine._since_thunder = 10.0
	machine.throw() # Too early, which is all right.
	check(machine.thrown and not machine.done, "an early switch should wait")
	_stand_at(machine, Vector3(0, 0, 2.4))
	await wait_until(func() -> bool: return machine.done, 12.0, "the thunder")
	await wait_until(func() -> bool: return house.is_rested("ambrose"), 25.0, "Ambrose to rest")
	check(machine._alive, "no heartbeat")
	var kept: Variant = machine.capture()
	machine.restore(kept)
	check(machine.done and machine._heap.visible and not machine._sheet.visible, "the sheet is back on")


func test_haunted_lab_every_mixture_says_something() -> void:
	var ids: Array = (HauntedLab.data().reagents as Array).map(func(one: Dictionary) -> String: return one.id)
	check(ids.size() >= 8, "too few reagents")
	var known := ["fizz", "smoke", "glow", "pop", "freeze", "float", "swirl", "sing"]
	var seen := {}
	for made: Dictionary in HauntedLab.data().reactions:
		check(made.of[0] in ids and made.of[1] in ids, "unknown reagent in %s" % [made.of])
		check(made.does in known, "unknown effect " + String(made.does))
		seen[made.does] = true
		equal(HauntedChemistry.reaction(made.of[1], made.of[0]), made, "the other way round")
	equal(seen.size(), known.size(), "effects in use")


func test_haunted_lab_telegraph() -> void:
	equal(HauntedTelegraph.read("..."), "S", "three dots")
	var key := await _go_to("LabTelegraph", Vector3(0, -0.78, 1.0)) as HauntedTelegraph
	if key == null:
		return
	(key.get_node(^"Key") as PropStation).use(game.player)
	for sign: String in "....": # H
		key.press_key(true)
		key.press_key(false)
	await wait_until(func() -> bool: return key.sent == "H", 5.0, "the letter H")
	key.sent = "HI"
	await wait_until(func() -> bool: return key.got == "HI", 12.0, "an answer")


func test_haunted_lab_toys() -> void:
	var bones := await _go_to("LabSkeleton", Vector3(0, 0, 1.0)) as HauntedLabBones
	if bones == null:
		return
	for thing: Node in bones.find_children("*", "Interactable", true, false):
		(thing as Interactable).use(game.player)
	equal(bones.pose, 1, "pose")
	var glass := _props().get_node(^"LabFluoroscope") as HauntedFluoroscope
	(glass.get_node(^"Glass") as PropStation).use(game.player)
	glass._hand._still = 20.0
	await wait_until(func() -> bool: return glass._hand.held, 10.0, "somebody to take the hand")
	await press(&"leave")
	var scope := _props().get_node(^"LabMicroscope") as HauntedMicroscope
	(scope.get_node(^"Eyepiece") as PropStation).use(game.player)
	for i: int in HauntedMicroscope.SLIDES.size():
		await press(&"right")
		await get_tree().process_frame
	equal(scope.slide, 0, "slide after going round")
	await press(&"leave")
	var board := _props().get_node(^"LabBlackboard") as HauntedBlackboard
	board.correct_one()
	equal(board.fixed, [0], "sums put right")
	var player_of_wax := _props().get_node(^"LabPhonograph") as HauntedLabPhonograph
	player_of_wax.start(game.player, 3)
	check(player_of_wax.playing, "the cylinder is not turning")
	player_of_wax.stop()


func test_haunted_lab_cold_room() -> void:
	var drawers := await _go_to("LabColdDrawers", Vector3(0, 0, 1.9)) as HauntedDrawers
	if drawers == null:
		return
	drawers._use(5)
	drawers._use(12)
	check(drawers.opened[5] and drawers.opened[12], "drawers did not open")
	drawers._use(0)
	check(not drawers.opened[5], "the one below stayed open")
	for times: int in HauntedDrawers.ROUNDS:
		drawers.knock(times + 2)
		for i: int in times + 2:
			drawers._use(HauntedDrawers.STUCK)
		await wait_until(func() -> bool: return drawers._yours == 0, 4.0, "it to count")
	check(drawers.freed and drawers.opened[HauntedDrawers.STUCK], "number 8 is still stuck")
	var ice := _props().get_node(^"LabColdIce") as HauntedIceBlock
	for i: int in HauntedIceBlock.HITS + 1:
		ice._use.use(game.player)
	equal(ice.left, 0, "ice left")
	var tag := _props().get_node(^"LabColdTag") as HauntedEngraving
	for letter: String in "Matt":
		tag.type(letter)
	tag.finish_line()
	equal(tag.hung, ["Matt"], "tags on the hooks")
	var scale := _props().get_node(^"LabColdScale") as HauntedSoulScale
	_stand_at(scale, Vector3(0, 0.12, 0.1))
	await wait_until(func() -> bool: return scale._on, 4.0, "the scale to feel the player")
	_stand_at(scale, Vector3(0, 0, 1.6))
	await wait_until(func() -> bool: return scale._paper.text == HauntedSoulScale.SOUL, 4.0, "what is left")


func test_haunted_lab_cellar_things() -> void:
	var niche := await _go_to("LabCellarNiche", Vector3(0, 0, 1.5)) as HauntedNiche
	if niche == null:
		return
	for i: int in HauntedNiche.MISSING:
		await wait_until(func() -> bool: return not niche._busy, 3.0, "the trowel")
		niche._use.use(game.player)
	await wait_until(func() -> bool: return niche.laid == HauntedNiche.MISSING, 3.0, "the last brick")
	var coffins := _props().get_node(^"LabCellarCoffins") as HauntedCoffinStack
	coffins._use.use(game.player)
	check(coffins.is_open, "the lid is shut")
	var bench := _props().get_node(^"LabCellarBench") as HauntedLidBench
	bench.strike()
	await wait_until(func() -> bool: return bench.driven[2] == 1, 3.0, "the hammer")
	var stone := _props().get_node(^"LabCellarBlank") as HauntedEngraving
	for letter: String in "ivy":
		stone.type(letter)
	equal(stone.lines, ["IVY"] as Array[String], "carved")
	var rat := _props().get_node(^"LabCellarRat") as HauntedRat
	rat.run()
	await wait_until(func() -> bool: return rat._way < 0.0, 12.0, "the rat to turn back")
	var lift := _props().get_node(^"LabCellarDumbwaiter") as HauntedLabDumbwaiter
	lift.ring(game.player)
	await wait_until(func() -> bool: return lift._is_open and not lift._took, 15.0, "dinner")


func test_haunted_lab_wine() -> void:
	var rack := await _go_to("LabWineReserve", Vector3(0, 0, 2.2)) as HauntedReserve
	if rack == null:
		return
	rack._use.use(game.player)
	await get_tree().create_timer(3.0).timeout
	check(rack.is_open and absf(rack._door.rotation.y) > 1.5, "the rack did not swing out")
	var shelf := _props().get_node(^"LabWineRack1") as HauntedWineRack
	(shelf.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	check(Hands.has(game.player, HauntedWineRack.BOTTLE), "no bottle in hand")
	var table := _props().get_node(^"LabWineTable") as HauntedTasting
	table._use(game.player, 2)
	equal(table.poured[2], 0, "what is in the third glass")
	equal(Hands.carried(table), null, "in hand after pouring")
	table._use(game.player, 2)
	check(not table.full[2], "the glass is still full")
	var organ := _props().get_node(^"LabWineOrgan") as HauntedBottleOrgan
	for note: int in HauntedBottleOrgan.TUNE:
		organ.blow(note)
	check(organ._answering, "nobody joined in")


func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var prop := _props().get_node_or_null(NodePath(id)) as Node3D
	check(prop != null, "no " + id + " in the cellar")
	if prop != null:
		_stand_at(prop, spot)
		await physics_frames(3)
	return prop


func _stand_at(prop: Node3D, spot: Vector3) -> void:
	game.player.place(prop.global_transform * spot + Vector3.UP * 0.02, prop.global_rotation.y)


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")
