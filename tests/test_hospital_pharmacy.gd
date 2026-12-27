extends TestSuite
## Mr. Lindqvist's pharmacy at Hale Memorial, used the way a visitor would.


func _go() -> bool:
	await start_on(39)
	await settle()
	return game.floors.floor_root != null


func _prop(id: String) -> Node:
	return game.floors.floor_root.get_node_or_null(NodePath("Generated/Props/Pharmacy" + id))


## Stands on the floor at a place on the plan.
func _stand(x: float, z: float) -> void:
	game.player.place((game.floors.floor_root as Node3D).to_global(Vector3(x, 0.02, z)))
	await physics_frames(3)


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await physics_frames(2)


func test_hospital_pharmacy_system_has_one_place_for_everything() -> void:
	var by_cell: Dictionary[int, Array] = {}
	for thing: Dictionary in HospitalPharmacy.data().things:
		var cell := int(thing.color) * 3 + int(thing.row)
		if not by_cell.has(cell):
			by_cell[cell] = []
		by_cell[cell].append(String(thing.name))
	equal(by_cell.size(), 15, "shelves with things for them")
	for cell: int in by_cell:
		var names: Array = by_cell[cell]
		equal(names.size(), 3, "things for a shelf")
		check(names[0] != names[1] and names[1] != names[2] and names[0] != names[2], "one name twice on shelf %d" % cell)
	equal(HospitalPharmacy.data().drawers.size(), 105, "drawers")
	for id: String in Hospital.data().medicines:
		for part: String in Hospital.medicine(id).parts:
			var is_there := false
			for jar: Dictionary in HospitalPharmacy.data().jars:
				is_there = is_there or jar.part == part
			for drawer: Dictionary in HospitalPharmacy.data().drawers:
				is_there = is_there or String(drawer.name).to_lower() == part
			check(is_there, "no drawer or jar of " + part)
		check((HospitalPharmacy.data().tastes as Dictionary).has(id), "no taste for " + id)


func test_hospital_pharmacy_sorting() -> void:
	if not await _go():
		return
	var wall := _prop("Wall") as HospitalPharmacyWall
	var delivery := _prop("Delivery") as HospitalPharmacyDelivery
	equal(wall.order().size(), 30, "things delivered")
	await _stand(2.4, 13.1)
	await use(delivery._handles[0], "the first crate")
	var tray := Hands.of(game.player).item as HospitalPharmacyTray
	if tray == null:
		check(false, "no tray")
		return
	equal(tray.things.size(), 6, "things on the tray")
	equal(delivery.inside(0).size(), 0, "things left in the crate")
	var second: String = tray.things[1]
	tray.on_use.call(game.player)
	equal(tray.things[0], second, "the thing in front after turning the tray")
	# A wrong place is allowed, and can be undone.
	var home := wall.home_of(second)
	var wrong := home ^ 1
	await _stand(6.2, 11.98 + HospitalPharmacyWall.place_at(wrong).x)
	await use(wall._handles[wrong], "the wrong place")
	equal(wall.stands[wrong], second, "what stands in the wrong place")
	equal(wall.homes(), 0, "things at home")
	await use(wall._handles[wrong], "the wrong place again")
	equal(tray.things.size(), 6, "things back on the tray")
	await use(wall._handles[home], "the right place")
	equal(wall.homes(), 1, "things at home")
	# Saved, and what was on the tray is back in the crates.
	var saved: Variant = JSON.parse_string(JSON.stringify(wall.capture()))
	Hands.of(game.player).discard()
	wall.restore(saved)
	delivery.refresh()
	equal(wall.homes(), 1, "things at home after restoring")
	equal(delivery.inside(0).size(), 5, "things in the first crate after restoring")
	for id: String in wall.order():
		if not id in wall.stands:
			wall.put(id, wall.home_of(id))
	check(wall.is_done(), "the wall is not done")
	equal(wall.finished, 1, "deliveries finished")
	await get_tree().create_timer(2.5).timeout
	check(wall._light.min() > 0.99, "some of the wall stayed dark")
	var before := wall.order().duplicate()
	await _stand(0.2, 12.0)
	await _stand(4.62, 13.1)
	await use(delivery._docket, "the docket")
	await _stand(-6.0, 13.0)
	look_at_point(game.player.global_position + Vector3(-3, 1.5, 0))
	await wait_until(func() -> bool: return wall.delivery == 1, 8.0, "the next delivery")
	equal(wall.homes(), 0, "things on the wall")
	check(wall.order() != before, "the same delivery came again")


func test_hospital_pharmacy_drawers() -> void:
	if not await _go():
		return
	var drawers := _prop("Drawers") as HospitalPharmacyDrawers
	var bark := drawers.find("lavender")
	await _stand(4.55 + HospitalPharmacyDrawers.middle(bark).x, 10.35)
	look_at_point(drawers.to_global(HospitalPharmacyDrawers.middle(bark)))
	await physics_frames(3)
	equal(drawers.aimed_at(game.player), bark, "the drawer looked at")
	await press(&"interact")
	check(drawers.is_open(bark), "the drawer is shut")
	await get_tree().create_timer(0.6).timeout
	await press(&"interact")
	check(not drawers.is_open(bark), "the drawer is still open")
	for drawer: int in 105: # Every one opens, whatever it holds.
		drawers.open(drawer, false)
	equal(drawers._open.size(), 3, "drawers open at once")
	var saved: Variant = JSON.parse_string(JSON.stringify(drawers.capture()))
	drawers.restore(saved)
	equal(drawers._open.size(), 3, "drawers open after restoring")


## Goes through the bench's steps with real keys.
func _make(bench: HospitalPharmacyBench) -> void:
	for turn: int in 12:
		var step := bench.now()
		var at := bench.at
		match step:
			"weigh":
				var want := int(bench.steps()[at][2])
				bench.set_weight(2 if want >= 3 else want - 1, true)
				if want == 4:
					bench.set_weight(0, true)
				Input.action_press(&"fire")
				await wait_until(func() -> bool: return bench._load >= want - 0.08, 8.0, "a measure in the pan")
				Input.action_release(&"fire")
				await physics_frames(2)
				check(absf(bench._load - want) < 0.35, "poured %s instead of %d" % [bench._load, want])
				check(bench._station.hint.contains("pans are level"), "no word that the pans are level")
				await press(&"forward")
			"pour":
				var want := float(bench.steps()[at][2])
				Input.action_press(&"fire")
				await wait_until(func() -> bool: return bench._load >= want - 0.08, 12.0, "a measure in the glass")
				Input.action_release(&"fire")
				await physics_frames(2)
				check(bench._enough, "no word that the line is reached")
				await press(&"forward")
			"grind", "stir":
				await _hold(&"fire", 9.0)
			"press":
				for i: int in 6:
					bench.press()
					await get_tree().create_timer(0.6).timeout
			"fold":
				for i: int in 9:
					bench.fold()
					await get_tree().create_timer(0.7).timeout
			"spread":
				for i: int in 12:
					await press(&"left" if i % 2 == 0 else &"right")
			"bottle":
				await _hold(&"fire", 3.2)
				for i: int in 3:
					await press(&"fire")
		if step in ["press", "fold", "spread", "bottle"]:
			await wait_until(func() -> bool: return bench.job.is_empty(), 4.0, "the end of " + step)
			return
		if not await wait_until(func() -> bool: return bench.at > at and not bench._busy, 4.0, "the step after " + step):
			return
		await get_tree().create_timer(0.7).timeout


func test_hospital_pharmacy_visitors_own_prescription() -> void:
	if not await _go():
		return
	var hospital := Hospital.of(_prop("Counter"))
	hospital.record("heart", "62 beats per minute, regular")
	equal(HospitalPharmacy.visitors_own(hospital), "chamomile", "what the heart asks for")
	var counter := _prop("Counter") as HospitalPharmacyCounter
	var bench := _prop("Bench") as HospitalPharmacyBench
	var drawers := _prop("Drawers") as HospitalPharmacyDrawers
	await _stand(-0.72, 10.1)
	await use(counter._clip, "the visitor's clip")
	equal(HospitalThings.carried(counter, "hospital_rx"), "chamomile", "the prescription in hand")
	await _stand(3.55, 13.6)
	await use(bench._bench, "the bench")
	equal(bench.job, "chamomile", "what is pinned up")
	equal(bench.missing().size(), 3, "parts still wanted")
	for part: String in ["chamomile", "orange flower"]:
		var drawer := drawers.find(part)
		await _stand(4.55 + HospitalPharmacyDrawers.middle(drawer).x, 10.35)
		look_at_point(drawers.to_global(HospitalPharmacyDrawers.middle(drawer)))
		await physics_frames(3)
		await press(&"interact")
		await get_tree().create_timer(0.6).timeout
		await press(&"interact")
	var jars := _prop("Jars")
	var water := jars.get_node(^"DistilledWater") as Interactable
	await _stand(water.global_position.x, 10.3)
	await use(water, "the jar of water")
	equal((Hands.of(game.player).item as HospitalPharmacyParts).parts.size(), 3, "parts in the dish")
	await _stand(3.55, 13.6)
	await use(bench._bench, "the bench with the parts")
	check(bench._station.in_use(), "the work did not begin")
	await get_tree().create_timer(0.8).timeout
	await _make(bench)
	equal(HospitalThings.carried(bench, "hospital_pharmacy_plain"), "chamomile", "what was made")
	var machine := _prop("Typewriter") as HospitalPharmacyTypewriter
	machine._station.use(game.player)
	for i: int in 200:
		if machine._station.in_use():
			machine.type_next()
	equal(HospitalThings.carried(bench, "hospital_medicine"), "chamomile", "the labeled medicine")
	check(not hospital.result("medicine").is_empty(), "nothing on the chart")
	(Hands.of(game.player).item as Held).on_use.call(game.player)
	check(hospital.has_node(^"Wonder"), "nothing happened")
	check(Hands.of(game.player).item == null, "the medicine is still there")
	await physics_frames(5)


func test_hospital_pharmacy_makes_every_form() -> void:
	if not await _go():
		return
	var bench := _prop("Bench") as HospitalPharmacyBench
	for id: String in ["charcoal", "willow", "camphor"]:
		bench.pin_up(id)
		var parts: Array[String] = []
		for part: String in Hospital.medicine(id).parts:
			parts.append(part)
		bench.lay_out(parts)
		var saved: Variant = JSON.parse_string(JSON.stringify(bench.capture()))
		bench.restore(saved)
		equal(bench.job, id, "the job after restoring")
		equal(bench.missing().size(), 0, "parts missing after restoring")
		await _stand(3.55, 13.6)
		await use(bench._bench, "the bench")
		await get_tree().create_timer(0.8).timeout
		await _make(bench)
		equal(HospitalThings.carried(bench, "hospital_pharmacy_plain"), id, "what was made")
		Hands.of(game.player).discard()


func test_hospital_pharmacy_hatch_and_the_rest() -> void:
	if not await _go():
		return
	var counter := _prop("Counter") as HospitalPharmacyCounter
	await _stand(-0.42, 10.1)
	await use(counter._spiked, "the spike")
	check(not HospitalThings.carried(counter, "hospital_rx").is_empty(), "nothing on the spike")
	Hands.of(game.player).discard()
	var out := _prop("Out") as HospitalPharmacyOut
	Hands.of(game.player).take(HospitalThings.make("hospital_medicine:iron"))
	await _stand(-2.35, 10.2)
	await use(out._handles[5], "bed 6")
	equal(out.out.get("6", ""), "iron", "what stands in bed 6's place")
	var globe := _prop("GlobeWest") as HospitalPharmacyGlobe
	var was := globe.mixture()
	globe._drop(game.player, 2)
	check(not globe.mixture().is_equal_approx(was), "yellow changed nothing")
	var machine := _prop("Typewriter") as HospitalPharmacyTypewriter
	machine._station.use(game.player)
	for letter: String in "me":
		machine.type(letter)
	machine.take_label()
	await _stand(-6.4, 13.0)
	look_at_point((game.floors.floor_root as Node3D).to_global(Vector3(-7.9, 1.5, 13.0)))
	await physics_frames(2)
	machine.stick(game.player)
	equal(machine.stuck.size(), 1, "labels put up")
	machine.restore(JSON.parse_string(JSON.stringify(machine.capture())))
	equal(machine.stuck.size(), 1, "labels after restoring")
	var island := _prop("Island")
	var drawer := island.get_node(^"..").find_child("Drawer13", true, false) as Interactable
	await _stand(drawer.global_position.x - (game.floors.floor_root as Node3D).global_position.x, 12.9)
	await use(drawer, "a drawer of the island")
	check(bool(island.call("is_open", 13)), "the island's drawer is shut")
	var ladder := _prop("Ladder")
	var station := ladder.get_node(^"Carriage/Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.6).timeout
	await _hold(&"forward", 1.2)
	check(float(ladder.get("height")) > 2.3, "nobody got up the ladder")
	await press(&"leave")
	await physics_frames(5)
	check(game.player.station == null, "still on the ladder")
