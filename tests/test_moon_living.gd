extends MoonSuite
## The moon base's galley and bunk room.

const FOOD := preload("res://game/props/moon/living_food.gd")


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt and (node as Interactable).enabled:
			return node as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, prompt])
	return null


func test_moon_living_pouch_wants_water_and_kneading() -> void:
	var galley := await enter("LivingGalley")
	await stand_on(-16.55, 0.7)
	await use(_handle(galley, "Take pea soup"), "the pantry drawer")
	var hands := Hands.of(game.player)
	var pouch := hands.item as FOOD
	check(pouch != null and pouch.needs_water(), "no dry pouch in hand")
	if pouch == null:
		return
	await stand_on(-16.6, 1.55)
	await use(_handle(galley, "Run the hot water"), "the hot water")
	equal(pouch.water, "hot", "the water in the pouch")
	for i: int in 6:
		check(hands.item == pouch, "the pouch went before it was eaten")
		pouch.on_use.call(game.player)
	await physics_frames(2)
	check(hands.item == null, "the soup is still there")
	check("supper" in base().entries, "supper isn't in the log")


func test_moon_living_coffee_and_oven() -> void:
	var galley := await enter("LivingGalley")
	await stand_on(-16.5, 4.5)
	await use(_handle(galley, "Pour coffee"), "the coffee")
	await wait_until(func() -> bool: return galley.find_children("*", "Interactable", true, false).any(
			func(node: Node) -> bool: return (node as Interactable).prompt == "Take the coffee"), 9.0, "the cup to fill")
	await use(_handle(galley, "Take the coffee"), "the full cup")
	check(Hands.has(self, "moon_food:coffee"), "no coffee in hand")
	Hands.of(game.player).discard()
	Hands.of(game.player).take(FOOD.new("dinner"))
	await stand_on(-16.4, 5.4)
	await use(_handle(galley, "Open the oven"), "the oven door")
	await wait_until(func() -> bool: return _handle(galley, "Put the dinner in") != null, 1.0, "the oven to open")
	_handle(galley, "Put the dinner in").use(game.player)
	check(Hands.of(game.player).item == null, "the dinner stayed in hand")
	_handle(galley, "Close the oven").use(game.player)
	_handle(galley, "Turn the oven on").use(game.player)
	await get_tree().create_timer(8.0).timeout
	_handle(galley, "Open the oven").use(game.player)
	_handle(galley, "Take the dinner").use(game.player)
	var dinner := Hands.of(game.player).item as FOOD
	check(dinner != null and dinner.cooked, "the dinner isn't hot")


func test_moon_living_supper_and_cake_are_remembered() -> void:
	var table := await enter("LivingTable")
	await stand_on(-11.68, 5.35)
	var lid := _handle(table, "Lift the lid")
	lid.use(game.player)
	equal(lid.prompt, "Eat", "what an open tray offers")
	lid.use(game.player)
	_handle(table, "Blow out the candles").use(game.player)
	var state: Dictionary = (table.call(&"capture") as Dictionary).duplicate(true)
	equal((state.eaten as Array).size(), 1, "suppers eaten")
	table.call(&"restore", {"eaten": [], "slices": 8, "lit": true})
	table.call(&"restore", JSON.parse_string(JSON.stringify(state)))
	equal(table.call(&"capture"), state, "the table after a save")


func test_moon_living_lettuce_grows_between_visits() -> void:
	var rack := await enter("LivingLettuce")
	await stand_on(-12.1, 5.35)
	rack.set(&"grown", [3, 2, 3, 1, 2, 3, 0, 2] as Array[int])
	await use(_handle(rack, "Pick a lettuce"), "a lettuce")
	check(Hands.has(self, "moon_food:lettuce"), "no lettuce in hand")
	check("lettuce" in base().entries, "the lettuce isn't in the log")
	await use(_handle(rack, "Water the lettuce"), "the watering bottle")
	await wait_until(func() -> bool: return rack.get(&"watered"), 9.0, "the watering")
	var before: Array = (rack.get(&"grown") as Array).duplicate()
	base().tell(&"airlock", {"out": false})
	var after: Array = rack.get(&"grown")
	check(after[3] == mini(int(before[3]) + 1, 3) and after.has(1), "nothing grew: %s, then %s" % [before, after])


func test_moon_living_records_change() -> void:
	var player := await enter("LivingRecords")
	await stand_on(-8.6, 3.0)
	check(player.get(&"playing"), "no record was turning")
	await use(_handle(player, "Put on \"Bright Moon Waltz\""), "a sleeve")
	await wait_until(func() -> bool: return player.get(&"playing"), 4.0, "the next record")
	equal(player.get(&"record"), 2, "the record on the player")
	_handle(player, "Lift the needle").use(game.player)
	check(not player.get(&"playing"), "it goes on playing")


func test_moon_living_checkers_opponent_plays_by_the_rules() -> void:
	var rules := MoonCheckers.new()
	equal(rules.moves().size(), 7, "first moves")
	seed(4)
	for i: int in 200:
		var ways := rules.moves()
		if ways.is_empty():
			break
		var way := rules.think(2) if rules.turn == -1 else ways.pick_random() as Vector3i
		check(way in ways, "a move that isn't allowed")
		rules.play(way)
	check(rules.count(-1) > rules.count(1), "it lost to chance, %d to %d" % [rules.count(-1), rules.count(1)])
	var table := await enter("LivingCheckers")
	await stand_on(-7.95, 5.3)
	await use(table.get_node(^"Station") as Interactable, "the board")
	table.call(&"choose", 40)
	table.call(&"choose", 33)
	await wait_until(func() -> bool:
		var now := table.call(&"game") as MoonCheckers
		return now.board[33] != 0 and now.turn == 1 and now.board[40] == 0 and now.count(-1) == 12, 6.0, "the machine's answer")
	var state: Dictionary = table.call(&"capture")
	table.call(&"restore", JSON.parse_string(JSON.stringify(state)))
	equal((table.call(&"capture") as Dictionary).board, state.board, "the board after a save")
	game.player.station.leave()


func test_moon_living_checkers_shows_the_moves() -> void:
	var table := await enter("LivingCheckers")
	table.call(&"_new_game")
	equal((table.call(&"choices") as Array).size(), 4, "pieces that can move at the start")
	table.call(&"choose", 40)
	var ways: Array = table.call(&"choices")
	check(not ways.is_empty() and not 40 in ways, "the piece in hand has nowhere to go: %s" % [ways])
	for square: int in ways:
		equal(square / 8, 4, "the row it can go to")


func test_moon_living_sleep_and_read_in_the_bunks() -> void:
	var bunk := await enter("LivingBunk1")
	await stand_on(-12.95, -9.4)
	await use(_handle(bunk, "Draw the curtain"), "the curtain")
	check(bunk.get(&"closed"), "the curtain is still open")
	_handle(bunk, "Open the curtain").use(game.player)
	var bed := bunk.get_node(^"Station") as PropStation
	await use(bed, "the bed")
	await wait_until(func() -> bool: return game.player.station == bed, 1.0, "lying down")
	await physics_frames(5)
	await press(&"fire")
	await wait_until(func() -> bool: return "slept" in base().entries, 9.0, "sleep")
	bed.leave()
	var letter := bunk.find_children("Paper_*", "Document", true, false)[0] as Document
	letter.use(game.player)
	check("letter" in base().entries, "the letter isn't in the log")
	letter.leave()


func test_moon_living_paper_plane_flies_and_lies_there() -> void:
	var bunk := await enter("LivingBunk2")
	await stand_on(-12.95, -9.4)
	if bunk.get(&"closed"):
		_handle(bunk, "Open the curtain").use(game.player)
	await use(_handle(bunk, "Take the paper plane"), "the plane")
	var plane := Hands.of(game.player).item
	check(plane is MoonLivingPlane, "no plane in hand")
	game.player.yaw = PI # Out through the doorway.
	game.player.pitch = 0.0
	await settle()
	plane.on_use.call(game.player)
	check(Hands.of(game.player).item == null, "the plane stayed in hand")
	await wait_until(func() -> bool: return is_instance_valid(plane) and plane.get_parent() is Hands.Dropped, 30.0, "the plane to land")


func test_moon_living_machines_and_doors_work() -> void:
	var washer := await enter("LivingWasher")
	await stand_on(-9.1, -5.2)
	await use(_handle(washer, "Start the washer"), "the washer")
	check(float(washer.get(&"left")) > 0.0, "the washer isn't running")
	await use(_handle(washer, "Stop the washer"), "the washer again")
	var curtain := await enter("LivingCurtain1")
	_handle(curtain, "Draw the curtain").use(game.player)
	check(curtain.get(&"closed"), "the cabin's curtain is still open")
	_handle(curtain, "Open the curtain").use(game.player)
	var fridge := await enter("LivingFridge")
	await stand_on(-16.3, -0.1)
	await use(_handle(fridge, "Open fridge"), "the refrigerator")
	var stall := await enter("LivingStallDoor")
	await stand_on(-15.4, -8.4)
	await use(_handle(stall, "Open the door"), "the door of the stall")


func test_moon_living_darts_and_scale() -> void:
	var board := await enter("LivingDarts")
	board.call(&"_collect")
	for i: int in 3:
		board.call(&"throw_at", Vector2(0, 0.1025))
		await wait_until(func() -> bool: return (board.get(&"stuck") as Array).size() == i + 1, 4.0, "a dart to land")
	check(int(board.get(&"score")) > 0, "three darts at the board scored nothing")
	equal(int(board.get(&"score")), 180, "three darts thrown at the treble twenty")
	check((board.get(&"_card") as Label3D).text.contains("60 + 60 + 60"), "the card doesn't say what each dart is worth")
	var scale := await enter("LivingScale")
	await stand_on(-6.56, -8.45)
	await wait_until(func() -> bool: return absf(float(scale.call(&"pounds_here")) - Player.POUNDS / 6.0) < 1.0, 6.0, "the needle")
