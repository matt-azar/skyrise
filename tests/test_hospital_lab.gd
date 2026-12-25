extends TestSuite
## Miss Vale's laboratory at Hale Memorial, used the way a visitor would.

const LAB := "Generated/Props/Lab"


func _go() -> bool:
	await start_game()
	await game.floors.load_floor(39)
	game.elevator.place_at(39)
	await settle()
	return game.floors.floor_root != null


func _prop(id: String) -> Node:
	return game.floors.floor_root.get_node_or_null(NodePath(LAB + id))


func _stand(x: float, z: float) -> void:
	game.player.place((game.floors.floor_root as Node3D).to_global(Vector3(x, 0.02, z)))
	await physics_frames(3)


## What a prop keeps, after a trip through a save file.
func _saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func test_hospital_lab_blood_types() -> void:
	if not await _go():
		return
	var blood := _prop("Blood") as HospitalLabBlood
	var hospital := Hospital.of(blood)
	await _stand(18.7, -4.4)
	for i: int in blood.ids.size():
		blood.choose(i)
		var who := blood.who()
		blood.begin_test()
		await blood.add_serum(0)
		await blood.add_serum(1)
		await blood.add_blood()
		if not await wait_until(func() -> bool: return blood.step == HospitalLabBlood.Step.ROCK, 6.0, "the plate is ready to rock"):
			return
		blood.rock(100.0)
		var right := 3
		if blood.clumps(0) or blood.clumps(1):
			right = 2 if blood.clumps(0) and blood.clumps(1) else (0 if blood.clumps(0) else 1)
		check(not blood.answer((right + 1) % 4), "a wrong letter is only a hint")
		check(blood.answer(right), "the right letter for " + who)
	equal(blood.done.size(), blood.ids.size(), "tubes on the list")
	check(hospital.chart().has("blood"), "the visitor's own is on the chart")
	var saved: Dictionary = _saved(blood)
	blood.restore({})
	equal(blood.done.size(), 0, "an empty save")
	blood.restore(saved)
	equal(blood.done.size(), blood.ids.size(), "tubes after loading")


func test_hospital_lab_cardiogram() -> void:
	if not await _go():
		return
	var heart := _prop("Heart") as HospitalLabHeart
	await _stand(17.35, -4.3)
	await use(heart.get_node("Station") as Interactable, "the cardiogram's chair")
	heart.set_process(false)
	heart.start()
	for i: int in 2000:
		if heart.step != HospitalLabHeart.Step.RUNNING:
			break
		heart.advance(0.05)
	equal(heart.step, HospitalLabHeart.Step.DONE, "the strip is finished")
	check(heart.findings().begins_with("Normal"), "a normal tracing: " + heart.findings())
	heart.tear()
	equal(heart.strips.size(), 1, "strips on the wall")
	check(Hospital.of(heart).chart().has("heart"), "it is on the chart")
	press(&"leave")
	await physics_frames(3)
	heart.restore(_saved(heart))
	equal(heart.strips.size(), 1, "strips after loading")


func test_hospital_lab_microscope() -> void:
	if not await _go():
		return
	var scope := _prop("Microscope") as HospitalLabMicroscope
	await _stand(18.7, -7.2)
	await use(scope.get_node("Station") as Interactable, "the microscope")
	for i: int in 10:
		scope.put_in(i)
		scope.sharpen()
		check(scope.softness() < 0.05, "slide %d can be made sharp" % i)
		await physics_frames(1)
	scope.photograph()
	check(scope.prints.size() > 0, "a photograph on the board")
	press(&"leave")
	await physics_frames(3)
	scope.restore(_saved(scope))
	check(scope.prints.size() > 0, "the photograph after loading")


func test_hospital_lab_cabbage_makes_seven_colors() -> void:
	if not await _go():
		return
	var cabbage := _prop("Cabbage") as HospitalLabCabbage
	await _stand(11.5, -7.7)
	for turn: int in 60:
		if not cabbage.rack.has(false):
			break
		if cabbage.filled == 0:
			cabbage.pour(1)
			await get_tree().create_timer(2.0).timeout
		if cabbage.filled == 0:
			check(false, "the glass fills with cabbage water")
			return
		if not cabbage.rack[cabbage.shade()]:
			cabbage.fill_tube()
			await get_tree().create_timer(0.8).timeout
			continue
		var wanted := cabbage.rack.find(false)
		cabbage.pour(0 if wanted < cabbage.shade() else 2)
		await get_tree().create_timer(2.0).timeout
	check(not cabbage.rack.has(false), "seven colors: %s" % [cabbage.rack])
	cabbage.restore(_saved(cabbage))
	check(not cabbage.rack.has(false), "seven colors after loading")


func test_hospital_lab_centrifuge_wants_balance() -> void:
	if not await _go():
		return
	var spin := _prop("Centrifuge") as HospitalLabCentrifuge
	await _stand(12.7, -4.8)
	spin.restore({})
	for i: int in 6:
		if spin.tubes[i]:
			spin.tubes[i] = false
	spin.tubes[0] = true
	check(not spin.is_balanced(), "one tube is not balanced")
	spin.tubes[3] = true
	check(spin.is_balanced(), "two across are")
	spin.tubes[3] = false
	spin.tubes[2] = true
	spin.tubes[4] = true
	check(spin.is_balanced(), "three evenly round are")
	spin.start()
	await wait_until(func() -> bool: return spin.runs == 1, 12.0, "it runs")
	await wait_until(func() -> bool: return spin.step == HospitalLabCentrifuge.Step.OPEN, 20.0, "it opens again")
	check(spin.parted[0], "the tubes are parted")


func test_hospital_lab_small_things() -> void:
	if not await _go():
		return
	var board := _prop("Blackboard") as HospitalLabBlackboard
	board.write("9")
	check(not board.mended, "a wrong answer mends nothing")
	board.wipe()
	for digit: String in String(HospitalLabBlackboard.SUMS[board.sum][2]).split(""):
		board.write(digit)
	check(board.mended, "the sum is right")
	board.restore(_saved(board))
	check(board.mended, "the sum after loading")
	board.next_sum()
	check(not board.mended, "another sum")
	var icebox := _prop("Icebox")
	icebox.call(&"swing", true)
	var pig := _prop("Pym")
	await _stand(12.75, -3.9)
	var lettuce: Interactable
	for thing: Interactable in icebox.find_children("*", "Interactable", true, false):
		if thing.prompt.contains("lettuce"):
			lettuce = thing
	check(lettuce != null, "lettuce in the icebox")
	if lettuce != null:
		lettuce.use(game.player)
		check(Hands.has(pig, "hospital_lab_lettuce"), "a leaf in the hand")
		pig.call(&"_touch", game.player)
		equal(pig.get(&"leaves"), 1, "leaves eaten")
	var cultures := _prop("Incubator") as HospitalLabIncubator
	cultures.choose(1)
	cultures.examine()
	check(cultures.read[1], "the dish is read")
	cultures.restore(_saved(cultures))
	check(cultures.read[1], "the reading after loading")
	var chroma := _prop("Chroma")
	chroma.call(&"use")
	await wait_until(func() -> bool: return float(chroma.get(&"climb")) >= 1.0, 40.0, "the ink climbs")
	chroma.call(&"use")
	equal((chroma.get(&"hung") as Array).size(), 1, "strips hung")
	var cooker := _prop("Autoclave")
	cooker.call(&"_use")
	await wait_until(func() -> bool: return float(cooker.get(&"pressure")) >= 1.0, 60.0, "the bell rings")
	cooker.call(&"_use")
	await get_tree().create_timer(3.0).timeout
	for id: String in ["Blood", "Heart", "Microscope", "Cabbage", "Still", "Centrifuge", "Incubator", "Icebox", "Pym", "Autoclave", "Blackboard", "Recorder", "Chroma", "Balance", "Lamp", "BenchSink", "BenchStill", "BenchDesk", "BenchIslandS"]:
		var prop := _prop(id)
		check(prop != null, "no " + id)
		if prop != null:
			prop.call(&"restore", _saved(prop))
