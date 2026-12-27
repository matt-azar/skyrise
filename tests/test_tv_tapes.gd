extends TestSuite
## The tape library, master control and the producer's office.

const PROPS := "Generated/Props/"


func _go() -> void:
	await start_on(46)


func _prop(id: String) -> Node:
	return game.floors.floor_root.get_node(PROPS + id)


## Uses the first handle on a prop whose prompt starts with `prompt`.
func _use(prop: Node, prompt: String) -> void:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.prompt.begins_with(prompt) and thing.enabled:
			thing.use(game.player)
			return
	check(false, "%s has nothing called %s" % [prop.name, prompt])


func test_tv_tapes_thread_play_and_splice() -> void:
	await _go()
	var deck := _prop("TapeMachine") as TapeDeck
	var shelf := _prop("TonightShelf")
	_use(shelf, "Take Evening")
	check(Hands.has(self, "tv_tape:evening"), "the tape is not in hand")
	_use(deck, "Take the tape off") # With a tape in hand this swaps them.
	equal(deck.tape, "evening", "the tape in the machine")
	check(Hands.has(self, "tv_tape:ident"), "the old tape should come back")
	await wait_until(func() -> bool: return deck.state == TapeDeck.State.PLAY and deck.time > 0.2, 4.0, "the tape to play")
	_use(deck, "Stop")
	equal(deck.state, TapeDeck.State.STOP, "after stop")
	check(TvNet.of(deck).has(&"vtr"), "no tape source")
	Hands.of(game.player).discard()
	var bench := _prop("EditBench") as TapeSplicer
	bench.order = ["leader", "airmail", "blank"]
	bench.call(&"_splice")
	await get_tree().create_timer(1.5).timeout
	equal(TapeStock.reel(), ["leader", "airmail", "blank"] as Array[String], "the reel")
	equal(TapeStock.resolve("reel", 14.0), ["airmail", 1.0], "one second into the second part")
	deck.load_tape("reel")
	var saved: Variant = deck.capture()
	deck.restore({"tape": "doors", "time": 3.0, "playing": false})
	equal(deck.tape, "doors", "a restored tape")
	deck.restore(saved)
	equal(deck.tape, "reel", "the reel after a restore")
	for id: String in TapeStock.TAPES:
		if TapeStock.TAPES[id].has("film"):
			check(load(TapeStock.FILMS % id) is VideoStream, "no film for " + id)


func test_tv_tapes_dish_finds_every_signal() -> void:
	await _go()
	var console := _prop("SignalConsole") as SignalConsole
	var station := console.get_node(^"Station") as PropStation
	console.point(0, 5)
	check(console.strength < 0.1, "there should be nothing low in the north")
	station.use(game.player)
	for id: String in DishPicture.SIGNALS:
		var at: Array = DishPicture.SIGNALS[id].at
		console.point(at[0], at[1])
		check(console.strength > 0.95, "%s is weak on its own spot" % id)
		await wait_until(func() -> bool: return id in console.found, 4.0, "logging " + id)
	station.leave()
	var saved: Variant = JSON.parse_string(JSON.stringify(console.capture()))
	console.restore(saved)
	equal(console.found.size(), DishPicture.SIGNALS.size(), "signals remembered")
	for count: int in DishPicture.MOVES.size() + 1:
		equal(DishPicture._board_after(count).count("k"), 1, "black kings after %d moves" % count)


func test_tv_tapes_transmitter_and_patching() -> void:
	await _go()
	var panel := _prop("Transmitter") as TvTransmitter
	check(TvTransmitter.has_carrier(self), "the station should start on the air")
	panel.restore({"filaments": false, "knives": [false, false], "power": 0, "signed_on": false})
	check(not TvTransmitter.has_carrier(self), "no carrier with everything off")
	equal(panel.next_step(), TvTransmitter.Step.FILAMENTS, "first step")
	_use(panel, "Close the main")
	check(not panel.knives[0], "the knife should balk while cold")
	_use(panel, "Filaments")
	await wait_until(func() -> bool: return panel.next_step() == TvTransmitter.Step.LEFT, 8.0, "the filaments to warm")
	_use(panel, "Close the main")
	_use(panel, "Close the plate")
	for i: int in 3:
		_use(panel, "Power")
	equal(panel.next_step(), TvTransmitter.Step.KEY, "last step")
	_use(panel, "Sign on")
	equal(TvNet.of(panel).program, &"continuity", "on air during the anthem")
	check(TvTransmitter.has_carrier(self), "no carrier after signing on")
	var bay := _prop("PatchBay")
	bay.call(&"restore", [8, 9, 0, 11])
	equal(bay.call(&"shown", 0), &"vtr", "monitor 1")
	equal(bay.call(&"shown", 1), &"dish", "monitor 2")


func test_tv_tapes_office() -> void:
	await _go()
	var green := _prop("PuttingGreen")
	var sunk := false
	for angle: float in [0.0, 0.01, -0.01, 0.02, -0.02, 0.03, -0.03]:
		for power: float in [0.62, 0.66, 0.7]:
			if sunk:
				break
			green.call(&"_reset")
			green.call(&"hit", angle, power)
			for i: int in 400:
				green.call(&"_roll", 0.02)
				if int(green.get(&"holed")) > 0:
					sunk = true
					break
	check(sunk, "the cup cannot be reached")
	for swing: Array in [[0.2, "short"], [0.95, "fast"]]:
		green.call(&"_reset")
		green.call(&"hit", 0.0, swing[0])
		for i: int in 60 * 8:
			if green.get(&"_rolling"):
				green.call(&"_roll", 1.0 / 60.0)
		check((green.get(&"_missed") as String).contains(swing[1]) or swing[0] > 0.9 and (green.get(&"_missed") as String).contains("past"), "a swing of %s: %s" % [swing[0], green.get(&"_missed")])
	# Walking off with the club drawn back does not hit the ball on the way back.
	var station := green.get_node(^"Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.2).timeout
	Input.action_press(&"fire")
	await get_tree().create_timer(0.4).timeout
	check(green.get(&"_charging"), "the club stays down")
	station.leave()
	Input.action_release(&"fire")
	await get_tree().process_frame
	check(not green.get(&"_charging"), "the club is still drawn back")
	station.use(game.player)
	await get_tree().create_timer(0.3).timeout
	check(not green.get(&"_rolling"), "the ball was hit by nobody")
	station.leave()
	_use(_prop("DrinksCart"), "Take a glass")
	_use(_prop("DrinksCart"), "Pour rye")
	var glass := Hands.of(game.player).item
	equal(glass.verb, "Drink", "a full glass")
	for i: int in 3:
		glass.on_use.call(game.player)
	equal(glass.verb, "", "an empty glass")
	Hands.of(game.player).discard()
	var wall := _prop("BossSets")
	var before: String = (wall.get(&"channels") as Array)[0]
	_use(wall, "Change the channel")
	check((wall.get(&"channels") as Array)[0] != before, "the channel did not change")
	var board := _prop("Storyboard")
	board.call(&"restore", [7, 0, 1, 2, 3, 4, 5, 6])
	equal(board.call(&"capture"), [7, 0, 1, 2, 3, 4, 5, 6] as Array[int], "the story order")
	_use(_prop("BossDesk"), "Open the top drawer")
	check(_prop("BossDesk").find_children("*", "Document", true, false).size() == 1, "nothing in the drawer")
	_use(_prop("CardCatalog"), "Open drawer I")
	await physics_frames(3)
