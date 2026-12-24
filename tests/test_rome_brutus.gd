extends RomeSuite
## Brutus' orchard and house: the letters, the light to read them by, the sword, the vote,
## the visitors, the door, and what changes when nobody looks.


func seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


## What a prop saves, after a trip through a save file.
func saved(prop: Node) -> Dictionary:
	return JSON.parse_string(JSON.stringify(prop.call("capture"))) as Dictionary


## A handle by the first words of its prompt.
func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


## Stands on the floor in front of a prop and uses one of its parts.
func reach(prop: Node3D, from: Vector3, thing: Interactable, what: String) -> void:
	await stand(prop, from)
	await use(thing, what)


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Turns the player's back on a prop.
func look_away(from: Node3D) -> void:
	var player := game.player
	await look_at_point(player.global_position * 2.0 - from.global_position + Vector3.UP * 1.6)


func test_rome_brutus_letters_are_proved_to_be_one_hand() -> void:
	var desk := await enter("BrutusDesk", 32)
	var letters := desk.get_node(^"Station") as RomeBrutusLetters
	var sheet := letters.sheet
	await reach(desk, Vector3(0, 0, 0.95), letters, "the letters")
	check(letters.player != null, "the desk did not take the player")
	sheet.click(sheet.find("awake", "t"))
	check(sheet.results.is_empty(), "compared with nothing in hand")
	sheet.click(sheet.find("cassius", "o"))
	equal(sheet.holding, "", "an o is nobody's habit")
	for letter: String in RomeBrutusLettersSheet.HABITS:
		sheet.click(sheet.find("cassius", letter))
		equal(sheet.holding, letter, "taken from his letter")
	equal(sheet.traced.length(), 4, "habits traced")
	for i: int in RomeBrutusLettersSheet.THROWN.size():
		var id := RomeBrutusLettersSheet.THROWN[i]
		equal(sheet.shown, i, "the paper shown")
		check(not sheet.is_judged(id), id + " was judged too soon")
		for k: int in 4:
			await key(KEY_1 + k as Key)
			if sheet.find(id, RomeBrutusLettersSheet.HABITS[k]) != Vector2.ZERO:
				sheet.click(sheet.find(id, RomeBrutusLettersSheet.HABITS[k]))
		equal(sheet.is_his(id), id != "gutter", id + " is his")
		check(sheet.is_judged(id), id + " was never judged")
		await press(&"right")
	check(sheet.is_solved, "the letters were not solved")
	await wait_until(func() -> bool: return rome().has_played("2.1"), 20.0, "the scene to count")
	var state := saved(desk)
	desk.call("restore", {})
	check(not sheet.is_solved, "an empty save should be a fresh desk")
	desk.call("restore", state)
	check(sheet.is_solved and sheet.is_his("name") and sheet.is_clear("gutter"), "the desk forgot")
	await press(&"leave")
	check(game.player.station == null, "still at the desk")


func test_rome_brutus_reads_by_the_exhalations() -> void:
	var reading := await enter("BrutusReading", 32)
	var seat := reading.get_node(^"Station") as PropStation
	await reach(reading, Vector3(0, -0.455, 0.9), seat, "the paper")
	await wait_until(func() -> bool: return int(reading.get("lines_read")) == 3, 25.0, "three exhalations")
	await key(KEY_2)
	check(not bool(reading.get("is_pieced")), "gutters are not the answer")
	await key(KEY_1)
	check(bool(reading.get("is_pieced")), "it was pieced out")
	await wait_until(func() -> bool: return rome().has_played("2.1"), 20.0, "the scene to count")
	var state := saved(reading)
	reading.call("restore", {})
	reading.call("restore", state)
	check(bool(reading.get("is_pieced")), "it was forgotten")
	await press(&"leave")


func test_rome_brutus_sword_finds_the_sun() -> void:
	var table := await enter("BrutusTable", 32)
	var station := table.get_node(^"Station") as PropStation
	await reach(table, Vector3(0, 0, 1.15), station, "the sword")
	var before := float(table.get("bearing"))
	Input.action_press(&"right")
	await seconds(0.8)
	Input.action_release(&"right")
	await seconds(1.0)
	check(float(table.get("bearing")) > before + 10.0, "the sword did not turn")
	await press(&"fire")
	check(not bool(table.get("is_settled")), "the sun does not come up there")
	table.set("bearing", 95.0)
	await press(&"fire")
	check(bool(table.get("is_settled")), "the sun comes up there on the Ides")
	var state := saved(table)
	table.call("restore", {"bearing": 0})
	table.call("restore", state)
	equal(roundi(float(table.get("bearing"))), 95, "the sword was moved")
	await press(&"leave")


func test_rome_brutus_outvotes_everyone_and_the_clock_strikes() -> void:
	var balance := await enter("BrutusBalance", 32)
	var clock := await enter("BrutusClock", 32)
	var station := balance.get_node(^"Station") as PropStation
	await reach(balance, Vector3(0, 0, 1.0), station, "the balance")
	for i: int in 3:
		await wait_until(func() -> bool: return Captions.is_asking(self), 25.0, "question %d" % (i + 1))
		await key(KEY_1)
		check(not Captions.is_asking(self), "the vote was not taken")
	await wait_until(func() -> bool: return bool(clock.get("is_striking")), 25.0, "the clock")
	await wait_until(func() -> bool: return Captions.is_asking(self), 12.0, "the count")
	await key(KEY_3)
	await wait_until(func() -> bool: return rome().has_played("2.1"), 8.0, "the scene to count")
	equal(game.player.station, null, "the station after it")
	equal(int(saved(balance).times), 1, "times voted")
	await wait_until(func() -> bool: return not bool(clock.get("is_striking")), 8.0, "the clock to stop")
	await seconds(0.8) # The camera comes back from the balance first.
	await reach(clock, Vector3(0.24, -2.62, 1.0), find(clock, "Pull the cord"), "the cord")
	check(bool(clock.get("is_striking")), "the cord does nothing")


func test_rome_brutus_visitors_come_unseen() -> void:
	var gate := await enter("BrutusGate", 32)
	var cloaks := await enter("BrutusCloaks", 32) as RomeBrutusCloaks
	check(not cloaks.has_come, "they are here already")
	await stand(gate, Vector3(1.4, 0, 1.9))
	await use(gate.find_child("Knocker", true, false) as Interactable, "the knocker")
	await look_away(cloaks)
	await wait_until(func() -> bool: return cloaks.has_come, 6.0, "six cloaks")
	for i: int in 6:
		await reach(cloaks, Vector3((i - 2.5) * 0.5, 0, 1.2), find(cloaks, "Look in the folds"), "a cloak")
		await wait_until(func() -> bool: return cloaks.known[i], 9.0, "a name")
	var state := saved(cloaks)
	cloaks.restore({})
	check(not cloaks.has_come, "an empty save has no visitors")
	cloaks.restore(state)
	check(cloaks.has_come and cloaks.known.count(true) == 6, "the visitors were forgotten")
	await stand(gate, Vector3(-1.4, 0, 2.0))
	await use(find(gate, "Shut the gate"), "the gate")
	await seconds(1.2)
	check(not bool(gate.get("is_open")), "the gate stayed open")
	await stand(gate, Vector3(0, 0, 1.2))
	await use(find(gate, "Open the gate"), "the shut gate")


func test_rome_brutus_portia_hears_the_capitol() -> void:
	var door := await enter("BrutusDoorShut", 32)
	var station := door.get_node(^"Station") as PropStation
	await reach(door, Vector3(0, 0, 1.0), station, "the door")
	door.set("facing", door.call("place_of", 1))
	await seconds(0.2)
	await press(&"fire")
	equal(int(door.get("hearing")), 0, "a cart is not a fray")
	for i: int in 3:
		await wait_until(func() -> bool: return not bool(door.get("_is_busy")), 12.0, "her to speak")
		door.set("facing", door.call("place_of", 0))
		await seconds(0.2)
		await press(&"fire")
		equal(int(door.get("hearing")), i + 1, "hearings")
	await wait_until(func() -> bool: return rome().has_played("2.4"), 15.0, "the scene to count")
	equal(int(saved(door).times), 1, "times heard")
	equal(game.player.station, null, "the station after it")


func test_rome_brutus_lucius_runs_and_nothing_else() -> void:
	var sandals := await enter("BrutusSandals", 32)
	await reach(sandals, Vector3(0, 0, 0.8), find(sandals, "Send Lucius"), "the sandals")
	await look_away(sandals)
	await wait_until(func() -> bool: return int(sandals.get("state")) == 2, 6.0, "him to go")
	await wait_until(func() -> bool: return int(sandals.get("state")) == 3, 20.0, "him to come back")
	await use(find(sandals, "Ask Lucius"), "the sandals again")
	equal(int(saved(sandals).errands), 1, "errands")


func test_rome_brutus_house_puts_itself_right() -> void:
	var taper := await enter("BrutusTaper", 32)
	await reach(taper, Vector3(0.0, -0.78, 0.95), find(taper, "Put out"), "the taper")
	check(not bool(taper.get("lit")), "it is still lit")
	await look_away(taper)
	await wait_until(func() -> bool: return bool(taper.get("lit")), 6.0, "the taper to be lit again")
	equal(int(saved(taper).times), 1, "times lit again")
	var calendar := await enter("BrutusCalendar", 32)
	await reach(calendar, Vector3(0, -1.55, 0.9), find(calendar, "Move the peg"), "the peg")
	equal(int(calendar.get("day")), 15, "the day")
	await press(&"interact")
	equal(int(calendar.get("day")), 16, "the day after")
	await look_away(calendar)
	await wait_until(func() -> bool: return int(calendar.get("day")) == 15, 6.0, "the Ides again")
	var loom := await enter("BrutusLoom", 32)
	await reach(loom, Vector3(0, 0, 1.0), find(loom, "Pass the shuttle"), "the loom")
	equal(int(loom.get("added")), 1, "lines woven")
	await look_away(loom)
	await wait_until(func() -> bool: return int(loom.get("added")) == 0, 8.0, "it to be unpicked")
	var egg := await enter("BrutusEgg", 32)
	await reach(egg, Vector3(2.15, 0, 7.2), find(egg, "Look at the egg"), "the egg")
	await stand(egg, Vector3(-1.0, 0, 9.0))
	game.player.yaw = PI
	await wait_until(func() -> bool: return int(egg.get("at")) == 1, 8.0, "the egg to be elsewhere")
	equal(int(saved(egg).at), 1, "the egg's place in a save")


func test_rome_brutus_mends_the_gutter() -> void:
	var stall := await enter("BrutusStall", 32)
	await reach(stall, Vector3(0, 0, 1.3), find(stall, "Set the gutter"), "the gutter")
	check(bool(stall.get("is_mended")), "it still drips")
	await look_away(stall)
	await wait_until(func() -> bool: return bool(stall.get("is_thanked")), 10.0, "some thanks")
	await use(stall.find_child("Thanks", true, false) as Interactable, "the note")
	await press(&"leave")
	var state := saved(stall)
	stall.call("restore", {})
	stall.call("restore", state)
	check(bool(stall.get("is_mended")) and bool(stall.get("is_thanked")), "the gutter was forgotten")


func test_rome_brutus_ladder_fruit_and_honey() -> void:
	var ladder := await enter("BrutusLadder", 32)
	var station := ladder.get_node(^"Station") as PropStation
	await reach(ladder, Vector3(0, 0, 1.1), station, "the ladder")
	for i: int in 7:
		await press(&"forward")
	equal(int(ladder.get("rung")), 7, "the upmost round")
	await seconds(2.0)
	await press(&"fire")
	await press(&"leave")
	var held := Hands.of(game.player).item
	check(held != null and held.id == &"apple", "no apple")
	for i: int in 4:
		await press(Hands.USE)
	equal(Hands.of(game.player).item, null, "the apple is eaten")
	var pears := await enter("BrutusFallenPears", 32)
	await seconds(0.8) # The camera comes down from the ladder first.
	await stand(pears, Vector3(1.7, 0, 1.6))
	await use(find(pears, "Pick up the pear"), "a pear")
	check(Hands.has(self, "pear"), "no pear")
	Hands.of(game.player).discard()
	var hive := await enter("BrutusHive", 32)
	await reach(hive, Vector3(0.3, 0, 1.0), find(hive, "Take some honey"), "the honey")
	check(Hands.has(self, "honeycomb"), "no honeycomb")
	Hands.of(game.player).discard()
	await use(find(hive, "Put an ear"), "the hive")


func test_rome_brutus_words_about_the_house() -> void:
	var case := await enter("BrutusBookcase", 32)
	await reach(case, Vector3(0, 0, 1.1), find(case, "Take down a book"), "the books")
	check(Captions.showing(self).begins_with("Plato"), "said: " + Captions.showing(self))
	var screen := await enter("BrutusScreen", 32)
	await reach(screen, Vector3(0, 0, 1.2), find(screen, "Knock"), "the screen")
	check(Captions.showing(self).begins_with("Dear my lord"), "said: " + Captions.showing(self))
	var linen := await enter("BrutusDresser", 32)
	await reach(linen, Vector3(0.3, 0, 0.9), find(linen, "Look at the linen"), "the linen")
	var bed := await enter("BrutusBoyBed", 32)
	await reach(bed, Vector3(-0.9, 0, -0.4), find(bed, "Look at Lucius"), "his bed")
	var supper := await enter("BrutusSupper", 32)
	await reach(supper, Vector3(-0.2, 0, 1.0), find(supper, "Look at the supper"), "the supper")
