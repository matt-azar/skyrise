extends TestSuite
## The night room of Hale Memorial on level 39, used the way a visitor would.

const LEVEL := 39


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await _stand(Vector3(-15, 0, 0.4))


func _thing(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + ("night_" + id).to_pascal_case()) as Prop


func _hospital() -> Hospital:
	return Hospital.of(game.floors.floor_root)


func _find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var found := node as Interactable
		if found.prompt.begins_with(prompt) and found.enabled:
			return found
	return null


func _use(prop: Node, prompt: String) -> void:
	var found := _find(prop, prompt)
	check(found != null, "nothing says '%s' on %s" % [prompt, prop.name])
	if found != null:
		found.use(game.player)
	await get_tree().process_frame


func _held() -> String:
	var item := Hands.of(game.player).item
	return String(item.id) if item != null else ""


func _stand(at: Vector3, yaw := 0.0) -> void:
	game.player.place(game.floors.floor_root.global_position + at + Vector3(0, 0.02, 0), yaw, 0.0)
	await settle()


func _leave() -> void:
	if game.player.station != null:
		game.player.station.leave()
	await settle()


func test_hospital_night_reach() -> void:
	await _enter()
	for spot: Array in [
		[Vector3(-11.3, 0, -1.1), "switchboard", "Work the"], [Vector3(-9.7, 0, -1.7), "paging", "Use the microphone"], [Vector3(-13.3, 0, -1.1), "calls", "Put out"],
		[Vector3(-12.75, 0, -1.6), "desk", "Open the drawer"], [Vector3(-12.75, 0, -1.6), "desk", "Read the incident"], [Vector3(-12.9, 0, -1.6), "desk_lamp", "Turn off"], [Vector3(-9.6, 0, -1.2), "lockers", "Open the locker"],
		[Vector3(-9.2, 0, 0.6), "master_clock", "Open the case"], [Vector3(-12.3, 0, 1.75), "counter", "Pour a cup"], [Vector3(-12.3, 0, 1.75), "counter", "Make fresh"], [Vector3(-12.6, 0, 1.75), "counter", "Ladle"], [Vector3(-12.8, 0, 1.75), "counter", "Pour some warm"],
		[Vector3(-12.3, 0, 1.75), "counter", "Boil an egg"], [Vector3(-11.7, 0, 1.75), "counter", "Make toast"], [Vector3(-11.4, 0, 1.75), "counter", "Take a cup"], [Vector3(-12.1, 0, 1.75), "counter", "Stir up some beef"], [Vector3(-12.4, 0, 1.75), "counter", "Stir up honey"], [Vector3(-10.9, 0, 1.75), "counter", "Wash up"],
		[Vector3(-11.0, 0, 1.6), "counter", "Open the cupboard"], [Vector3(-10.9, 0, 1.75), "tap", "Turn on"], [Vector3(-10.1, 0, 1.5), "icebox", "Open the icebox"], [Vector3(-15.2, 0, 1.8), "tray_cart", "Lay the tray"], [Vector3(-15.3, 0, 1.8), "tray_cart", "Turn to"], [Vector3(-15.6, 0, 1.8), "tray_cart", "Ring"],
		[Vector3(-17.8, 0, -1.9), "card_table", "Take the hand"], [Vector3(-18.6, 0, 1.6), "bunk", "Lie down"], [Vector3(-17.1, 0, 1.75), "bunk", "Turn off the alarm"], [Vector3(-17.0, 0, -1.6), "radio", "Turn on the radio"], [Vector3(-16.9, 0, -1.6), "radio", "Tune"], [Vector3(-16.4, 0, -0.6), "floor_lamp", "Turn off"],
	]:
		await _stand(spot[0])
		var seen := false
		for node: Node in _thing(spot[1]).find_children("*", "Interactable", true, false):
			var thing := node as Interactable
			if thing.enabled and thing.prompt.begins_with(spot[2]):
				await look_at_point((thing.get_node(^"Shape") as Node3D).global_position)
				if game.player.target == thing:
					seen = true
					break
		check(seen, "cannot point at '%s' on %s, only at '%s'" % [spot[2], spot[1], game.player.target.prompt if game.player.target != null else ""])


func test_hospital_night_switchboard() -> void:
	await _enter()
	var board := _thing("switchboard") as HospitalNightBoard
	var heard: Array[String] = []
	_hospital().news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(String(what)))
	await _use(board, "Work the switchboard")
	board.pace = 40.0
	var calls: Array = HospitalNightBoard.data().calls
	equal(calls.size(), 9, "calls in a night")
	for i: int in calls.size():
		var facts: Dictionary = calls[i]
		await wait_until(func() -> bool: return board.state == HospitalNightBoard.LIT, 5.0, "lamp %d" % i)
		if i == 1: # Looking in on another line leaves the lamp waiting.
			board.act(HospitalNightBoard.jack_of("laundry"))
			await wait_until(func() -> bool: return board.state == HospitalNightBoard.OVER, 5.0, "the laundry")
			board.pull_cords()
			equal(board.state, HospitalNightBoard.LIT, "the call after looking in")
		board.act(HospitalNightBoard.jack_of(facts.from))
		board.pull_key()
		if not facts.has("stay"):
			await wait_until(func() -> bool: return board.state == HospitalNightBoard.ASKED, 5.0, "what call %d wants" % i)
			if i == 0: # The wrong jack does no harm.
				board.act(HospitalNightBoard.jack_of("surgery"))
				board.pull_key()
				await wait_until(func() -> bool: return board.state == HospitalNightBoard.ASKED, 5.0, "the cord back")
				equal(board.astray, 1, "calls gone astray")
			if facts.has("page"):
				board.act(HospitalNightBoard.jack_of(facts.to))
				board.pull_key()
				await wait_until(func() -> bool: return board.state == HospitalNightBoard.ASKED, 5.0, "no answer")
				board.page()
				await wait_until(func() -> bool: return board._call_lamp.visible, 5.0, "Dr. Farrow")
				check("page" in heard, "nothing was called over the loudspeakers")
			board.act(HospitalNightBoard.jack_of(facts.found if facts.has("found") else facts.to if facts.to != "" else "boiler"))
			board.pull_key()
		await wait_until(func() -> bool: return board.state == HospitalNightBoard.OVER, 12.0, "the end of call %d" % i)
		board.pull_key()
	equal(board.done, 9, "calls done")
	equal(board.shifts, 1, "shifts")
	check(String(board.log_lines[5][1]).contains("stopped"), "Miss Moss is not cured: %s" % board.log_lines[5][1])
	check("switchboard" in heard, "nobody was told of the shift")
	var saved: Variant = JSON.parse_string(JSON.stringify(board.capture()))
	board.start_shift()
	board.restore(saved)
	equal(board.log_lines.size(), 9, "lines remembered")
	await _leave()


func test_hospital_night_can_leave_the_board() -> void:
	await _enter()
	var board := _thing("switchboard") as HospitalNightBoard
	await _use(board, "Work")
	board.pace = 40.0
	await wait_until(func() -> bool: return board.state == HospitalNightBoard.LIT, 5.0, "a lamp")
	await press(&"interact") # The cursor is elsewhere, so this looks in on a line.
	board.act(0)
	await _leave()
	equal(board.done, 0, "calls done")
	await _use(board, "Work")
	await wait_until(func() -> bool: return board.state == HospitalNightBoard.LIT, 5.0, "the same lamp again")
	await _leave()


func test_hospital_night_pages_and_call_lights() -> void:
	await _enter()
	var paging := _thing("paging") as HospitalNightPaging
	await _use(paging, "Use the microphone")
	await press(&"right")
	equal(paging.chosen, 1, "the card")
	await press(&"interact")
	await wait_until(func() -> bool: return Captions.showing(paging).contains("quiet hour"), 4.0, "the loudspeaker")
	check(not paging.call_out(), "two calls at once")
	await _leave()
	for page: Array in Building.read_json(HospitalNightPaging.DATA).pages:
		check(not Voice.text_of("hospital_night/page_" + String(page[0])).is_empty(), "no line for " + String(page[0]))
	var calls := _thing("calls") as HospitalNightCalls
	check(calls.lit[3], "Miss Moss is not ringing")
	_hospital().tell(&"called", {"bed": 8})
	check(calls.lit[7], "bed 8 does not light")
	var answered: Array = []
	_hospital().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"answered":
			answered.append(about.bed))
	await _use(calls, "Put out the light for bed 8")
	equal(answered, [8], "beds answered")
	calls.restore(JSON.parse_string(JSON.stringify([true, false, false, false, false, false, false, false, false, false])))
	check(calls.lit[0] and not calls.lit[3], "the lights are not remembered")


func test_hospital_night_kitchen() -> void:
	await _enter()
	var kitchen := _thing("counter") as HospitalNightKitchen
	for i: int in 4:
		await _use(kitchen, "Pour a cup of coffee")
	equal(_held(), "night_food:coffee", "in hand")
	check(_find(kitchen, "Pour a cup") == null, "the pot never empties")
	Hands.of(game.player).item.on_use.call(game.player)
	equal(_held(), "night_food:cup", "after drinking")
	await _use(kitchen, "Make fresh coffee")
	await wait_until(func() -> bool: return kitchen.coffee == HospitalNightKitchen.HIGHEST, 12.0, "coffee")
	await _use(kitchen, "Wash up")
	equal(_held(), "", "after washing up")
	await _use(kitchen, "Take a cup")
	await _use(_thing("tap"), "Fill")
	equal(float(Hands.of(game.player).item.data["water"]), 1.0, "water in the cup")
	Hands.of(game.player).item.on_use.call(game.player)
	equal(float(Hands.of(game.player).item.data["water"]), 0.0, "water left after drinking")
	Hands.of(game.player).discard()
	await _use(kitchen, "Make toast")
	await wait_until(func() -> bool: return kitchen.toast_ready, 8.0, "toast")
	await _use(kitchen, "Take the toast")
	equal(_held(), "night_food:toast", "toast in hand")
	await _use(kitchen, "Boil an egg")
	await wait_until(func() -> bool: return kitchen.egg_ready, 10.0, "an egg")
	for id: String in HospitalNightFood.ALL:
		Hands.of(game.player).take(HospitalNightFood.make(id))
		if not Hands.of(game.player).item.verb.is_empty():
			Hands.of(game.player).item.on_use.call(game.player)
		if Hands.of(game.player).item != null:
			Hands.of(game.player).discard()
	var icebox := _thing("icebox") as HospitalNightDoors
	await _use(icebox, "Open the icebox")
	await _use(icebox, "Take the rice pudding")
	equal(_held(), "night_food:rice_pudding", "pudding in hand")
	var saved: Variant = JSON.parse_string(JSON.stringify(icebox.capture()))
	icebox.swing(0, false, true)
	icebox.restore(saved)
	check(icebox.open[0], "the icebox forgets that it is open")


func test_hospital_night_trays() -> void:
	await _enter()
	var cart := _thing("tray_cart") as HospitalNightTray
	for bed: int in range(1, 11):
		cart.bed = bed
		cart.laid.assign({1: ["toast"], 2: ["broth"], 3: ["honey_lemon"], 4: ["egg"], 5: ["rice_pudding"], 6: ["spinach", "beef_tea"], 7: ["coffee"], 8: ["toast", "egg"], 9: ["milk"], 10: ["egg"]}[bed])
		check(cart.is_right(), "bed %d would not like its tray" % bed)
		check(not Document.find("hospital_night/thanks_" + Hospital.in_bed(bed)).is_empty(), "no thanks from bed %d" % bed)
	cart.laid.clear()
	cart.turn_to(1)
	Hands.of(game.player).take(HospitalNightFood.make("toast"))
	await _use(cart, "Lay the tray")
	equal(cart.laid, ["toast"] as Array[String], "on the tray")
	await _stand(Vector3(-15.3, 0, 1.6), PI)
	await look_at_point(cart.to_global(Vector3(-0.1, 0.9, 0.02)))
	await _use(cart, "Ring for the ward")
	await get_tree().create_timer(1.0).timeout
	equal(cart.state, HospitalNightTray.WAITING, "the tray while watched")
	await _stand(Vector3(-17, 0, -1.0), PI / 2.0)
	await wait_until(func() -> bool: return cart.state == HospitalNightTray.AWAY, 3.0, "the tray to go up")
	await wait_until(func() -> bool: return cart.state == HospitalNightTray.HERE, 14.0, "the tray to come back")
	equal(cart.served, ["quill"] as Array[String], "patients served")
	await _use(cart, "Read note on the tray")
	await _leave()
	check(_find(cart, "Lay the tray") != null, "the tray cannot be laid again")


func test_hospital_night_cards() -> void:
	await _enter()
	var table := _thing("card_table") as HospitalNightCards
	await _use(table, "Take the hand")
	for hand: int in 2:
		if hand == 1:
			await press(&"interact")
			equal(table.mine.size(), 7, "a new hand")
		for turn: int in 160:
			if table.state == HospitalNightCards.OVER:
				break
			equal(table.deck.size() + table.pile.size() + table.mine.size() + table.theirs.size(), 52, "cards")
			if table.state == HospitalNightCards.YOURS:
				var best := -1
				for i: int in table.mine.size():
					if table.can_play(table.mine[i]):
						best = i
				if best >= 0:
					table.play(best)
				else:
					table.draw()
			if table.state == HospitalNightCards.NAMING:
				table.name_suit(2)
				equal(table.suit, 2, "the suit named")
			if table.state == HospitalNightCards.LOOKING:
				await wait_until(func() -> bool: return table.state != HospitalNightCards.LOOKING, 5.0, "the other chair")
		equal(table.state, HospitalNightCards.OVER, "the end of the hand")
	equal(table.wins + table.losses, 2, "hands counted")
	var saved: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.deal()
	table.restore(saved)
	equal(table.state, HospitalNightCards.OVER, "the hand after loading")
	table.restore({})
	equal(table.mine.size(), 7, "a hand from an empty save")
	await _leave()


func test_hospital_night_sleep_and_clocks() -> void:
	await _enter()
	var clock := _thing("master_clock") as HospitalNightClock
	await _stand(Vector3(-9.3, 0, 0.6), -PI / 2.0)
	await _use(clock, "Open the case")
	await _use(clock, "Look at the movement")
	await get_tree().create_timer(1.0).timeout
	Input.action_press(&"fire")
	await get_tree().create_timer(1.0).timeout
	var before := _hospital().minutes()
	await get_tree().create_timer(2.0).timeout
	equal(_hospital().minutes(), before, "the time while the pendulum is held")
	Input.action_release(&"fire")
	await get_tree().create_timer(1.0).timeout
	check(_hospital().minutes() > before, "the clocks do not go on")
	clock.wind()
	await _leave()
	var bunk := _thing("bunk") as HospitalNightBunk
	await _use(bunk, "Lie down")
	before = _hospital().minutes()
	await press(&"interact")
	await wait_until(func() -> bool: return bunk.naps == 1, 12.0, "sleep")
	check(fposmod(_hospital().minutes() - before, 60.0) > 19.0, "no time has passed")
	await wait_until(func() -> bool: return not bunk._is_asleep, 5.0, "waking")
	await _leave()


func test_hospital_night_desk_radio_and_lockers() -> void:
	await _enter()
	var desk := _thing("desk") as HospitalNightDesk
	await _use(desk, "Open the drawer")
	await _use(desk, "Take a gold star")
	for news: Array in [[&"filled", {"medicine": "iron"}], [&"given", {"bed": 6}], [&"developed", {"film": "hand"}], [&"called", {}], [&"operated", {}], [&"operated", {}]]:
		_hospital().tell(news[0], news[1])
	equal(desk.entries.size(), 5, "lines in the incident book")
	check(String(desk.entries[0][1]).begins_with("Iron Tonic"), "the book says " + String(desk.entries[0][1]))
	check(String(desk.entries[1][1]).contains("Mrs. Lenore Abbott"), "the book says " + String(desk.entries[1][1]))
	for number: int in (desk._book.data.pages as Array).size(): # Every page fits its paper.
		var page := DocumentPage.new(desk._book.data, number)
		add_child(page)
		await get_tree().process_frame
		await get_tree().process_frame
		check(page.column.get_combined_minimum_size().y + DocumentPage.MARGIN < page.size.y, "page %d of the incident book is too long" % (number + 1))
		page.queue_free()
	await _use(desk, "Read the incident book")
	await _leave()
	var saved: Variant = JSON.parse_string(JSON.stringify(desk.capture()))
	desk.restore({})
	desk.restore(saved)
	equal(desk.entries.size(), 5, "lines remembered")
	var radio := _thing("radio") as HospitalNightRadio
	await _use(radio, "Tune the radio")
	check(radio.on, "the radio is off")
	equal(radio.nearest(), 2, "the station")
	Input.action_press(&"left")
	await wait_until(func() -> bool: return radio.nearest() == 1, 5.0, "The Quiet Hour")
	Input.action_release(&"left")
	await wait_until(func() -> bool: return radio._voice.is_speaking(), 5.0, "somebody on the radio")
	await _leave()
	await _use(radio, "Turn off the radio")
	var lockers := _thing("lockers") as HospitalNightLockers
	for i: int in 8:
		lockers.swing(i, true)
	for prompt: String in ["Fluff", "Take a peppermint", "Use the camera", "Read the labels", "Wind", "Look in the jars", "Read the back", "Try on"]:
		await _use(lockers, prompt)
	await _use(_thing("desk_lamp"), "Turn off the lamp")
