extends RomeSuite
## The camp near Sardis: the tent, the drill yard, the watch and the soldiers' fires.

const LEVEL := 33


func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _at_station(prop: Node3D, from: Vector3, what: String) -> PropStation:
	await stand(prop, from)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, what)
	equal(game.player.station, station, "using " + what)
	return station


## A saved copy of a prop comes back the same.
func _same_after_saving(prop: Node) -> Variant:
	var saved: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
	prop.call(&"restore", saved)
	equal(JSON.stringify(JSON.parse_string(JSON.stringify(prop.call(&"capture")))), JSON.stringify(saved), "%s after saving" % prop.name)
	return saved


func test_rome_camp_words_are_from_the_play() -> void:
	var whole := ""
	for id: String in Rome.SCENES:
		for speech: Array in Rome.speeches(id):
			whole += " " + String(speech[1]).replace("\n", " ")
	for file: String in ["rome_camp", "rome_camp_quarrel", "rome_camp_tent", "rome_camp_guard"]:
		var lines: Dictionary = Building.read_json("res://data/voices/%s.json" % file).lines
		check(lines.size() < 25, file + " has too many lines")
		for id: String in lines:
			check(whole.contains(String(lines[id].text).replace("\n", " ").rstrip(".,;:")), "%s/%s is not in the play" % [file, id])


func test_rome_camp_quarrel() -> void:
	var table := await enter("CampQuarrel", LEVEL) as RomeCampQuarrel
	for side: int in 2:
		await _at_station(table, Vector3(0, 0, 1.75) if side == 0 else Vector3(1.15, 0, 0.4), "the quarrel")
		await _wait(0.6)
		await _key(KEY_1 if side == 0 else KEY_2)
		equal(table.stage, "talk", "quarreling")
		equal(table.as_brutus, side == 0, "whose side it is")
		var answers := 0
		for i: int in 3000:
			if table.stage != "talk":
				break
			if table.asking:
				check(Captions.is_asking(self), "no answers on screen")
				await _key(KEY_1)
				answers += 1
			else:
				await press(&"fire")
		equal(answers, RomeCampQuarrel.ROUNDS, "answers given")
		equal(table.stage, "pour", "the wine should come out")
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return table.stage == "drink", 12.0, "the cup to run over")
		Input.action_release(&"fire")
		check(table.wine >= RomeCampQuarrel.OVER, "wine should be over the brim")
		var before := table.made_up
		await _wait(0.3)
		for i: int in 200:
			if table.stage == "over":
				break
			await press(&"fire")
			await _wait(0.1)
		equal(table.stage, "over", "drinking")
		await wait_until(func() -> bool: return table.made_up == before + 1, 12.0, "them to make up")
		await press(&"leave")
		check(not Captions.is_asking(self), "answers left on screen")
		await _wait(0.6)
	equal(int(rome().memory.quarrel), 2, "times made up")
	_same_after_saving(table)


func test_rome_camp_quarrel_can_be_left() -> void:
	var table := await enter("CampQuarrel", LEVEL) as RomeCampQuarrel
	await _at_station(table, Vector3(0, 0, 1.75), "the quarrel")
	await _key(KEY_1)
	await _wait(0.4)
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	await _wait(6.0)
	equal(table.made_up, 0, "nobody should make up by themselves")
	check(not table.asking, "still asking")


func test_rome_camp_map_and_the_tide() -> void:
	var map := await enter("CampMap", LEVEL) as RomeCampMap
	await _at_station(map, Vector3(0, 0, 1.1), "the map")
	await _wait(0.5)
	await _key(KEY_1)
	for i: int in 400:
		if map.stage == "tide":
			break
		await press(&"fire")
	equal(map.stage, "tide", "the sea")
	await wait_until(func() -> bool: return map.tide > 0.2 and map.tide < 0.5, 6.0, "a low sea")
	await press(&"fire")
	await wait_until(func() -> bool: return map.stage == "tide", 8.0, "another try")
	equal(map.aground, 1, "times aground")
	check(not map.marched, "nobody has arrived yet")
	await wait_until(func() -> bool: return map.tide > 0.95, 8.0, "the flood")
	await press(&"fire")
	await wait_until(func() -> bool: return map.marched, 8.0, "the ship to land")
	await wait_until(func() -> bool: return rome().memory.has("marched"), 12.0, "Cassius to agree")
	await press(&"leave")
	_same_after_saving(map)


func test_rome_camp_lute() -> void:
	var lute := await enter("CampLute", LEVEL) as RomeCampLute
	await _at_station(lute, Vector3(-0.05, 0, 0.75), "the lute")
	await _key(KEY_K) # Not the next string.
	equal(lute.step, 0, "a wrong string")
	for string: int in RomeCampLute.TUNE:
		await _key(RomeCampLute.KEYS[string] as Key)
	check(lute.asleep, "Lucius should be asleep")
	check(bool(rome().memory.lucius_asleep), "the floor should know")
	await press(&"leave")
	lute.make_false()
	check(lute.is_false(), "the strings should be false")
	var saved: Dictionary = _same_after_saving(lute)
	equal((saved.detuned as Array).size(), 12, "strings saved")
	await _wait(0.6)
	await _at_station(lute, Vector3(-0.05, 0, 0.75), "the lute again")
	for i: int in 12:
		await _key(RomeCampLute.KEYS[i] as Key)
		for turn: int in 20:
			if lute.detuned[i] == 0.0:
				break
			await _key(KEY_UP if lute.detuned[i] < 0.0 else KEY_DOWN)
	check(not lute.is_false(), "still false: %s" % [lute.detuned])


func test_rome_camp_ghost() -> void:
	var book := await enter("CampBook", LEVEL) as RomeCampBook
	var lute := book.get_node(^"../CampLute") as RomeCampLute
	await _at_station(book, Vector3(0, 0, 0.95), "the book")
	check(not book._ghost.visible, "nobody should be there yet")
	await press(&"forward")
	await _wait(2.0)
	check(book.is_up and not book._ghost.visible, "it came before the leaf was found")
	await press(&"back")
	await _wait(1.2)
	for i: int in book.spreads() - 1:
		await press(&"right")
		await wait_until(func() -> bool: return not book._turning, 3.0, "the leaf to turn")
	equal(book.spread, book.spreads() - 1, "the last leaves")
	check(book.found, "the leaf that was turned down")
	await wait_until(func() -> bool: return book._ghost.visible, 5.0, "the ghost")
	check(not rome().memory.has("ghost"), "nobody has seen it yet")
	equal(book.place, 0, "it should be far off")
	var stood := book._ghost.position
	await press(&"forward")
	await wait_until(func() -> bool: return bool(rome().memory.get("ghost", false)), 3.0, "it to be seen")
	check(rome().is_watched(book._ghost.to_global(Vector3(0, 1.4, 0))), "something is in front of the ghost")
	check(lute.is_false(), "the strings should be false now")
	await _wait(3.0)
	equal(book._ghost.position, stood, "it moved while it was watched")
	await wait_until(func() -> bool: return not book._busy, 20.0, "Brutus to find his tongue")
	await press(&"back")
	await _wait(2.6)
	equal(book.place, 1, "it should be nearer")
	await press(&"forward")
	await _wait(1.0)
	check(rome().is_watched(book._ghost.to_global(Vector3(0, 1.4, 0))), "something is in front of the ghost, nearer")
	for i: int in 4:
		await press(&"fire")
		await wait_until(func() -> bool: return book.said == (i + 1 if i < 3 else -1), 25.0, "answer %d" % i)
	await wait_until(func() -> bool: return not book._ghost.visible, 8.0, "it to go")
	await press(&"leave")
	check(rome().has_played("4.3"), "the scene should be played")
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	check(AudioServer.get_bus_volume_db(bus) > -1.0, "the camp stayed silent")
	_same_after_saving(book)


func test_rome_camp_ghost_goes_when_you_stand() -> void:
	var book := await enter("CampBook", LEVEL) as RomeCampBook
	book.restore({"found": true, "spread": 4})
	await _at_station(book, Vector3(0, 0, 0.95), "the book")
	await wait_until(func() -> bool: return book._ghost.visible, 5.0, "the ghost")
	await press(&"forward")
	await wait_until(func() -> bool: return bool(rome().memory.get("ghost", false)), 3.0, "it to be seen")
	await press(&"leave")
	check(not book._ghost.visible, "it should be gone")
	check(rome().has_played("4.3"), "the scene should be played")


func test_rome_camp_gown_and_door() -> void:
	var gown := await enter("CampGown", LEVEL) as RomeCampGown
	await stand(gown, Vector3(0, 0, 1.1))
	await use(_handle(gown, "Feel"), "the pocket")
	check(gown.emptied, "the book should be out")
	_same_after_saving(gown)
	var flap := await enter("CampFlap", LEVEL) as RomeCampFlap
	await stand(flap, Vector3(0.5, 0, -1.1))
	await use(_handle(flap, "Let down"), "the door")
	check(flap.shut, "the door should be shut")
	_same_after_saving(flap)
	await use(_handle(flap, "Tie back"), "the door again")
	check(not flap.shut, "the door should be open")


func test_rome_camp_drill() -> void:
	var drill := await enter("CampDrill", LEVEL) as RomeCampDrill
	var station := await _at_station(drill, Vector3(0, 0, 4.4), "the drill")
	await wait_until(func() -> bool: return drill.running, 8.0, "the line to stand")
	var given := 0
	var told: Array[String] = []
	while drill.running and given < 40:
		await wait_until(func() -> bool: return drill.order >= 0 or not drill.running, 4.0, "an order")
		if not drill.running:
			break
		given += 1
		var right := drill.order
		await press(RomeCampDrill.KEYS[right if given != 3 else (right + 1) % 4]) # One mistake.
		told.append(station.hint)
	equal(drill.best, RomeCampDrill.ORDERS - 1, "orders kept")
	check(told.any(func(text: String) -> bool: return text.contains("Wrong way")), "the mistake is not named")
	check("2 of 2 orders kept" in told, "the count is not shown while drilling")
	equal(drill._men.filter(func(man: RomeCampMan) -> bool: return man.fallen).size(), 1, "crests down")
	await wait_until(func() -> bool: return rome().has_played("4.2"), 5.0, "the scene")
	_same_after_saving(drill)
	await _wait(0.5)
	await press(&"fire")
	await wait_until(func() -> bool: return drill.running, 8.0, "another drill")
	station.leave()
	check(not drill.running, "the drill went on")


func test_rome_camp_watch() -> void:
	var watch := await enter("CampWatch", LEVEL) as RomeCampWatch
	await stand(watch, Vector3(-0.1, 0, 1.1))
	await _at_station(watch, Vector3(-0.1, 0, 1.1), "the board")
	await _key(KEY_2)
	equal(watch.word, "Philippi", "the word")
	equal(game.player.station, null, "the board should let go")
	await _wait(0.6)
	await use(_handle(watch, "Take the lantern"), "the lantern")
	check(Hands.has(self, "rome_lantern"), "no lantern in hand")
	for number: int in range(1, 5):
		var post := await enter("CampPost%d" % number, LEVEL) as RomeCampPost
		await stand(post, Vector3(0, 0, 1.5))
		await use(_handle(post, "Give the word"), "post %d" % number)
		if number == 1: # The wrong word first.
			await _key((KEY_1 + post._answers.find(post._answers.filter(func(one: String) -> bool: return one != "Philippi")[0])) as Key)
			check(not post.lit, "the wrong word lit the lamp")
			await use(_handle(post, "Give the word"), "post %d again" % number)
		await _key((KEY_1 + post._answers.find("Philippi")) as Key)
		check(post.lit, "post %d should be lit" % number)
		_same_after_saving(post)
	await wait_until(func() -> bool: return rome().has_played("4.2"), 6.0, "the round to be over")
	equal(watch.rounds, 1, "rounds")
	_same_after_saving(watch)


func test_rome_camp_cornu() -> void:
	var horn := await enter("CampCornu", LEVEL) as RomeCampCornu
	await _at_station(horn, Vector3(0, 0, 1.2), "the horn")
	await _wait(0.3)
	Input.action_press(&"fire")
	await _wait(0.5)
	await press(&"forward")
	await _wait(0.4)
	Input.action_release(&"fire")
	equal(horn.note, 2, "the note")
	await wait_until(func() -> bool: return horn.answers == 1, 4.0, "an answer")


func test_rome_camp_supper() -> void:
	var pot := await enter("CampPot", LEVEL) as RomeCampPot
	var larder := await enter("CampLarder", LEVEL)
	await stand(larder, Vector3(0, 0, 1.0))
	for what: String in ["lentils", "onion", "bacon", "salt", "vinegar"]:
		await use(_handle(larder, "Add " + what), what)
	equal(pot.total(), 5, "handfuls in the pot")
	await stand(pot, Vector3(1.0, 0, 0.6))
	await use(_handle(pot, "Stir"), "the pot")
	_same_after_saving(pot)
	await use(_handle(pot, "Ladle"), "the ladle")
	check(Hands.has(self, "rome_supper"), "no supper")
	check(pot.inside.is_empty(), "the pot should be empty")
	await press(Hands.USE)
	check(Captions.showing(self).contains("really good"), "it should be good: " + Captions.showing(self))
	for i: int in 3:
		await press(Hands.USE)
	check(not Hands.has(self, "rome_supper"), "still eating")


func test_rome_camp_games_and_work() -> void:
	var dice := await enter("CampDice", LEVEL) as RomeCampDice
	await _at_station(dice, Vector3(0, 0, -0.9), "the dice")
	await _wait(0.3)
	Input.action_press(&"fire")
	await _wait(0.4)
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return dice.throws == 1 and not dice._busy, 6.0, "the dice to land")
	equal(dice.last.size(), 6, "dice thrown")
	for i: int in 6: # The number that shows is the number that counts.
		var up := dice._face_up(dice.last[i], 0.0).inverse() * Vector3.UP
		check((dice._dice[i].basis * up).y > 0.999, "die %d lies wrong" % i)
	_same_after_saving(dice)
	await press(&"leave")
	await _wait(0.6)
	var stone := await enter("CampWhetstone", LEVEL) as RomeCampWhetstone
	await _at_station(stone, Vector3(0, 0, 1.0), "the whetstone")
	for i: int in RomeCampWhetstone.STROKES:
		await press(&"left" if i % 2 == 0 else &"right")
		await _wait(0.45)
	equal(stone.edge, 1.0, "the edge")
	await press(&"fire")
	await wait_until(func() -> bool: return stone.cuts == 1 and not stone._busy, 4.0, "the straw")
	_same_after_saving(stone)
	await press(&"leave")
	await _wait(0.6)
	var pay := await enter("CampPay", LEVEL) as RomeCampPay
	await _at_station(pay, Vector3(0, 0, 0.95), "the pay table")
	for i: int in 6:
		await press(&"left")
	for cohort: int in 6:
		for coin: int in 5:
			await press(&"forward")
		await press(&"right")
	equal(pay.left(), 0, "coins left")
	check(pay.settled and pay.verdict().contains("fair"), "five each should be fair")
	_same_after_saving(pay)
	await press(&"leave")


func test_rome_camp_letter_tools_and_rest() -> void:
	var wax := await enter("CampWax", LEVEL) as RomeCampWax
	await _at_station(wax, Vector3(0, 0, 0.75), "the letter")
	for i: int in 3:
		await wait_until(func() -> bool: return not wax._writing, 9.0, "the stylus")
		await _key(KEY_2)
	await wait_until(func() -> bool: return not wax._writing, 9.0, "the last line")
	check(wax.text().ends_with("Volumnius"), "it should be signed")
	_same_after_saving(wax)
	await press(&"leave")
	await _wait(0.6)
	var cot := await enter("CampCot", LEVEL) as RomeCampCot
	await stand(cot, Vector3(0.75, 0, 0.1))
	await use(cot.get_node(^"Station") as Interactable, "the cot")
	await _wait(1.0)
	await press(&"fire")
	await wait_until(func() -> bool: return cot.slept == 1 and not cot._sleeping, 20.0, "waking up")
	_same_after_saving(cot)
	await press(&"leave")
	await _wait(0.6)
	var surgeon := await enter("CampSurgeon", LEVEL) as RomeCampSurgeon
	await stand(surgeon, Vector3(-0.1, 0, 0.85))
	for tool: Array in RomeCampSurgeon.TOOLS:
		await use(_handle(surgeon, "Put away the " + String(tool[0])), tool[0])
		await _wait(0.4)
	check(not surgeon.packed.has(false), "tools left out")
	_same_after_saving(surgeon)


func test_rome_camp_small_things() -> void:
	var horses := await enter("CampPicket", LEVEL) as RomeCampHorses
	await stand(horses, Vector3(0.4, 0, 1.3))
	await use(_handle(horses, "Take some hay"), "the hay")
	await use(_handle(horses, "Listen"), "the cloth")
	equal(horses.fed, 1, "horses fed")
	check(not Hands.has(self, "rome_hay"), "the hay should be gone")
	await use(_handle(horses, "Listen"), "the cloth")
	for one: Array in [["CampStack1", "Knock", Vector3(1.2, 0, 0)], ["CampGate", "Try", Vector3(0, 0, 1.2)], ["CampChest", "Look", Vector3(0, 0, 1.0)], ["CampSaddles", "Pat", Vector3(0, 0, 1.0)], ["CampGuard1", "Speak", Vector3(0, 0, 1.1)], ["CampTentShut", "Listen", Vector3(0, 0, 2.6)]]:
		var prop := await enter(one[0], LEVEL)
		await stand(prop, one[2])
		await use(_handle(prop, one[1]), one[0])
