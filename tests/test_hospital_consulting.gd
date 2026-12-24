extends TestSuite
## Dr. Farrow's consulting room: five tests done the way a visitor would, the
## stethoscope, and what is behind the liver.

var _hospital: Hospital


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(39)
	game.elevator.place_at(39)
	_hospital = Hospital.of(game.player)


func _thing(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + ("consulting_" + id).to_pascal_case()) as Prop


func _station(id: String) -> PropStation:
	return _thing(id).get_node(^"Station") as PropStation


func _stand(at: Vector3, yaw := 0.0, pitch := 0.0) -> void:
	game.player.place(game.floors.floor_root.global_position + at + Vector3(0, 0.02, 0), yaw, pitch)
	await settle()


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "nothing says '%s' on %s" % [prompt, prop.name])
	return null


func _held() -> String:
	var item := Hands.of(game.player).item
	return String(item.id) if item != null else ""


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _leave() -> void:
	if game.player.station != null:
		game.player.station.leave()
	await _wait(0.6)


func test_hospital_consulting_reach() -> void:
	await _enter()
	for spot: Array in [
		[Vector3(17.2, 0, -1.6), "eyes", "Sit for the eye test"], [Vector3(12.3, 0, 3.9), "hearing", "Sit in the booth"], [Vector3(9.4, 0, 1.6), "reflexes", "Test your reflexes"],
		[Vector3(9.3, 0, 1.4), "reflexes", "Take the reflex hammer"], [Vector3(18.75, 0, 4.7), "pressure", "Take your blood pressure"], [Vector3(14.05, 0, 4.5), "measure", "Step on the scale"], [Vector3(14.5, 0, 4.8), "heights", "Read the marks"],
		[Vector3(9.3, 0, -0.3), "hook", "Take the stethoscope"], [Vector3(9.3, 0, -0.8), "telephone", "Pick up the telephone"], [Vector3(9.3, 0, -1.5), "sink", "Turn on the tap"], [Vector3(9.4, 0, 0.4), "cabinet", "Open the cabinet"],
		[Vector3(18.0, 0, 0.6), "desk", "Write a prescription"], [Vector3(18.4, 0, 0.4), "desk", "Open the drawer"], [Vector3(16.4, 0, 1.1), "recorder", "Play Dr. Farrow"], [Vector3(16.3, 0, 2.3), "jar", "Take a lollipop"], [Vector3(16.3, 0, 1.6), "pipes", "Take a pipe"], [Vector3(18.0, 0, 0.7), "dish", "Look in the dish"],
		[Vector3(13.8, 0, 0.7), "torso", "Take him apart"], [Vector3(15.9, 0, 0.6), "globe", "Spin the globe"], [Vector3(14.9, 0, 0.7), "shelves", "Take down a book"],
		[Vector3(18.4, 0, 3.6), "skeleton", "Shake his hand"], [Vector3(18.4, 0, 3.5), "skeleton", "Move his left arm"], [Vector3(18.4, 0, 3.5), "skeleton", "Turn his head"], [Vector3(18.4, 0, 3.5), "skeleton", "Bend his knee"],
		[Vector3(16.3, 0, 4.2), "couch", "Lie down"], [Vector3(17.4, 0, 3.9), "curtain_front", "Draw the curtain"], [Vector3(14.9, 0, 4.4), "curtain_side", "Open the curtain"], [Vector3(18.9, 0, 0.3), "light_box", "Switch on"], [Vector3(9.3, 0, 4.9), "coats", "Look in the pockets"], [Vector3(18.8, 0, 2.7), "radiator", "Turn the valve"],
	]:
		await _stand(spot[0])
		var seen := false
		for node: Node in _thing(spot[1]).find_children("*", "Interactable", true, false):
			var wanted := node as Interactable
			if wanted.prompt.begins_with(spot[2]):
				await look_at_point((wanted.get_child(0) as Node3D).global_position)
				if game.player.target == wanted:
					seen = true
					break
		check(seen, "from %s nobody can use '%s' on %s. They see %s" % [spot[0], spot[2], spot[1], game.player.target.prompt if game.player.target != null else "nothing"])


func test_hospital_consulting_eyes() -> void:
	await _enter()
	await _stand(Vector3(17.2, 0, -1.6))
	var eyes := _thing("eyes") as HospitalConsultingEyes
	var chart := game.get_tree().get_first_node_in_group(HospitalConsultingChart.GROUP) as HospitalConsultingChart
	await use(_station("eyes"), "the eye chair")
	await wait_until(func() -> bool: return eyes.phase == &"lenses", 6.0, "the lenses")
	for i: int in HospitalConsultingEyes.ROUNDS: # Look through both and keep the better one.
		var off: Array[float] = [0.0, 0.0]
		for lens: int in 2:
			eyes.look_through(lens + 1)
			off[lens] = absf(eyes._blur.power)
		eyes.look_through(1 if off[0] < off[1] else 2)
		await press(&"fire")
	check(absf(eyes.power - eyes.wanted) < 0.3, "careful choices left it %.2f out" % (eyes.power - eyes.wanted))
	equal(eyes.phase, &"letters", "after the lenses")
	for i: int in HospitalConsultingEyes.FEET.size():
		await press([&"right", &"forward", &"left", &"back"][chart.shown_way])
	equal(eyes.smallest, 15, "every E read")
	await wait_until(func() -> bool: return eyes.phase == &"plates", 4.0, "the plates")
	for i: int in 3:
		eyes.answer_plate(HospitalConsultingEyes.RIGHT[i])
	await wait_until(func() -> bool: return eyes.phase == &"last", 12.0, "the last line")
	check(_hospital.result("eyes").begins_with("20/15"), "the chart says " + _hospital.result("eyes"))
	check(_hospital.result("eyes").length() <= 60, "too long for the chart")
	await _leave()
	check(not Captions.is_asking(eyes), "answers stayed on the screen")
	# Bad choices are kind too, and leaving at any moment is fine.
	_station("eyes").use(game.player)
	await _wait(1.0)
	await _leave()
	equal(eyes.phase, &"", "left early")


func test_hospital_consulting_hearing() -> void:
	await _enter()
	await _stand(Vector3(12.3, 0, 3.9))
	var booth := _thing("hearing") as HospitalConsultingHearing
	await use(_station("hearing"), "the booth")
	await wait_until(func() -> bool: return booth.phase == &"tones", 8.0, "the first tone")
	while booth.phase == &"tones": # Hears everything but the faintest.
		await get_tree().process_frame
		if booth.is_sounding and booth.level < 3 and not booth._pressed_now:
			booth.press_button()
	equal(booth.heard, [3, 3, 3, 3, 3, 3, 3, 3, 3, 3] as Array[int], "tones heard")
	check(_hospital.result("hearing").contains("30 of 40"), "the chart says " + _hospital.result("hearing"))
	await wait_until(func() -> bool: return booth.is_sounding, 14.0, "a tone with the machine off")
	await press(&"fire")
	await wait_until(func() -> bool: return _hospital.result("hearing").contains("didn't play"), 4.0, "the extra mark")
	await _leave()


func test_hospital_consulting_reflexes() -> void:
	await _enter()
	await _stand(Vector3(9.3, 0, 1.65))
	var table := _thing("reflexes") as HospitalConsultingReflexes
	await use(_station("reflexes"), "the chronoscope")
	await wait_until(func() -> bool: return table.phase == &"armed", 8.0, "the first try")
	table.press_key()
	equal(table.times.size(), 0, "too soon counts for nothing")
	for i: int in HospitalConsultingReflexes.TRIES:
		await wait_until(func() -> bool: return table.phase == &"lit", 12.0, "the lamp")
		await _wait(0.2)
		await press(&"fire")
		equal(table.times.size(), i + 1, "tries")
	check(table.times[0] > 0.1 and table.times[0] < 0.6, "it measured %.3f" % table.times[0])
	check(_hospital.result("reflexes").length() in range(10, 61), "the chart says " + _hospital.result("reflexes"))
	await _leave()
	await use(_handle(table, "Take the reflex hammer"), "the hammer")
	equal(_held(), "hospital_hammer", "in the hand")
	Hands.of(game.player).item.on_use.call(game.player)
	await _wait(2.0)


func test_hospital_consulting_pressure() -> void:
	await _enter()
	await _stand(Vector3(18.75, 0, 4.7))
	var cuff := _thing("pressure") as HospitalConsultingPressure
	await use(_station("pressure"), "the cuff")
	while cuff.mercury < 165.0:
		await press(&"fire")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return cuff.mercury <= cuff.upper, 12.0, "the first beat")
	await press(&"extra")
	await wait_until(func() -> bool: return cuff.mercury <= cuff.lower, 12.0, "the last beat")
	await press(&"extra")
	Input.action_release(&"back")
	check(cuff.is_good(), "noted %s, beats from %.0f to %.0f" % [cuff.noted, cuff.upper, cuff.lower])
	check(_hospital.result("pressure").contains("good ear"), "the chart says " + _hospital.result("pressure"))
	await _leave()


func test_hospital_consulting_measure() -> void:
	await _enter()
	await _stand(Vector3(14.05, 0, 4.5))
	var scale := _thing("measure") as HospitalConsultingMeasure
	var empty := scale.weigh()
	Hands.of(game.player).take(HospitalConsultingStethoscope.new())
	check(scale.weigh() > empty, "what is carried weighs nothing")
	await use(_station("measure"), "the scale")
	for i: int in int(scale.weight / HospitalConsultingMeasure.NOTCH):
		await press(&"forward")
	scale.set_small(fmod(scale.weight, HospitalConsultingMeasure.NOTCH))
	await wait_until(func() -> bool: return scale.phase == &"weighed", 8.0, "the beam to float")
	await press(&"fire")
	await wait_until(func() -> bool: return scale.phase == &"done", 5.0, "the rod")
	check(_hospital.result("measure").begins_with("5 ft 11 in"), "the chart says " + _hospital.result("measure"))
	check(_hospital.result("measure").contains("stethoscope"), "it doesn't mention what was carried")
	await _leave()


func test_hospital_consulting_stethoscope() -> void:
	await _enter()
	var hook := _thing("hook")
	await _stand(Vector3(9.3, 0, -0.28))
	await use(_handle(hook, "Take the stethoscope"), "the hook")
	equal(_held(), "hospital_stethoscope", "in the hand")
	var tube := Hands.of(game.player).item as HospitalConsultingStethoscope
	await press(Hands.USE)
	check(tube.is_listening, "F does not listen")
	var heard: Dictionary = {}
	for place: Array in [
		[Vector3(12.6, 0, -1.3), Vector3(12.6, 1.6, -2.4), "lab"], [Vector3(9.6, 0, 4.9), Vector3(9.6, 1.5, 6), "xray"], [Vector3(9.0, 0, 4.95), Vector3(8.0, 1.5, 4.95), "lobby"], [Vector3(9.0, 0, -0.25), Vector3(8.0, 2.3, -0.5), "shaft"],
		[Vector3(18.7, 0, 1.6), Vector3(20, 1.9, 1.6), "window"], [Vector3(12, 0, 2), Vector3(12.9, 0, 2), "fair"], [Vector3(12, 0, 2), Vector3(12.1, 3.5, 2), "airport"], [Vector3(12, 0, 2), Vector3(12.05, 0, 2), "heart"],
		[Vector3(18.3, 0, 0.3), Vector3(18.28, 0.6, 1.35), "company"], [Vector3(15.95, 0, 0.6), Vector3(15.95, 1.2, -0.45), "sea"], [Vector3(9.3, 0, -1.5), Vector3(8.3, 0.8, -1.5), "pipes"], [Vector3(14.6, 0, 0.7), Vector3(14.6, 0.5, -0.3), "books"],
	]:
		await _stand(place[0])
		await look_at_point(game.floors.floor_root.global_position + place[1])
		tube._until = 0.0
		await settle()
		check(tube.hearing.ends_with(place[2]), "at %s it hears '%s' (%s), wanted %s" % [place[1], tube.hearing, tube.words, place[2]])
		heard[tube.words] = true
	check(heard.size() >= 10, "only %d things to hear" % heard.size())
	check(_hospital.remarks().any(func(line: Array) -> bool: return String(line[1]).begins_with("Listened")), "nothing on the chart about listening")
	await press(Hands.USE)
	check(not tube.is_listening, "it still listens")
	equal(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sounds.ROOM_BUS)), 0.0, "the room's loudness")
	await _stand(Vector3(9.3, 0, -0.28))
	await wait_until(func() -> bool: return (hook.find_children("*", "Interactable", true, false)[0] as Interactable).prompt.begins_with("Hang up"), 2.0, "the hook to want it back")
	await use(_handle(hook, "Hang up"), "the hook again")
	equal(_held(), "", "hung up")


func test_hospital_consulting_glasses() -> void:
	await _enter()
	await _stand(Vector3(13.8, 0, 0.7))
	var man := _thing("torso") as HospitalConsultingTorso
	await use(_station("torso"), "the plaster man")
	man.choose(3)
	check(not man.move_chosen(), "the liver came out through the front")
	man.choose(0)
	man.move_chosen()
	man.choose(3)
	man.move_chosen()
	await _wait(0.8)
	await press(&"fire")
	equal(_held(), "hospital_consulting_glasses", "behind the liver")
	var saved: Variant = JSON.parse_string(JSON.stringify(man.call(&"capture")))
	man.call(&"restore", saved)
	check(man.is_out[3] and man.glasses_gone and not man.is_out[1], "he forgot which pieces are out")
	await _stand(Vector3(18.0, 0, 0.7))
	var dish := _thing("dish")
	await wait_until(func() -> bool: return (dish.find_children("*", "Interactable", true, false)[0] as Interactable).prompt.begins_with("Put the glasses"), 2.0, "the dish")
	await use(_handle(dish, "Put the glasses"), "the dish")
	equal(_held(), "", "given back")
	equal(_hospital.memory.get("consulting_glasses"), "back", "remembered")


func test_hospital_consulting_prescription() -> void:
	await _enter()
	await _stand(Vector3(18.0, 0, 0.6))
	var desk := _thing("desk") as HospitalConsultingDesk
	var told: Array = []
	_hospital.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rx":
			told.append(about.medicine))
	await use(_station("desk"), "the pad")
	desk.choose(desk.order.find("abbott"))
	await press(&"fire")
	await wait_until(func() -> bool: return desk.is_written, 4.0, "the writing")
	await press(&"fire")
	equal(_held(), "hospital_rx:iron", "torn off")
	equal(told, ["iron"], "news")
	Hands.of(game.player).discard()
	_station("desk").use(game.player)
	desk.choose(desk.order.find("ivy"))
	desk.write()
	await wait_until(func() -> bool: return desk.is_written, 4.0, "a note for Ivy")
	await press(&"fire")
	equal(_held(), "", "there is no bottle for Ivy")
	await _leave()


func test_hospital_consulting_furniture() -> void:
	await _enter()
	var lionel := _thing("skeleton")
	lionel.call(&"move_arm", 0)
	lionel.call(&"shake")
	equal(int((lionel.call(&"capture") as Dictionary).left), 1, "his arm")
	lionel.call(&"restore", {"left": 2.0, "right": 1.0, "head": 1.0, "knee": 2.0})
	equal(int((lionel.call(&"capture") as Dictionary).knee), 2, "his knee")
	# The doctor's chair turns to the visitor, but never while it is watched.
	var chair := _thing("chair")
	await _stand(Vector3(16.0, 0, 3.2))
	await look_at_point(chair.global_position + Vector3.UP * 0.8)
	var before := float(chair.call(&"facing"))
	await _wait(4.0)
	equal(float(chair.call(&"facing")), before, "it turned while watched")
	await look_at_point(chair.global_position + Vector3(-8, 1.5, 4))
	await wait_until(func() -> bool: return float(chair.call(&"facing")) != before, 5.0, "the chair to turn")
	# A film from the X-ray rooms, and a lollipop.
	var light_box := _thing("light_box")
	Hands.of(game.player).take(HospitalThings.make("hospital_film:quill"))
	light_box.call(&"_use", game.player)
	var saved: Variant = JSON.parse_string(JSON.stringify(light_box.call(&"capture")))
	equal([saved.on, saved.film], [true, "quill"], "the light box")
	light_box.call(&"restore", saved)
	light_box.call(&"_use", game.player)
	equal(_held(), "hospital_film:quill", "taken down")
	Hands.of(game.player).discard()
	_handle(_thing("jar"), "Take").use(game.player)
	for i: int in HospitalConsultingLollipop.LICKS:
		await press(Hands.USE)
	equal(_held(), "", "eaten")
	_station("couch").use(game.player)
	await _wait(1.0)
	await _leave()
	_station("telephone").use(game.player)
	await _wait(1.5)
	await _leave()
	_handle(_thing("pipes"), "Take").use(game.player)
	await press(Hands.USE)
	await _wait(0.5)
	for test: String in ["measure", "eyes", "hearing", "reflexes", "pressure"]:
		_hospital.record(test, "fine")
	await wait_until(func() -> bool: return _hospital.remarks().any(func(line: Array) -> bool: return String(line[1]).contains("lollipop")), 10.0, "a word when all five are done")


## What the room costs to draw, prop by prop.
func test_hospital_consulting_weight() -> void:
	await _enter()
	var total := 0
	var surfaces := 0
	var report: Array[String] = []
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(prop.name).begins_with("Consulting"):
			continue
		var mine := 0
		var parts := 0
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh == null or not (node as MeshInstance3D).is_visible_in_tree():
				continue
			parts += mesh.get_surface_count()
			mine += mesh.get_faces().size() / 3
		total += mine
		surfaces += parts
		if mine > 3000 or parts > 12:
			report.append("%s %d/%d" % [prop.name, mine, parts])
	print("consulting: %d triangles in %d surfaces: %s" % [total, surfaces, ", ".join(report)])
	check(total < 180000, "the room has %d triangles" % total)
