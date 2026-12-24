extends TestSuite
## Walter Pike's X-ray rooms at Hale Memorial, used the way a visitor would.

const PROPS := "Generated/Props/Xray"


func _go() -> bool:
	await start_game()
	await game.floors.load_floor(39)
	game.elevator.place_at(39)
	await settle()
	return game.floors.floor_root != null


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node_or_null(NodePath(PROPS + id)) as Node3D


func _stand(x: float, z: float) -> void:
	game.player.place((game.floors.floor_root as Node3D).to_global(Vector3(x, 0.02, z)))
	await physics_frames(3)


func _saved(prop: Node) -> Dictionary:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func _held() -> String:
	var item := Hands.carried(game.player)
	return String(item.id) if item != null else ""


func _touch(prop: Node, method: StringName, extra: Array = []) -> void:
	await prop.callv(method, [game.player] + extra)


func test_hospital_xray_hand_from_rays_to_chart() -> void:
	if not await _go():
		return
	var machine := _prop("Machine") as HospitalXrayMachine
	var hospital := Hospital.of(machine)
	check(hospital != null, "the hospital is found")
	await _stand(11.3, 12.7)
	await use(machine.get_node("HandStation") as Interactable, "the plate, with a hand")
	equal(machine.subject(), "hand", "what the rays go through")
	machine.kv = 1
	machine.ma = 1
	machine.seconds = 1
	await machine.expose()
	check(not (machine.cassettes.table as Dictionary).is_empty(), "the film was exposed")
	equal(HospitalXrayFilm.judge(machine.cassettes.table.look), 0, "50 kV and 5 mAs for a hand")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.camera.global_position.distance_to(game.player.global_position + Vector3.UP * 1.6) < 0.3, 4.0, "the eyes are back in the head")
	machine.swap_cassette("table", game.player)
	equal(_held(), HospitalXrayThings.CASSETTE, "in hand")

	var bench := _prop("Bench")
	var trays := _prop("Trays") as HospitalXrayTrays
	await _stand(17.7, 12.3)
	await _touch(bench, &"_use_mat")
	equal(_held(), HospitalXrayThings.SHEET, "in hand after opening the cassette")
	await _stand(17.0, 13.6)
	var done: Array[String] = []
	hospital.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"developed":
			done.append(String(about.film)))
	await use(trays.get_node("Station") as Interactable, "the trays")
	equal(trays.stage, 0, "tray")
	for tray: int in 4:
		for rock: int in 40:
			if tray == 0 and float(trays.film.look.developed) >= 0.95:
				break
			trays._stir = 1.0
			trays._work(0.25)
		trays.next()
	await physics_frames(5)
	equal(_held(), "hospital_film:hand", "in hand at the end")
	equal(done, ["hand"] as Array[String], "films told of")
	check(hospital.result("xray").begins_with("27 bones"), "the chart says " + hospital.result("xray"))
	var banks := _prop("Bank")
	if banks != null:
		await _stand(17.5, 7.4)
		banks.call(&"hang", 0, "tower", {})
		var saved := _saved(banks)
		banks.call(&"restore", saved)
		equal(String(banks.get(&"films")[0].id), "tower", "the film on the light box after loading")


func test_hospital_xray_settings() -> void:
	if not await _go():
		return
	var machine := _prop("Machine") as HospitalXrayMachine
	for id: String in HospitalXrayFilm.films():
		check(HospitalXrayFilm.exists(id), "a picture of " + id)
		var right := 0
		machine.kv = 0
		machine.ma = 0
		machine.seconds = 0
		var pale := HospitalXrayFilm.judge(machine.look_for(id))
		machine.kv = HospitalXrayMachine.KV.size() - 1
		machine.ma = HospitalXrayMachine.MA.size() - 1
		machine.seconds = HospitalXrayMachine.SECONDS.size() - 1
		var dark := HospitalXrayFilm.judge(machine.look_for(id))
		for kv: int in HospitalXrayMachine.KV.size():
			for seconds: int in HospitalXrayMachine.SECONDS.size():
				machine.kv = kv
				machine.ma = 1
				machine.seconds = seconds
				if HospitalXrayFilm.judge(machine.look_for(id)) == 0:
					right += 1
		equal([pale, dark], [-1, 1], "the least and the most for " + id)
		check(right >= 3, "%d ways to get %s right" % [right, id])


func test_hospital_xray_things_and_saves() -> void:
	if not await _go():
		return
	var machine := _prop("Machine") as HospitalXrayMachine
	await _stand(11.3, 12.9)
	var hands := Hands.of(game.player)
	# From the shelf, onto the plate, and a picture
	hands.take(HospitalXrayThings.thing("bear"))
	await _touch(machine, &"_touch_plate")
	equal(machine.subject(), "bear", "on the plate")
	await machine.expose()
	equal(String(machine.cassettes.table.id), "bear", "on the film")
	var saved := _saved(machine)
	machine.restore(saved)
	equal(machine.subject(), "bear", "on the plate after loading")
	equal(String(machine.cassettes.table.id), "bear", "on the film after loading")
	await _touch(machine, &"_touch_plate")
	equal(_held(), HospitalXrayThings.THING + "bear", "in hand again")
	hands.discard()
	# Anything else a visitor carries gets a picture of its own
	hands.take(HospitalThings.make("hospital_film:quill"))
	await _touch(machine, &"_touch_plate")
	check(HospitalXrayFilm.exists(machine.subject()), "a picture of " + machine.subject())
	await _touch(machine, &"_touch_plate")
	hands.discard()
	for name: String in ["Bench", "Trays", "Line", "Quiz", "Recorder", "DeskLamp", "Dark", "Rack", "Hatch", "Bank", "Shelf"]:
		var prop := _prop(name)
		check(prop != null, "there is a " + name)
		if prop != null and prop.has_method(&"capture"):
			var before := JSON.stringify(prop.call(&"capture"))
			prop.call(&"restore", JSON.parse_string(before))
			equal(JSON.stringify(JSON.parse_string(JSON.stringify(prop.call(&"capture")))), JSON.stringify(JSON.parse_string(before)), name + " after loading")
			prop.call(&"restore", {})
	check(hands.item == null, "nothing left in hand")


func test_hospital_xray_white_light_fogs() -> void:
	if not await _go():
		return
	var dark := _prop("Dark")
	var trays := _prop("Trays") as HospitalXrayTrays
	await _stand(17.0, 13.6)
	trays.start({"id": "bear", "look": {}})
	check(not bool(dark.get(&"is_white")), "red light at first")
	dark.call(&"turn", true)
	check(float(trays.film.look.get("fog", 0.0)) > 0.3, "the film in the tray is fogged")
	check(HospitalXrayFilm.caption("bear", trays.film.look).begins_with("Fogged"), "and says so")
	dark.call(&"turn", false)


func test_hospital_xray_boxes() -> void:
	if not await _go():
		return
	var quiz := _prop("Quiz")
	var order: Array = quiz.get(&"order")
	var things: PackedStringArray = quiz.get_script().get_script_constant_map()["THINGS"]
	for i: int in 10:
		for attempt: int in 12:
			if quiz.get(&"picks")[i] == things[int(order[i])]:
				break
			quiz.call(&"try_film", i, 1)
		equal(quiz.get(&"picks")[i], things[int(order[i])], "the film by box %d" % i)
	await quiz.call(&"pull")
	equal(int(Facts.value("hospital_boxes", 0)), 10, "right guesses")
	check(bool(_saved(quiz).open), "open")


## Every station here can be reached, once the lobby's door is out of the way.
func test_hospital_xray_ways_in() -> void:
	if not await _go():
		return
	for node: Node in game.floors.floor_root.find_children("*", "Door", true, false):
		(node as Door).open((node as Node3D).to_global(Vector3(0, 0, 1)) if String(node.name) == "Xray" else null, true)
	game.elevator.open_doors()
	await wait_until(game.elevator.is_open, 5.0, "the elevator doors")
	await physics_frames(3)
	var walker := (load("res://tests/test_building.gd") as GDScript).new() as Node
	walker.set(&"game", game)
	var reached: Dictionary = walker.call(&"_flood", Building.elevation(39))
	walker.free()
	for node: Node in game.floors.floor_root.find_children("*", "Area3D", true, false):
		if not node is ActivityStation or not (node as ActivityStation).station_key().contains("/Xray"):
			continue
		var at := (node as Node3D).global_position
		var near := false
		for spot: Vector3 in reached.values():
			var away := spot - at
			away.y = 0.0
			if away.length() < 1.5 and away.dot((node as Node3D).global_basis.z) > 0.0:
				near = true
				break
		check(near, "no way to " + (node as ActivityStation).station_key())
