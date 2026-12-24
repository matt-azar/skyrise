extends TestSuite
## The children's ward of Hale Memorial, used the way a player would.

const LEVEL := 39


func test_hospital_children_every_toy_is_mended() -> void:
	var clinic := await _go_to("ChildrenTable", Vector3(0, 0, 1.0)) as HospitalChildrenClinic
	if clinic == null:
		return
	var station := clinic.get_node(^"Station") as PropStation
	var beds := _prop("ChildrenBeds") as HospitalChildrenBeds
	var there := Hospital.of(clinic)
	for id: String in HospitalChildrenToy.ORDER:
		if game.player.station == null:
			await use(station, "the table")
			equal(game.player.station, station, "the station in use")
		else:
			clinic.call_next()
		await wait_until(func() -> bool: return clinic.care != null, 4.0, id + " to reach the table")
		equal(clinic.current, id, "who is on the table")
		await _treat(clinic, id)
		await wait_until(func() -> bool: return clinic.current.is_empty(), 14.0, id + " to be put to bed")
		check(id in clinic.mended, id + " is not written down as mended")
		check(beds._toys.has(id), id + " has no bed")
		check((beds.get_node("Chart" + id.capitalize()) as Document).visible, id + " has no chart")
	check(clinic.is_doctor, "no diploma")
	check(there.remarks().size() > 0, "nothing on the visitor's chart")
	check(clinic.signature.size() > 0, "the cast was not signed")
	var state: Variant = JSON.parse_string(JSON.stringify(clinic.capture()))
	clinic.restore({})
	equal(clinic.mended.size(), 0, "mended after a fresh start")
	equal(beds._toys.size(), 0, "in bed after a fresh start")
	clinic.restore(state)
	equal(clinic.mended.size(), 8, "mended after loading")
	equal(beds._toys.size(), 8, "in bed after loading")
	clinic.call_next()
	equal(clinic.mended.size(), 0, "mended after starting the round again")
	station.leave()


## Works each treatment with the same calls the mouse and keys make.
func _treat(clinic: HospitalChildrenClinic, id: String) -> void:
	var care := clinic.care
	match id:
		"bear":
			var eyes := care as HospitalChildrenCareButton
			eyes.try_on(4)
			await wait_until(func() -> bool: return not eyes.is_busy, 6.0, "the wrong button to come off")
			check(not eyes.is_done, "the wrong eye was good enough")
			eyes.try_on(HospitalChildrenCareButton.RIGHT)
		"soldier":
			var heat := care as HospitalChildrenCareTemperature
			for i: int in 8:
				heat.step(1 if i % 2 else -1)
			equal(heat.stage, HospitalChildrenCareTemperature.Stage.PLACE, "after shaking")
			heat.press(true, true)
			await wait_until(func() -> bool: return heat.stage == HospitalChildrenCareTemperature.Stage.READ, 12.0, "the reading")
			heat._read(72.0)
			heat.press(true, true)
		"rabbit":
			var seam := care as HospitalChildrenCareSew
			for i: int in HospitalChildrenCareSew.STITCHES:
				seam.press(true, false)
				await wait_until(func() -> bool: return seam.sewn == i + 1, 2.0, "a stitch")
			seam.press(true, false)
		"elephant":
			var squeak := care as HospitalChildrenCareSqueak
			squeak.press_at(Vector3(0, 0.3, -0.05))
			await wait_until(func() -> bool: return squeak._is_free, 3.0, "the wrong place")
			squeak.press_at(HospitalChildrenCareSqueak.SPOTS[squeak.hidden_in])
		"duck":
			var key := care as HospitalChildrenCareWind
			for i: int in HospitalChildrenCareWind.TURNS:
				key.press(true, false)
				await wait_until(func() -> bool: return key.turns == i + 1, 2.0, "a turn")
		"giraffe":
			var plaster := care as HospitalChildrenCarePlaster
			plaster.press(true, true)
			await wait_until(func() -> bool: return plaster.stage == HospitalChildrenCarePlaster.Stage.WIND, 4.0, "her head to come up")
			plaster.press(true, true)
			await wait_until(func() -> bool: return plaster.stage == HospitalChildrenCarePlaster.Stage.SIGN, 14.0, "the plaster to set")
			plaster.toy.cast.draw(Vector2(0.1, 0.4), 0, true)
			plaster.toy.cast.draw(Vector2(0.14, 0.6), 0)
			plaster.press(true, false)
		"owl":
			var glue := care as HospitalChildrenCareGlue
			for i: int in 3:
				glue.press(true, false)
			glue.press(true, false)
			await get_tree().create_timer(2.0).timeout
			glue.press(false, false) # Let go too soon.
			await get_tree().create_timer(0.3).timeout
			check(not glue.is_done, "it set too quickly")
			glue.press(true, false)
		"dog":
			var coat := care as HospitalChildrenCareCoat
			coat.press(true, false)
			await wait_until(func() -> bool: return coat.is_measured and not coat._is_busy, 4.0, "the tape")
			coat.try_on(0)
			await wait_until(func() -> bool: return not coat._is_busy, 4.0, "the hat to come off")
			coat.try_on(2)
	await wait_until(func() -> bool: return not is_instance_valid(care) or care.is_done, 14.0, id + " to be mended")


func test_hospital_children_plaster() -> void:
	var bench := await _go_to("ChildrenPlaster", Vector3(0.2, 0, 1.0)) as HospitalChildrenPlaster
	if bench == null:
		return
	for i: int in 2:
		var place := bench.get_node(["Station", "OwnStation"][i]) as PropStation
		await use(place, "arm %d" % i)
		equal(bench.which, i, "which arm")
		bench.dip()
		await wait_until(func() -> bool: return bench.stage == HospitalChildrenPlaster.Stage.WIND, 4.0, "a wet roll")
		bench._is_held = true
		await wait_until(func() -> bool: return bench.stage == HospitalChildrenPlaster.Stage.SIGN, 12.0, "the cast to set")
		bench._casts[i].draw(Vector2(0.95, 0.3), 1, true)
		bench._casts[i].draw(Vector2(0.03, 0.5), 1)
		place.leave()
		await physics_frames(5)
	check(Hospital.of(bench).remarks().size() > 0, "the cast is not on the visitor's chart")
	var state: Variant = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.restore({})
	check(not bench.is_cast[0], "a cast after a fresh start")
	bench.restore(state)
	check(bench.is_cast[0] and bench.is_cast[1], "no casts after loading")
	equal(bench._casts[1].strokes.size(), 1, "strokes after loading")


func test_hospital_children_nursery() -> void:
	var bed := await _go_to("ChildrenBassinet2", Vector3(0, 0, -0.9)) as HospitalChildrenBassinet
	if bed == null:
		return
	var hold := bed._hold
	await use(hold, "the hedgehog")
	equal(HospitalChildrenBassinet.carried(bed), "hedgehog", "who is carried")
	equal(bed.who, "", "who is left")
	equal(bed.capture(), "hedgehog", "a carried newborn is home again next time")
	var scale := _prop("ChildrenScale") as HospitalChildrenScale
	scale._use(game.player)
	equal(snappedf(scale.pounds, 0.01), 0.88, "his weight")
	scale._use(game.player)
	equal(HospitalChildrenBassinet.carried(bed), "hedgehog", "who comes off the scale")
	hold.use(game.player)
	equal(bed.who, "hedgehog", "who is in bed again")
	equal(HospitalChildrenBassinet.carried(bed), "", "who is still carried")
	bed.rock()
	_prop("ChildrenMobile").call(&"wind")
	var light := _prop("ChildrenNightLight")
	light.call(&"set_on", true)
	await get_tree().create_timer(3.0).timeout
	check(int(_prop("ChildrenMobile").get(&"_note")) > 1, "the lullaby does not play")
	check((light.get(&"_sky") as Node3D).visible, "no stars on the ceiling")
	light.call(&"restore", JSON.parse_string(JSON.stringify(light.call(&"capture"))))
	check(bool(light.get(&"is_on")), "the night-light forgot")
	var chair := _prop("ChildrenRocker").find_children("*", "Seat", true, false)[0] as Seat
	chair.use(game.player)
	await get_tree().create_timer(1.5).timeout
	check(float(_prop("ChildrenRocker").get(&"_swing")) > 0.2, "the chair does not rock")
	game.player.stand()


func test_hospital_children_play() -> void:
	var blocks := await _go_to("ChildrenBlocks", Vector3(0, -0.5, 1.2)) as HospitalChildrenBlocks
	if blocks == null:
		return
	var station := blocks.get_node(^"Station") as PropStation
	station.use(game.player)
	for i: int in 3: # Straight down the middle.
		blocks.set_process(false)
		blocks._next.position.x = 0.0
		blocks.drop()
		await wait_until(func() -> bool: return not blocks._is_busy, 3.0, "a block to land")
	equal(blocks.tower.size(), 3, "blocks in the tower")
	blocks._next.position.x = 0.1
	blocks.drop()
	await wait_until(func() -> bool: return not blocks._is_busy, 5.0, "the crash")
	equal([blocks.tower.size(), blocks.best], [0, 3], "after a crooked block")
	station.leave()
	_prop("ChildrenTrain").call(&"wind")
	_prop("ChildrenBowl").call(&"feed")
	var before := float(_prop("ChildrenTrain").get(&"gone"))
	var book := _prop("ChildrenBook") as HospitalChildrenBook
	(book.get_node(^"Station") as PropStation).use(game.player)
	for i: int in 3:
		check(await book.turn(1), "page %d does not turn" % i)
	check(not await book.turn(1), "more pages than there are")
	game.player.station.leave()
	check(absf(float(_prop("ChildrenTrain").get(&"gone")) - before) > 0.05, "the train stands still")


func test_hospital_children_ivy_grows_no_taller() -> void:
	var board := await _go_to("ChildrenGrowth", Vector3(0.3, 0, 1.2)) as HospitalChildrenGrowth
	if board == null:
		return
	board.measure()
	await get_tree().create_timer(0.8).timeout
	check(board._yours.visible, "you are not on the board")
	var before := board.ivy
	await look_at_point(board.to_global(Vector3(0.3, 1.1, 0)))
	await get_tree().create_timer(22.0).timeout
	equal(board.ivy, before, "marks while somebody looks")
	game.player.place(game.floors.floor_root.to_global(Vector3(12.0, 0.02, -11.0)), -PI / 2.0, 0.0)
	await wait_until(func() -> bool: return board.ivy == before + 1, 6.0, "another mark")
	board.restore(JSON.parse_string(JSON.stringify(board.capture())))
	equal(board.ivy, before + 1, "marks after loading")


func _go_to(id: String, from: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	var found := _prop(id)
	check(found != null, id + " is missing")
	if found == null:
		return null
	game.player.place(found.to_global(from) + Vector3.UP * 0.02)
	await settle()
	return found


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
