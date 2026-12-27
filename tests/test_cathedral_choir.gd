extends CathedralSuite
## The choir: its seats, the voices, the altar and the candle stand, used as a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _held() -> String:
	return String(Hands.of(game.player).item.id) if Hands.of(game.player).item != null else ""


func test_cathedral_choir_seats() -> void:
	var stalls := await enter("ChoirStallsNorth") as CathedralChoirStalls
	await stand(stalls, Vector3(-0.33, 0.12, 0.78)) # In the row, which has to have room for a singer.
	await wait_until(game.player.is_on_floor, 1.0, "standing in the row")
	check(absf(stalls.to_local(game.player.global_position).z - 0.78) < 0.05, "the row is too narrow to stand in")
	var tip := stalls._tips[3]
	await use(tip, "the front of a seat")
	check(stalls._station.in_use() and stalls.tipped[3], "the seat did not tip up")
	await press(&"right")
	check(stalls.tipped[4], "the next seat did not tip up")
	await press(&"fire")
	check(not stalls.tipped[4], "it did not fall")
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout
	check(stalls.tipped[3], "the seat came down by itself")
	stalls._sits[3].use(game.player)
	check(not stalls.tipped[3] and game.player.seat == stalls._sits[3], "cannot sit on a seat that was up")
	game.player.stand()
	stalls._tip(5, true)
	var state: Variant = JSON.parse_string(JSON.stringify(stalls.capture()))
	stalls._tip(5, false)
	stalls.restore(state)
	check(stalls.tipped[5] and not stalls.tipped[3], "the seats were not kept")
	for each: Node in game.floors.floor_root.find_children("*", "", true, false):
		if each is CathedralChoirStalls:
			for carving: String in (each as CathedralChoirStalls)._names:
				check(CathedralChoirStalls.NAMES.has(carving), "nothing is known about the carving " + carving)


func test_cathedral_choir_follows_the_beat() -> void:
	var desk := await enter("ChoirDesk") as CathedralChoirDesk
	var singers := desk.singers
	await stand(desk, Vector3(0.0, 0, 0.8))
	await use(_find(desk, "Conduct"), "the desk")
	check(desk._station.in_use(), "not conducting")
	await press(&"fire")
	check(not singers.is_singing, "they sang with no voice brought in")
	await press(&"forward")
	for part: String in singers.levels:
		equal(singers.levels[part], 0.25, part)
	await press(&"left") # The trebles alone
	await press(&"forward")
	equal(singers.levels.treble, 0.5, "trebles")
	equal(singers.levels.bass, 0.25, "basses")
	await press(&"fire")
	check(singers.is_singing, "they did not begin")
	await wait_until(func() -> bool: return singers.place > 0.1, 4.0, "the first note")
	for part: String in singers.levels:
		check(singers._voices[part].at >= 0.0, part + " did not come in")
	singers._since_beat = 0.6
	var before := singers.pace
	singers.beat()
	check(singers.pace > before + 5.0, "a quicker beat changed nothing")
	singers.is_held = true
	await get_tree().create_timer(2.5).timeout
	var here := singers.place
	await get_tree().create_timer(1.5).timeout
	equal(singers.place, here, "a held chord moved on")
	check(singers._voices.alto.at >= 0.0 and singers._voices.alto.at < 1.3, "the held note ran out")
	singers.is_held = false
	await press(&"leave")
	await get_tree().create_timer(1.0).timeout
	check(singers.is_singing and singers.place > here, "they stopped when the conductor left")
	singers.stop()


func test_cathedral_choir_evensong_is_kept() -> void:
	var desk := await enter("ChoirDesk") as CathedralChoirDesk
	var singers := desk.singers
	var heard: Array[String] = []
	cathedral().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"sung":
			heard.append(String(about.piece)))
	await stand(desk, Vector3(0.0, 0, 0.8))
	for id: String in CathedralChoirDesk.BOOKS:
		desk._open(id, true)
		for part: String in singers.levels:
			desk.set_level(part, 0.0 if part == "alto" and id == "canon" else 0.75, true)
		singers.begin()
		singers.pace = 600.0 # Nobody sings this fast.
		await wait_until(singers.is_waiting, singers.beats() / 10.0 + 4.0, "the last chord of " + id)
		for part: String in singers.levels:
			equal(singers._voices[part].next, singers._voices[part].notes.size(), "notes sung by the %s in %s" % [part, id])
		singers.beat()
		equal(heard.back() if not heard.is_empty() else "", id, "news")
		if id == "canon":
			check(not cathedral().has_kept("evensong"), "kept without the altos")
		singers.stop()
	await wait_until(func() -> bool: return cathedral().has_kept("evensong"), 5.0, "the duty to be ticked")
	equal(desk.sung.size(), 4, "pieces sung")


func test_cathedral_choir_notes_are_on_the_shelf() -> void:
	var desk := await enter("ChoirDesk") as CathedralChoirDesk
	var note := float(desk.singers._all.note)
	for id: String in desk.singers.pieces():
		var about := desk.singers.about(id)
		equal((about.lines as Array).size(), (about.ends as Array).size(), "lines of " + id)
		for part: String in CathedralChoirSingers.PARTS:
			var stream := load("res://art/sounds/cathedral_choir_%s_%s.ogg" % [id, part]) as AudioStream
			var last: Array = about.parts[part].ends.back()
			check(absf(stream.get_length() - float(last[1]) - float(last[2])) < 0.05, "%s %s is as long as its notes" % [id, part])
			var at := 0.0
			for each: Array in about.parts[part].notes:
				equal(float(each[0]), at, "%s %s has a gap" % [id, part])
				at += float(each[1])
				check(float(each[3]) > 0.3 and float(each[3]) < note, "a place to go back to")
			equal(at, float(about.beats), "%s %s is as long as the others" % [id, part])


func test_cathedral_choir_altar_is_dressed_in_order() -> void:
	var altar := await enter("ChoirAltar") as CathedralChoirAltar
	var chest := await enter("ChoirChest") as CathedralChoirChest
	await stand(chest, Vector3(0.1, 0, 1.15))
	await use(_find(chest, "Open the chest"), "the chest's lid")
	await get_tree().create_timer(1.2).timeout
	await use(_find(chest, "Take the fair linen"), "the linen")
	equal(_held(), "cathedral_choir:linen", "in hand")
	await stand(altar, Vector3(0, 0, 0.85))
	await use(_find(altar, "Dress"), "the altar")
	equal(altar.laid, 0, "linen went on before the frontal")
	for id: String in CathedralChoirAltar.ORDER:
		await stand(chest, Vector3(0.6 if id == "flowers" else 0.1, 0, 1.15))
		await use(chest._takes[id], id)
		equal(_held(), "cathedral_choir:" + id, "in hand")
		await stand(altar, Vector3(0, 0, 0.85))
		altar._place.use(game.player)
		equal(_held(), "", "still in hand")
	equal(altar.laid, 4, "things on the altar")
	check(altar.is_lit and cathedral().has_kept("altar"), "the altar is not finished")
	var state: Variant = JSON.parse_string(JSON.stringify(altar.capture()))
	altar.laid = 0
	altar.is_lit = false
	altar.restore(state)
	check(altar.laid == 4 and altar.is_lit and altar._parts.flowers.visible, "the altar was not kept")


func test_cathedral_choir_candle_for_each_duty() -> void:
	var candles := await enter("ChoirCandles") as CathedralChoirCandles
	var here := cathedral()
	here.restore({})
	equal(candles.lit, 0, "candles at first")
	Cathedral.keep(candles, "candle")
	equal(candles.lit, 1, "one duty")
	equal(candles._flames.multimesh.visible_instance_count, 1, "flames")
	await stand(candles, Vector3(-1.5, 0, 0))
	await use(_find(candles, "Count"), "the candle stand")
	check(Captions.showing(game.player).begins_with("1 of 24"), "they were miscounted: " + Captions.showing(game.player))
	equal(Cathedral.ROUND.size(), 24, "duties, and candles for them")
	for id: String in Cathedral.ROUND:
		Cathedral.keep(candles, id)
	equal(candles.lit, 24, "all")
	check(not candles._middle.visible, "the large candle lit itself")
	await stand(candles, Vector3(-1.5, 0, 0))
	await use(_find(candles, "Christmas"), "the large candle")
	check(candles.is_crowned and candles._middle.visible, "the large candle is not lit")
	var state: Variant = JSON.parse_string(JSON.stringify(candles.capture()))
	candles.restore(false)
	candles.restore(state)
	check(candles._middle.visible, "the large candle was not kept")
	here.restore({})


func test_cathedral_choir_lamp_and_press() -> void:
	var lamp := await enter("ChoirLamp") as CathedralChoirLamp
	await stand(lamp, Vector3(-1.2, 0, 1.7))
	await use(_find(lamp, "Let the lamp down"), "the cord")
	await get_tree().create_timer(3.0).timeout
	await stand(lamp, Vector3(-0.9, 0, 0))
	await use(_find(lamp, "Trim"), "the lamp")
	check(lamp.is_trimmed, "not trimmed")
	lamp.restore({"down": false, "trimmed": true})
	check(absf(lamp._bowl.position.y - CathedralChoirLamp.HIGH) < 0.01, "the lamp did not go up")
	var press := await enter("ChoirPress") as CathedralChoirPress
	await stand(press, Vector3(0, 0, 1.3))
	await use(_find(press, "Open the music"), "the press")
	await get_tree().create_timer(0.8).timeout
	await use(_find(press, "Look through"), "the part books")
	check(not Captions.showing(game.player).is_empty(), "nothing was in them")
	var basin := await enter("ChoirCredence")
	await stand(basin, Vector3(0, 0, 0.9))
	await use(_find(basin, "Wash"), "the basin")


func test_cathedral_choir_loudspeakers() -> void:
	var desk := await enter("ChoirDesk") as CathedralChoirDesk
	desk.set_level("tenor", 0.5, true)
	var heard := 0
	for each: Node in get_tree().get_nodes_in_group(CathedralChoirStalls.GROUP):
		var stalls := each as CathedralChoirStalls
		for part: String in stalls._meters:
			heard += 1
			var case := (stalls._meters[part][0] as Node3D).get_parent() as Node3D
			check(case.global_position.distance_to(desk.to_global(CathedralChoirDesk.PLACES[part])) < 0.4, "the %s are not heard from their loudspeaker" % part)
			equal((stalls._meters[part] as Array).filter(func(dot: Node3D) -> bool: return dot.visible).size(), 2 if part == "tenor" else 0, "lights of the " + part)
	equal(heard, 4, "loudspeakers")


func test_cathedral_choir_rail() -> void:
	var rail := await enter("ChoirRailNorth")
	var places := rail.find_children("*", "Seat", true, false)
	equal(places.size(), 3, "places to kneel")
	for place: Node in places:
		equal((place as Seat).prompt, "Kneel", "prompt")
