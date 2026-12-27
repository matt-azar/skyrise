extends RestaurantSuite
## The bar of the restaurant: absinthe, the violin machine, dominoes and small drinks.


func test_restaurant_bar_absinthe_is_made_slowly() -> void:
	var bar := await enter("BarAbsinthe") as RestBarAbsinthe
	var station := bar.get_node(^"Station") as PropStation
	await reach(bar, Vector3(0.05, -1.1, 0.75), station, "the fountain")
	await wait_until(func() -> bool: return station.in_use(), 2.0, "standing at the fountain")
	Input.action_press(&"fire") # The bottle is chosen first. Hold to pour.
	await wait_until(func() -> bool: return bar.glass.dose >= 1.0, 6.0, "the dose up to the line")
	Input.action_release(&"fire")
	await physics_frames(3)
	check(bar.glass.cloud() == 0.0, "the drink was cloudy before any water")
	bar.press("spoon")
	bar.press("sugar")
	check(bar.sugar == 1.0, "no sugar on the spoon")
	await press(&"forward")
	equal(bar.notch, 1, "the tap after one turn")
	await wait_until(func() -> bool: return bar.glass.water > 0.35, 14.0, "the drink to cloud")
	check(bar.glass.cloud() > 0.2 and bar.glass.cloud() < 1.0, "it did not cloud little by little")
	var state := saved(bar)
	await wait_until(func() -> bool: return bar.glass.water > 0.95, 20.0, "a full glass")
	check(bar.glass.haste < 0.01, "a drip counted as haste")
	bar.take(game.player)
	var held := Hands.of(game.player).item
	check(held != null and held.id == &"absinthe", "no glass in hand")
	check(RestBarAbsinthe.quality(held.data) > 0.9, "a careful drink was called poor")
	check(not station.in_use(), "still standing at the fountain with a glass")
	check(bar.glass.is_empty(), "no clean glass was put out")
	bar.restore(state)
	check(bar.glass.water > 0.3 and bar.glass.dose == 1.0 and bar.spoon, "a drink on the way was forgotten")


func test_restaurant_bar_hurried_absinthe_is_murky() -> void:
	var bar := await enter("BarAbsinthe") as RestBarAbsinthe
	bar.glass.dose = 1.0
	(bar.get_node(^"Station") as PropStation).use(game.player)
	await physics_frames(2)
	bar.turn_tap(3)
	await wait_until(func() -> bool: return Captions.showing(bar).contains("too fast"), 4.0, "a word about the hurry")
	await wait_until(func() -> bool: return bar.notch == 0, 8.0, "the tap to shut itself")
	check(bar.glass.haste > 0.8, "a stream was not a hurry")
	bar.take(game.player)
	check(RestBarAbsinthe.quality(Hands.of(game.player).item.data) < 0.5, "murk was called good")


func test_restaurant_bar_green_hour_passes() -> void:
	var green := await enter("BarGreen") as RestBarGreen
	await stand(green, Vector3(0, -0.0, 1.0))
	RestBarAbsinthe.give(game.player, {"dose": 1.0, "water": 1.0, "haste": 0.0, "left": 1.0, "sweet": true})
	for i: int in 3:
		await press(&"use_held")
		await physics_frames(2)
	equal(Hands.of(game.player).item.id, &"empty_glass", "what is left after three sips")
	check(green.left > 50.0, "no green hour")
	await wait_until(func() -> bool: return green.is_out(), 6.0, "a dragonfly where nobody looks")
	check(not restaurant().is_watched(green.to_global((green.SPOTS[green._spot] as Array)[0])), "it came in plain sight")
	green.left = 0.5
	await wait_until(func() -> bool: return not green.is_processing(), 12.0, "the hour to end")


func test_restaurant_bar_nobody_drinks_and_pays() -> void:
	var place := await enter("BarLast") as Prop
	RestBarAbsinthe.give(game.player, {"dose": 1.0, "water": 1.0, "haste": 0.0, "left": 1.0, "sweet": true})
	await reach(place, Vector3(-0.55, -1.1, 0.75), find(place, "Serve M. Personne"), "his place")
	check(Hands.of(game.player).item == null, "the glass was not set down")
	await physics_frames(30)
	look_at_point(place.global_position + Vector3(4, 1, 8))
	await wait_until(func() -> bool: return bool(place.get("coin")), 14.0, "a coin from nobody")
	equal(RestBarTab.nights(place), 1, "glasses on his tab")
	var state := saved(place)
	place.call("use", game.player)
	check(not bool(place.get("coin")), "the coin stayed")
	place.call("restore", state)
	check(bool(place.get("coin")), "the coin was forgotten")


func test_restaurant_bar_violins_play_stop_and_go_on() -> void:
	var machine := await enter("BarViolina") as RestBarViolina
	await reach(machine, Vector3(0.45, 0, 1.15), find(machine, "Start the machine"), "the lever")
	check(machine.playing, "the lever did not start it")
	await wait_until(func() -> bool: return machine.at > 6.0, 10.0, "six seconds of music")
	check(machine._pressed.max() >= 0, "no lever presses a string")
	machine.set_playing(false)
	var stopped := machine.at
	var state := saved(machine)
	await physics_frames(20)
	equal(machine.at, stopped, "where it stopped")
	machine.set_playing(true)
	check(machine.at >= stopped, "it began again from the start")
	machine.choose("diva")
	await wait_until(func() -> bool: return machine.playing and machine.roll == "diva", 6.0, "another roll to start")
	machine.at = machine.seconds() - 0.2
	await wait_until(func() -> bool: return not machine.playing, 3.0, "the end of the roll")
	equal(machine.at, 0.0, "the paper after it ran back")
	machine.restore(state)
	equal(machine.roll, "je_te_veux", "the roll after a visit")
	check(absf(machine.at - stopped) < 0.1 and not machine.playing, "where it had stopped was forgotten")
	await wait_until(func() -> bool: return not machine.is_processing(), 4.0, "the machine to rest")


func test_restaurant_bar_rolls_match_their_music() -> void:
	var rolls: Dictionary = Building.read_json(RestBarViolina.ROLLS)
	equal(rolls.size(), 3, "rolls")
	for id: String in rolls:
		var length := Sounds.stream("restaurant_bar_" + id).get_length()
		check(absf(length - float(rolls[id].seconds)) < 0.2, id + " and its paper are not equally long")
		check(length > 40.0 and length < 90.0, id + " is too long or too short")


func test_restaurant_bar_domino_rules() -> void:
	for round_: int in 40: # Whole games, both hands played plainly.
		var game_ := RestBarDominoGame.new()
		game_.deal()
		var steps := 0
		while not game_.over and steps < 200:
			steps += 1
			if game_.turn == RestBarDominoGame.NOBODY:
				game_.nobody_moves()
				continue
			if not game_.can_play(RestBarDominoGame.YOU):
				game_.draw(RestBarDominoGame.YOU)
				continue
			for tile: Array in (game_.hands[0] as Array).duplicate():
				if game_.play(RestBarDominoGame.YOU, tile, 0) or game_.play(RestBarDominoGame.YOU, tile, 1):
					break
		check(game_.over and game_.winner >= 0, "a game never ended")
		equal(game_.hands[0].size() + game_.hands[1].size() + game_.stock.size() + game_.arms[0].size() + game_.arms[1].size() + 1, 28, "tiles")
		for arm: Array in game_.arms:
			for i: int in range(1, arm.size()):
				equal(arm[i][0], arm[i - 1][1], "numbers that touch")


func test_restaurant_bar_dominoes_move_only_unwatched() -> void:
	var table := await enter("BarDominoes") as RestBarDominoes
	var station := table.get_node(^"Station") as PropStation
	await reach(table, Vector3(0.75, 0, 0.55), station, "the dominoes")
	await wait_until(func() -> bool: return station.in_use(), 2.0, "sitting down to play")
	if table.game.turn == RestBarDominoGame.NOBODY: # Not possible, but do not hang.
		table.act()
	while not table.game.can_play(RestBarDominoGame.YOU):
		table.act()
	var mine: Array = table.game.hands[RestBarDominoGame.YOU]
	for i: int in mine.size():
		if table.game.fits(mine[i], 0) or table.game.fits(mine[i], 1):
			table._chosen = i
	table._refresh()
	await get_tree().create_timer(0.4).timeout
	for i: int in mine.size(): # Tiles that fit stand higher than those that don't.
		var fits := table.game.fits(mine[i], 0) or table.game.fits(mine[i], 1)
		equal(table._tiles[table._name(mine[i])].position.y > RestBarDominoes.TOP + 0.024, fits, "tile %s stands up" % [mine[i]])
	await press(&"fire")
	if table.game.over or table.game.turn != RestBarDominoGame.NOBODY:
		return # Nobody had nothing to say.
	var before: int = table.game.hands[1].size() + table.game.stock.size()
	await physics_frames(60)
	equal(table.game.hands[1].size() + table.game.stock.size(), before, "tiles while the table was watched")
	var seen: Array[bool] = [false]
	var watching := func() -> void: seen[0] = restaurant().is_watched(table.to_global(Vector3(0, 0.76, 0)))
	table.act()
	await wait_until(func() -> bool:
		if table.game.turn == RestBarDominoGame.NOBODY and not table.game.over:
			return false
		watching.call()
		return true, 5.0, "nobody's move")
	check(not seen[0], "it was played in plain sight")
	await wait_until(func() -> bool: return not table._looking_away, 5.0, "looking back")
	check(table._last.visible, "his last tile is not marked")
	var state := saved(table)
	table.game.deal()
	table.restore(state)
	equal(JSON.stringify(saved(table).game), JSON.stringify(state.game), "the game after a visit")


func test_restaurant_bar_bottles_and_beer() -> void:
	var back := await enter("BarBack") as RestBarBack
	await reach(back, Vector3(-1.1, 0, 1.05), find(back, "Lift the crème de cassis"), "a bottle")
	equal(Hands.of(game.player).item.id, &"bar_bottle:cassis", "what was lifted")
	await press(&"use_held")
	check(Captions.showing(back).contains("currants"), "it smells of nothing")
	back.use_glass(game.player, 0)
	await wait_until(func() -> bool: return back.poured[0] == "cassis", 4.0, "a glass to be poured")
	var state := saved(back)
	await use(find(back, "Put a bottle back"), "its place on the shelf")
	check(Hands.of(game.player).item == null, "the bottle is still in hand")
	back.use_glass(game.player, 0)
	equal(Hands.of(game.player).item.title, "Crème de cassis", "the drink")
	back.slide("right", true)
	back.restore(state)
	equal(back.poured[0], "cassis", "the glass after a visit")
	var taps := await enter("BarTaps") as Prop
	await reach(taps, Vector3(0.1, -1.1, 0.95), find(taps, "Pull a brown"), "a tap")
	await wait_until(func() -> bool: return (taps.get("filled") as Array)[1] > 0.5, 6.0, "a glass of beer")
	await use(find(taps, "Take the brown"), "the beer")
	equal(Hands.of(game.player).item.title, "Brown beer", "the beer")


func test_restaurant_bar_small_things() -> void:
	var saucer := await enter("BarSaucer") as Prop
	await reach(saucer, Vector3(0.1, 0, -0.9), find(saucer, "Pour a little milk"), "the jug")
	await wait_until(func() -> bool: return bool(saucer.get("full")), 4.0, "milk")
	look_at_point(saucer.global_position + Vector3(0, 2, -9))
	await wait_until(func() -> bool: return not bool(saucer.get("full")), 12.0, "a cat nobody sees")
	saucer.call("restore", saved(saucer))
	equal(int(saucer.get("times")), 1, "visits of the cat")
	var stand_ := await enter("BarCoats") as Prop
	await reach(stand_, Vector3(0.85, 0, -0.5), find(stand_, "Take the hat"), "the hat")
	equal(Hands.of(game.player).item.id, &"hat", "the hat")
	await use(find(stand_, "Use the hook"), "the hook")
	check(Hands.of(game.player).item == null, "the hat was not hung up")
	var glass := await enter("BarBarometer") as Prop
	await reach(glass, Vector3(0, -1.32, 0.9), find(glass, "Tap the glass"), "the barometer")
	equal(int(glass.get("taps")), 1, "taps")
	for id: String in ["BarMatches", "BarAshtray"]:
		var thing := await enter(id)
		await reach(thing, Vector3(0.25, -0.74, -0.95), thing.find_children("*", "Area3D", true, false)[0] as Interactable, id)
	equal(Hands.of(game.player).item.id, &"matches", "the matches")
