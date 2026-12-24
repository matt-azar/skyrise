extends MobySuite
## The Pequod's trades: the forge, the carpenter, the galley, the candles and the casks.


func _at(prop: Node3D, at: Vector3) -> PropStation:
	await stand(prop, at)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, station.prompt)
	equal(game.player.station, station, "station in use")
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.5, "the station to be ready")
	return station


func _step_away() -> void:
	await press(&"leave")
	check(game.player.station == null, "still at the work")
	await get_tree().create_timer(0.8).timeout # The view comes back to the player's eyes.


func _held() -> Held:
	return Hands.of(game.player).item


func _again(prop: Node) -> void:
	prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))


func _heat(forge: MobyCraftForge, to: float) -> void:
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return forge.heat >= to, 12.0, "the iron to glow")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return not forge.in_fire, 2.0, "the iron on the anvil")


func _hammer(forge: MobyCraftForge, until: Callable) -> void:
	for i: int in 220:
		if until.call():
			return
		if forge.heat < 0.45:
			await _heat(forge, 0.95)
		await press(&"fire")
		await physics_frames(20)
	check(false, "the hammer never finished step %d" % forge.step)


func test_craft_harpoon_from_nails_to_rack() -> void:
	var forge := await enter("CraftForge", 1) as MobyCraftForge
	var station := await _at(forge, Vector3(-0.15, 0, 2.6))
	await press(&"fire")
	equal(forge.work, 0.0, "a cold blow did something")
	await press(&"back")
	equal(forge.step, MobyCraftForge.Step.RODS, "the water came too soon")
	await _hammer(forge, func() -> bool: return forge.step == MobyCraftForge.Step.TWIST)
	_again(forge)
	await _heat(forge, 0.9)
	Input.action_press(&"right")
	await wait_until(func() -> bool:
		return forge.step == MobyCraftForge.Step.WELD or forge.heat < 0.4, 9.0, "the rods to wind")
	Input.action_release(&"right")
	equal(forge.step, MobyCraftForge.Step.WELD, "after winding")
	await _hammer(forge, func() -> bool: return forge.step == MobyCraftForge.Step.TEMPER)
	await _heat(forge, 0.9)
	await press(&"back")
	await wait_until(func() -> bool: return forge.step == MobyCraftForge.Step.SEIZE, 6.0, "the water to do its work")
	check(forge.heat < 0.05, "still hot after the tub")
	await press(&"fire")
	await physics_frames(5)
	check(ship().has_logged("harpoon"), "the log says nothing of the harpoon")
	await press(&"fire")
	await physics_frames(3)
	check(station.player == null and Hands.has(self, "craft_harpoon"), "the harpoon was not handed over")
	await get_tree().create_timer(0.8).timeout # The view comes back to the player's eyes.
	var rack := await enter("CraftRack") as MobyCraftRack
	await stand(rack, Vector3(0, 0, 1.3))
	await use(rack.get(&"_place") as Interactable, "the empty place")
	check(rack.hung and _held() == null, "it was not hung up")
	await use(rack.get(&"_place") as Interactable, "the harpoon")
	check(not rack.hung and Hands.has(self, "craft_harpoon"), "it cannot be taken down")
	Hands.of(game.player).discard()
	await game.floors.load_floor(1)
	await game.floors.load_floor(54)
	await physics_frames(10)
	rack = game.floors.floor_root.get_node(^"Generated/Props/CraftRack") as MobyCraftRack
	check(rack.hung, "the harpoon did not come home to the rack")


func test_craft_lathe_cuts_and_keeps() -> void:
	var lathe := await enter("CraftLathe", 1) as MobyCraftLathe
	await _at(lathe, Vector3(0, 0, 0.75))
	check(not lathe.is_cut(), "somebody has been at it")
	Input.action_press(&"forward")
	await physics_frames(90)
	check(not lathe.is_cut(), "it cut without treading")
	Input.action_press(&"fire")
	await wait_until(lathe.is_cut, 6.0, "the first shaving")
	Input.action_press(&"right")
	await physics_frames(60)
	for action: StringName in [&"right", &"fire", &"forward"]:
		Input.action_release(action)
	await press(&"extra")
	check(lathe.polish > 0.0, "the sandpaper did nothing")
	var thin := lathe.cut[24]
	await _step_away()
	_again(lathe)
	check(absf(lathe.cut[24] - thin) < 0.0001, "the cut was forgotten")
	lathe.call(&"_keep")
	equal(lathe.kept.size(), 1, "pieces on the shelf")
	check(not lathe.is_cut(), "no new joist")
	await stand(lathe, Vector3(-0.45, 0, 0.75))
	var places: Array[Interactable] = lathe.get(&"_taken")
	await use(places[0], "the turned piece")
	equal(_held().id, &"craft_ivory", "in hand")
	await use(places[0], "the shelf")
	equal(lathe.kept.size(), 1, "pieces after it was put back")
	_again(lathe)
	equal(lathe.kept.size(), 1, "pieces kept")
	var leg := PackedFloat32Array()
	for i: int in MobyCraftLathe.CUTS:
		leg.append(MobyCraftLathe.pattern(i / 47.0))
	lathe.cut = leg
	check(lathe.is_off() < 0.001, "the pattern does not match itself")


func test_craft_bench_jobs() -> void:
	var bench := await enter("CraftBench", 1) as MobyCraftBench
	await stand(bench, Vector3(0.9, 0, 1.0))
	for i: int in 9:
		bench.call(&"_paint_star", game.player)
		await get_tree().create_timer(1.1).timeout
	equal(bench.stars, MobyCraftBench.STARS, "stars")
	await stand(bench, Vector3(-1.1, 0, 1.0))
	await use(bench.get(&"_tooth_handle") as Interactable, "the tooth")
	check(bench.tooth_out, "the tooth is still in")
	await stand(bench, Vector3(-1.72, 0, 1.2))
	await use(bench.get(&"_door_handle") as Interactable, "the cage")
	check(bench.cage_open, "the cage is shut")
	_again(bench)
	check(bench.cage_open and bench.tooth_out and bench.stars == MobyCraftBench.STARS, "the bench forgot")


func test_craft_squeeze_of_the_hand() -> void:
	var bath := await enter("CraftSqueeze", 1) as MobyCraftSqueeze
	await _at(bath, Vector3(0, 0, 1.15))
	Input.action_press(&"left")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return bath.melted >= 3, 25.0, "three lumps to melt")
	check(not (bath.get(&"_word") as Label3D).text.is_empty(), "no words came up")
	await wait_until(func() -> bool: return bath.melted >= MobyCraftSqueeze.LUMPS, 120.0, "the whole bath")
	Input.action_release(&"left")
	Input.action_release(&"right")
	await _step_away()
	_again(bath)
	equal(bath.melted, MobyCraftSqueeze.LUMPS, "melted lumps")
	await stand_on(1, 14.0, -0.5)
	game.player.yaw = PI
	bath.set(&"_rested", 100.0)
	bath.call(&"_cool", 0.1)
	equal(bath.melted, 0, "lumps melted after it set again")


func test_craft_candles_by_dipping() -> void:
	var works := await enter("CraftCandles", 1) as MobyCraftCandles
	await _at(works, Vector3(-1.35, 0, 1.0))
	for i: int in MobyCraftCandles.DIPS:
		Input.action_press(&"fire")
		await physics_frames(45)
		Input.action_release(&"fire")
		await physics_frames(75)
		if i == 1: # Straight back in is too soon.
			var before := works.dips
			Input.action_press(&"fire")
			await physics_frames(40)
			Input.action_release(&"fire")
			await physics_frames(75)
			check(works.dips <= before + 1, "a hot candle took a coat")
	await wait_until(func() -> bool: return works.raw > 0 or works.dips < 8, 3.0, "a batch")
	while works.raw == 0 and works.dips > 0:
		Input.action_press(&"fire")
		await physics_frames(45)
		Input.action_release(&"fire")
		await physics_frames(80)
	equal(works.raw, 6, "untrimmed candles")
	await _step_away()
	await stand(works, Vector3(-0.25, 0, 1.0))
	var box := works.get(&"_box_handle") as Interactable
	await use(box, "the scissors")
	equal(works.raw, 0, "untrimmed after the scissors")
	check(ship().has_logged("candles"), "the log says nothing of candles")
	await use(box, "the box")
	equal(_held().id, &"craft_candle", "in hand")
	await press(Hands.USE)
	check(bool(_held().data["lit"]), "it won't light")
	var dish := await enter("CraftHolderTrimming") as MobyCraftHolder
	await use(dish.get(&"_use_it") as Interactable, "the dish")
	check(dish.filled and dish.lit and _held() == null, "the candle does not stand in its dish")
	_again(dish)
	check(dish.filled and dish.lit, "the candle was forgotten")
	await wait_until(func() -> bool: return (works.get(&"_light") as OmniLight3D).visible, 2.0, "candlelight")


func test_craft_candles_by_the_mold() -> void:
	var works := await enter("CraftCandles", 1) as MobyCraftCandles
	works.wax = 0.0
	await stand(works, Vector3(2.0, 0, 1.0))
	for i: int in 4:
		await use(works.get(&"_press_handle") as Interactable, "the screw")
	await get_tree().create_timer(1.0).timeout
	await use(works.get(&"_cake_handle") as Interactable, "the cake")
	equal(_held().id, &"craft_cake", "in hand")
	await stand(works, Vector3(0.85, 0, 1.05))
	await use(works.get(&"_kettle_handle") as Interactable, "the copper")
	check(works.wax > 0.7 and _held() == null, "nothing melted")
	await stand(works, Vector3(-1.4, 0, 1.6))
	var mold := works.get(&"_mold_handle") as Interactable
	await use(mold, "the mold")
	await use(mold, "the mold, too soon")
	equal(works.raw, 0, "candles out of a soft mold")
	await wait_until(func() -> bool: return works.poured >= MobyCraftCandles.SETS, 16.0, "the mold to set")
	await use(mold, "the mold")
	equal(works.raw, 6, "molded candles")
	_again(works)
	equal(works.raw, 6, "candles kept")


func test_craft_cask_is_raised() -> void:
	var cooper := await enter("CraftCooper", 1) as MobyCraftCooper
	var casks := cooper.casks
	var station := await _at(cooper, Vector3(0, 0, 1.3))
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return cooper.step == MobyCraftCooper.Step.HOOPS, 20.0, "staves and rope")
	Input.action_release(&"fire")
	_again(cooper)
	for i: int in MobyCraftCooper.BLOWS * 3:
		await press(&"fire")
		await physics_frames(12)
	equal(cooper.step, MobyCraftCooper.Step.HEAD, "after the hoops")
	await press(&"fire")
	await wait_until(func() -> bool: return cooper.casks == casks + 1, 5.0, "the cask at the wall")
	await _step_away()
	equal(cooper.staves, 0, "staves on the block")
	await stand(cooper, Vector3(-0.98, 0, -0.55))
	await use((cooper.get(&"_thumps") as Array[Interactable])[0], "a cask")


func test_craft_galley() -> void:
	var stove := await enter("CraftStove", 1) as MobyCraftStove
	await stand(stove, Vector3(-0.4, 0, 1.1))
	await use(stove.get(&"_door_handle") as Interactable, "the fire door")
	check(stove.door_open, "the fire door is shut")
	await use(stove.get(&"_kettle_handle") as Interactable, "the kettle")
	await wait_until(func() -> bool: return stove.boil >= 1.0, 14.0, "the kettle to boil")
	await use(stove.get(&"_kettle_handle") as Interactable, "the boiling kettle")
	equal(stove.cups, 4, "mugs in the pot")
	await get_tree().create_timer(2.4).timeout
	await use(stove.get(&"_pot_handle") as Interactable, "the coffee pot")
	equal(_held().id, &"craft_coffee", "in hand")
	await _finish(4)
	await stand(stove, Vector3(0.05, 0, 1.1))
	await use((stove.get(&"_lid_handles") as Array[Interactable])[0], "the lid")
	await use(stove.get(&"_ladle") as Interactable, "the soup")
	equal(_held().id, &"craft_soup", "in hand")
	await _finish(4)
	stove.call(&"_take_biscuit", game.player)
	await _finish(5)
	equal(_held(), null, "in hand after the biscuit")
	_again(stove)
	check(stove.soup_open and stove.door_open and stove.cups == 3, "the galley forgot")


func _finish(steps: int) -> void:
	for i: int in steps:
		await press(Hands.USE)
		await physics_frames(2)
	if _held() != null:
		check(not _held().on_use.is_valid(), "%s is never finished" % _held().title)
		Hands.of(game.player).discard()
	await physics_frames(2)


func test_craft_sermon_and_what_lies_under_the_port() -> void:
	var port := await enter("CraftPort", 1) as MobyCraftPort
	await _at(port, Vector3(0.1, 0, 1.0))
	await wait_until(func() -> bool: return port.get(&"_line") == 1, 5.0, "the sermon to begin")
	for i: int in MobyCraftPort.LINES - 1:
		await press(&"fire")
	equal(port.get(&"_line"), MobyCraftPort.LINES, "lines heard")
	await wait_until(func() -> bool: return port.preached == 1, 30.0, "the end of the sermon")
	await _step_away()
	await physics_frames(5)
	check(not port.is_white(), "it came while the player stood there")
	await stand(port, Vector3(0.0, 0, 5.0))
	game.player.yaw = PI
	await wait_until(port.is_white, 5.0, "something white")
	_again(port)
	check(port.is_white(), "it was forgotten")
	await stand(port, Vector3(0.1, 0, 0.7))
	await look_at_point(port.to_global(Vector3(0, 0.3, -0.5)))
	await get_tree().create_timer(2.5).timeout
	check(port.is_white(), "it left while it was watched")
	await stand(port, Vector3(0.0, 0, 5.0))
	game.player.yaw = PI
	await wait_until(func() -> bool: return not port.is_white(), 5.0, "it to be gone")


func test_craft_lamps_and_samples() -> void:
	var lamps := await enter("CraftLamps", 1) as MobyCraftLamps
	await stand(lamps, Vector3(0.1, 0, 0.9))
	var uses: Array[Interactable] = lamps.get(&"_uses")
	await use(uses[1], "an empty lamp")
	await wait_until(func() -> bool: return lamps.states[1] == MobyCraftLamps.FULL and not bool(lamps.get(&"_busy")), 6.0, "oil")
	await use(uses[1], "a full lamp")
	equal(lamps.states[1], MobyCraftLamps.LIT, "the lamp")
	_again(lamps)
	equal(lamps.states[1], MobyCraftLamps.LIT, "the lamp afterward")
	var samples := await enter("CraftSamples") as MobyCraftSamples
	await stand(samples, Vector3(0, -0.86, 0.85))
	for node: Node in samples.find_children("*", "Area3D", true, false):
		var thing := node as Interactable
		await use(thing, thing.prompt)
		check(not Captions.showing(self).is_empty(), thing.prompt + " says nothing")
		await get_tree().create_timer(3.6).timeout
