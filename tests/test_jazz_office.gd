extends TestSuite
## Gus Lull's office on level 44, used the way a player would.


func enter(prop: String) -> Node3D:
	if game == null:
		await start_game()
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Stands on the office floor, at a place on the plan.
func stand(x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(44) + 0.02, z))
	await physics_frames(45) # The view takes a moment to come back from a station.


func find(prop: Node, words: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.contains(words):
			return thing as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, words])
	return null


func saved(prop: Node) -> void:
	var kept: Variant = prop.call("capture")
	prop.call("restore", JSON.parse_string(JSON.stringify(kept)))
	equal(JSON.stringify(prop.call("capture")), JSON.stringify(kept), "%s comes back as it was" % prop.name)


func test_jazz_office_safe() -> void:
	var safe := await enter("OfficeBreast") as LullOfficeSafe
	await stand(17.4, -4.85)
	await use(find(safe, "behind the fish"), "the fish")
	check(safe.swung, "the fish swings aside")
	await physics_frames(70)
	await stand(17.4, -4.85)
	await use(find(safe, "Turn the dial"), "the dial")
	check(game.player.station != null, "the dial can be turned")
	safe.set_number()
	safe.set_number()
	safe.set_number()
	await physics_frames(60)
	check(not safe.is_open, "a wrong combination does nothing")
	for number: int in LullOfficeSafe.NUMBERS:
		while safe.mark != number:
			safe.turn(1)
		safe.set_number()
	await wait_until(func() -> bool: return safe.is_open and game.player.station == null, 4.0, "the safe opening")
	await physics_frames(70)
	await use(find(safe, "Look in the safe"), "the inside")
	check(safe.has_node("Extra") and (safe.get_node("Extra") as Document).enabled, "the envelope can be read")
	saved(safe)
	safe.restore([false, false])
	check(not (safe.get_node("Extra") as Document).enabled, "a shut safe hides the envelope")


## The combination can be worked out: each part of it is somewhere in the room.
func test_jazz_office_clues() -> void:
	var keys := await enter("OfficeKeys") as LullOfficeKeys
	equal(keys._keys.size(), LullOfficeSafe.NUMBERS[0], "keys on the board")
	check(JSON.stringify(Document.find("jazz_office/licence")).contains("19%d" % LullOfficeSafe.NUMBERS[1]), "the year is on the license")
	check(JSON.stringify(Document.find("jazz_office/plain")).contains("31 - 28 - 19"), "Dolly's card has it all")
	await stand(18.75, -4.9)
	await use(find(keys, "Take a key"), "the key board")
	check(Hands.has(keys, "jazz_key"), "a key in hand")
	await use(find(keys, "Take a key"), "the key board again")
	check(keys.held < 0 and not Hands.has(keys, "jazz_key"), "it goes back on its hook")


func test_jazz_office_books() -> void:
	var count := await enter("OfficeCount") as Prop
	await stand(16.95, -4.45)
	var book := count.get_node("Count") as Document
	await use(book, "the count of the house")
	check(Lull.of(count).has_marked("ledger"), "reading the books is marked for the night")
	for page: Array in Document.find("jazz_office/count").pages:
		for block: Dictionary in page:
			for row: Array in (block.get("columns", []) as Array).slice(1):
				equal(int(row[2]), int(row[1]) + 1, "heads on " + row[0])
	game.player.station.leave()
	await physics_frames(30)
	var adder := await enter("OfficeAdder") as LullOfficeAdder
	for value: int in [4, 2]:
		adder.digit(value)
	adder.pull(1)
	adder.digit(8)
	adder.pull(1)
	equal(adder.total, 50, "the sum")
	adder.print_total()
	equal(adder.tape[-1], "51 *", "the printed total")
	saved(adder)
	var tally := await enter("OfficeTally") as LullOfficeTally
	var was := tally.count
	tally.click()
	equal(tally.count, was + 1, "a click")
	await stand(17.4, 6.0) # Out of the room.
	await wait_until(func() -> bool: return tally.count == was + 2, 12.0, "one more, when nobody looks")
	saved(tally)


func test_jazz_office_card() -> void:
	var machine := await enter("OfficeTypewriter") as LullOfficeTypewriter
	await stand(18.3, -2.0)
	await use(find(machine, "Type a membership"), "the typewriter")
	machine.typed = ""
	for letter: String in "Ada":
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.keycode = OS.find_keycode_from_string(letter.to_upper())
		key.pressed = true
		machine._on_pressed(key)
	equal(machine.typed, "Ada", "the name on the card")
	machine.take()
	await physics_frames(10)
	var card := Hands.of(game.player).item
	check(card != null and card.id == &"jazz_card" and card.data.name == "Ada", "the card is carried away")
	equal(str(Lull.of(machine).memory["member"].name), "Ada", "the club knows its member")
	saved(machine)


func test_jazz_office_machines() -> void:
	var phone := await enter("OfficePhone") as LullOfficePhone
	await stand(16.3, -4.1)
	await use(find(phone, "Pick up"), "the telephone")
	phone.dial_number(1)
	await wait_until(func() -> bool: return int(phone.calls.time) == 1, 10.0, "the time")
	game.player.station.leave()
	saved(phone)
	var intercom := await enter("OfficeIntercom") as LullOfficeIntercom
	for i: int in LullOfficeIntercom.ROOMS.size():
		intercom.listen(i)
		check(intercom._heard.stream != null, "a room to hear")
	intercom.listen(LullOfficeIntercom.ROOMS.size() - 1)
	equal(intercom._on, -1, "the intercom is off")
	var scope := await enter("OfficePeriscope") as LullOfficePeriscope
	await stand(16.5, -3.55)
	await use(find(scope, "Count the house"), "the periscope")
	for i: int in LullOfficePeriscope.ENDS.size():
		scope.next_end()
		await physics_frames(5)
	equal(scope.end, 0, "all of its ends")
	game.player.station.leave()
	var memos := await enter("OfficeRecorder") as LullOfficeRecorder
	memos.play()
	check(memos._voice.is_speaking(), "a memo")
	memos.play()
	saved(memos)


func test_jazz_office_things() -> void:
	for which: String in ["OfficeDesk", "OfficeCabinet1", "OfficeCabinet2", "OfficeCouch", "OfficeDrinks", "OfficeHumidor", "OfficeCalendar", "OfficeFan", "OfficeShelf", "OfficeBasket", "OfficeHat", "OfficeClock", "OfficeLamp", "OfficeBlinds1", "OfficeBlinds2"]:
		var prop := await enter(which) as Prop
		await stand(17.5, 0.2)
		for thing: Node in prop.find_children("*", "Interactable", true, false):
			if not thing is ActivityStation and not thing is Seat and (thing as Interactable).enabled:
				(thing as Interactable).use(game.player)
				await physics_frames(35)
		if prop.has_method("capture"):
			await physics_frames(200 if which.contains("Blinds") else 10)
			saved(prop)
	Hands.of(game.player).discard()
	var cabinet := await enter("OfficeCabinet2") as LullOfficeCabinet
	cabinet.restore(-1)
	await stand(16.35, -5.14)
	await use(find(cabinet, "Tuesdays"), "the Tuesdays drawer")
	equal(cabinet.open, 2, "the drawer that is open")
	var pillow := await enter("OfficeCouch") as LullOfficeCouch
	pillow.restore(false)
	await stand(16.6, -1.6)
	await use(find(pillow, "Lift the pillow"), "the pillow")
	check(pillow.lifted and (pillow.get_node("Pillow") as Document).enabled, "Dolly's card is under it")
