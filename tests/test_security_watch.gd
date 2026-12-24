extends TestSuite
## The night watch room on the security floor, and the round with the clock.

const PROPS := "Generated/Props/"


func test_security_watch_round() -> void:
	await _arrive()
	var board := _prop("WatchBoard") as SecurityWatchBoard
	var first := _prop("WatchKey1")
	await _stand_by(first)
	await use(first.get_node(^"Key") as Interactable, "a watch key")
	equal(board.stamps.size(), 0, "stamps without a clock")
	game.player.place(board.to_global(Vector3(-0.7, 0.05, 1.0)), 0.0, 0.0)
	await settle()
	await use(board.get_node(^"Hook") as Interactable, "the clock")
	equal(Hands.carried(game).id, SecurityWatchBoard.CLOCK, "in hand")
	(board.get_node(^"Place") as Interactable).use(game.player)
	equal(board.rounds, 0, "an empty disc was hung")
	for number: int in range(1, 7):
		var key := _prop("WatchKey%d" % number)
		equal(int(key.get(&"number")), number, "number on a key box")
		await _stand_by(key)
		check(game.player.is_on_floor(), "nothing to stand on at key %d" % number)
		await use(key.get_node(^"Key") as Interactable, "watch key %d" % number)
		equal(board.stamps.size(), number, "stamps after key %d" % number)
		(key.get_node(^"Key") as Interactable).use(game.player)
		equal(board.stamps.size(), number, "stamps after turning key %d again" % number)
	var state: Variant = JSON.parse_string(JSON.stringify(board.capture()))
	board.restore({})
	board.restore(state)
	equal(board.stamps.size(), 6, "stamps after a save")
	(board.get_node(^"Place") as Interactable).use(game.player)
	equal(board.rounds, 1, "discs hung")
	equal(board.stamps.size(), 0, "stamps in the new disc")
	(board.get_node(^"Hook") as Interactable).use(game.player)
	equal(Hands.carried(game), null, "in hand after hanging up the clock")
	check(SecurityWatchBoard.in_gap(195.0) and SecurityWatchBoard.in_gap(1440.0 + 195.0) and not SecurityWatchBoard.in_gap(240.0), "the gap has moved")


func test_security_watch_kettle_and_radio() -> void:
	await _arrive()
	var plate := _prop("WatchHotplate")
	game.player.place(plate.to_global(Vector3(0, 0.05 - 0.875, 0.9)), 0.0, 0.0)
	await settle()
	await use(plate.get_node(^"Knob") as Interactable, "the hot plate")
	(plate.get_node(^"Kettle") as Interactable).use(game.player)
	equal(Hands.carried(game), null, "tea from a cold kettle")
	await wait_until(func() -> bool: return float(plate.get(&"heat")) >= 1.0, 25.0, "the kettle to boil")
	await use(plate.get_node(^"Kettle") as Interactable, "the kettle")
	var mug := Hands.carried(game)
	check(mug != null and mug.id == &"mug", "no tea")
	for i: int in 3:
		mug.on_use.call(game.player)
	equal(mug.title, "Empty mug", "mug after three sips")
	(plate.get_node(^"Knob") as Interactable).use(game.player)
	check(not plate.get(&"on"), "the hot plate is still on")
	var radio := _prop("WatchRadio")
	var station := radio.get_node(^"Station") as PropStation
	station.use(game.player)
	var voice := radio.get_node(^"Voice") as Voice
	await wait_until(func() -> bool: return voice.is_speaking(), 6.0, "channel 1")
	await press(&"right")
	equal(int(radio.get(&"channel")), 2, "channel")
	await wait_until(func() -> bool: return voice.line == "security_watch/garage", 6.0, "channel 2")
	station.leave()
	var state: Variant = JSON.parse_string(JSON.stringify(radio.call(&"capture")))
	radio.call(&"restore", {})
	radio.call(&"restore", state)
	equal(int(radio.get(&"channel")), 2, "channel after a save")


func test_security_watch_keys_open_the_desk() -> void:
	await _arrive()
	var desk := _prop("WatchDesk")
	var pull := desk.find_child("Pull", true, false) as Interactable
	pull.use(game.player)
	check(not desk.get(&"is_open"), "the drawer was not locked")
	var keys := _prop("WatchKeys")
	game.player.place(keys.to_global(Vector3(0, 0.05, 0.95)), 0.0, 0.0)
	await settle()
	await use(keys.find_child("Door", true, false) as Interactable, "the key cabinet")
	await get_tree().create_timer(0.6).timeout
	await use(keys.get_node(^"Hook7") as Interactable, "the desk key")
	check(Hands.has(game, "desk_key"), "no key in hand")
	pull.use(game.player)
	check(desk.get(&"is_open"), "the key does not fit")
	var state: Variant = JSON.parse_string(JSON.stringify(desk.call(&"capture")))
	desk.call(&"restore", {})
	desk.call(&"restore", state)
	check(desk.get(&"unlocked") and desk.get(&"is_open"), "the drawer was forgotten")
	var coats := _prop("WatchCoats")
	(coats.get_node(^"Torch") as Interactable).use(game.player)
	var torch := Hands.carried(game)
	equal(torch.id, &"security_torch", "in hand")
	torch.on_use.call(game.player)
	check((torch.get_node(^"Beam") as Light3D).visible, "the flashlight is dark")
	(coats.get_node(^"Torch") as Interactable).use(game.player)
	equal(Hands.carried(game), null, "in hand after hanging it up")
	var cot := _prop("WatchCot")
	var bed := cot.get_node(^"Station") as PropStation
	bed.use(game.player)
	await wait_until(func() -> bool: return int(cot.get(&"naps")) == 1, 9.0, "a nap")
	bed.leave()
	var cards := _prop("WatchCards")
	for i: int in 54: # The whole pack, the odd one, and a new pack.
		(cards.get_node(^"Pack") as Interactable).use(game.player)
	equal(int(cards.get(&"turned")), 1, "cards turned in the new pack")


## In front of a key box, wherever it hangs.
func _stand_by(key: Prop) -> void:
	game.player.place(key.to_global(Vector3(0, 0.05 - 1.3, 0.8)), 0.0, 0.0)
	await settle()


func _arrive() -> void:
	await start_game()
	await game.floors.load_floor(48)
	game.elevator.place_at(48)
	await physics_frames(3)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop
