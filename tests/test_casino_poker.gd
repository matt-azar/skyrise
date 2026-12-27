extends CasinoSuite
## The card room: the rules of poker and baccarat, then the tables as a player uses them.


func _hand(text: String) -> Array[int]:
	var codes: Array[int] = []
	for word: String in text.split(" "):
		codes.append("cdhs".find(word[1]) * 13 + "A23456789TJQK".find(word[0]))
	return codes


func _score(text: String) -> int:
	return CasinoPokerHand.score(_hand(text))


func test_casino_poker_hands_rank() -> void:
	var rising: Array[String] = [
		"2c 4d 6h 8s Jc", "2c 4d 6h 9s Jc", "7c 5d 4h 3s Ac", "2c 2d 4h 5s 6c", "2c 2d 4h 5s 7c", "Kc Kd 4h 5s 6c",
		"3c 3d 2h 2s Ac", "Kc Kd 2h 2s 3c", "Kc Kd 3h 3s 2c", "4c 4d 4h 2s 3c", "Ac 2d 3h 4s 5c", "2d 3h 4s 5c 6c",
		"Ac Kd Qh Js Tc", "2c 3c 4c 5c 7c", "Ac 3c 4c 5c 7c", "2c 2d 2h 3s 3c", "3c 3d 3h 2s 2c", "2c 2d 2h 2s 3c",
		"Ac 2c 3c 4c 5c", "2d 3d 4d 5d 6d", "Ad Kd Qd Jd Td"]
	for i: int in rising.size() - 1:
		check(_score(rising[i]) < _score(rising[i + 1]), "%s should lose to %s" % [rising[i], rising[i + 1]])
	equal(_score("Kc Kd 2h 5s 9c 9d 2s"), _score("Kc Kd 9c 9d 5s"), "the third pair plays no part")
	equal(_score("Kc Kd Kh 9c 9d 9s 2s"), _score("Kc Kd Kh 9c 9d"), "two sets of three")
	equal(_score("Ac 2c 3c 4c 9c 5d Kc"), _score("Ac Kc 9c 4c 3c"), "a flush over a straight")
	equal(_score("Ts Js Qs Ks As 2d 2h"), _score("Tc Jc Qc Kc Ac"), "suits don't count")
	equal(CasinoPokerHand.title(_score("Kc Kd 9c 9d 5s")), "two pair, kings and nines", "a hand's name")
	equal(CasinoPokerHand.title(_score("Ts Js Qs Ks As")), "a royal flush", "the best hand's name")


func test_casino_poker_side_pots_ties_and_blinds() -> void:
	# Dealt from the end: seats 1, 2, 0 and again, then a burned card and the board.
	var order := _hand("Ac Kc Qc Ad Kd Qd 2c 3h 7s 9d 2d 4c 2h Jh")
	var used := order.duplicate()
	for code: int in 52:
		if not used.has(code):
			order.append(code)
	order.reverse()
	var game := CasinoPokerGame.new(false, [100, 20, 50] as Array[int])
	check(game.start(order), "no hand was dealt")
	equal(game.button, 0, "the button")
	equal(game.turn, 0, "who starts with three seats")
	check(not game.act(&"raise", 3), "a raise below the smallest one was allowed")
	check(not game.act(&"raise", 101), "a raise with chips nobody has was allowed")
	check(game.act(&"raise", 100), "the all-in was refused")
	check(game.act(&"call"), "seat 1 can't call")
	check(game.act(&"call"), "seat 2 can't call")
	equal(game.phase, CasinoPokerGame.Phase.OVER, "nobody has chips left to bet")
	equal(game.pots.map(func(pot: Dictionary) -> int: return pot.amount), [60, 60], "main and side pot")
	equal(game.stacks, [50, 60, 60] as Array[int], "aces win the main pot, kings the side pot")
	# Two seats that share the board split the pot, and the button posts the small blind.
	order = _hand("2c 3d 2d 3c 5s Tc Jd Qh 5d Kh 5c As")
	used = order.duplicate()
	for code: int in 52:
		if not used.has(code):
			order.append(code)
	order.reverse()
	game = CasinoPokerGame.new(false, [31, 30] as Array[int])
	game.start(order)
	equal([game.bets[0], game.bets[1], game.turn], [1, 2, 0], "blinds with two seats")
	game.act(&"call")
	equal(game.turn, 1, "the big blind may still raise")
	game.act(&"call")
	equal(game.turn, 1, "the button acts last after the flop")
	while game.phase == CasinoPokerGame.Phase.BET:
		game.act(&"call")
	equal(game.stacks, [31, 30] as Array[int], "a split pot")
	# An all-in for less than a full raise doesn't let a seat raise twice.
	game = CasinoPokerGame.new(false, [100, 100, 13] as Array[int])
	game.start()
	game.act(&"raise", 10)
	game.act(&"call")
	check(game.act(&"raise", 13), "the short all-in was refused")
	equal([game.turn, game.legal().call, game.legal().can_raise], [0, 3, false], "answering a short all-in")
	# Folding to one seat gives back what nobody matched.
	game = CasinoPokerGame.new(false, [100, 100, 100] as Array[int])
	game.start()
	game.act(&"raise", 60)
	game.act(&"fold")
	game.act(&"fold")
	equal(game.stacks, [103, 99, 98] as Array[int], "taking the blinds")


func test_casino_poker_thousands_of_hands() -> void:
	seed(1962)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1962
	for i: int in 6000:
		var many := dice.randi_range(2, 6)
		var stacks: Array[int] = []
		for j: int in many:
			stacks.append(dice.randi_range(1, 60))
		var total: int = stacks.reduce(func(a: int, b: int) -> int: return a + b)
		var game := CasinoPokerGame.new(i % 2 == 0 and many < 6, stacks)
		game.button = dice.randi_range(0, many - 1)
		for hand: int in 2:
			if game.start():
				_play_wildly(game, dice, total)


func _play_wildly(game: CasinoPokerGame, dice: RandomNumberGenerator, total: int) -> void:
	var steps := 0
	while game.phase != CasinoPokerGame.Phase.OVER:
		steps += 1
		if steps > 400:
			check(false, "a hand never ends")
			return
		var on_table: int = game.pot() + game.stacks.reduce(func(a: int, b: int) -> int: return a + b)
		if on_table != total or game.stacks.min() < 0 or not game.live[game.turn]:
			check(false, "chips came or went: %s %s" % [game.stacks, game.put])
			return
		if game.phase == CasinoPokerGame.Phase.DRAW:
			var thrown: Array[int] = []
			for place: int in dice.randi_range(0, 3):
				thrown.append(place)
			check(game.exchange(thrown), "a draw was refused")
			continue
		var may := game.legal()
		if game.stacks[game.turn] <= 0 or int(may.call) < 0 or (may.can_raise and int(may.low) <= game.current):
			check(false, "seat %d has nothing to do: %s" % [game.turn, may])
			return
		var luck := dice.randf()
		if luck < 0.15:
			game.act(&"fold")
		elif luck < 0.5 and may.can_raise:
			check(game.act(&"raise", dice.randi_range(may.low, may.high)), "a fair raise was refused")
		else:
			game.act(&"call")
	equal(game.stacks.reduce(func(a: int, b: int) -> int: return a + b), total, "chips after a hand")
	equal(game.gains.reduce(func(a: int, b: int) -> int: return a + b), 0, "gains and losses")
	var seen: Dictionary[int, bool] = {}
	for code: int in game.board + game.cards.reduce(func(a: Array, b: Array) -> Array: return a + b):
		if seen.has(code):
			check(false, "a card was dealt twice")
		seen[code] = true


func test_casino_poker_chairs_play_well() -> void:
	seed(4)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var moods: Dictionary[String, int] = {}
	for is_draw: bool in [true, false]:
		var sum := 0
		var shown := 0
		var hands := 300 if is_draw else 160
		for i: int in hands: # A careful chair against one that never folds or raises.
			var game := CasinoPokerGame.new(is_draw, [100, 100, 100] as Array[int])
			game.button = i % 3
			game.start()
			while game.phase != CasinoPokerGame.Phase.OVER:
				if game.phase == CasinoPokerGame.Phase.DRAW:
					game.exchange(CasinoPokerMind.throw(game.cards[game.turn], {"bluff": 0.0}, dice))
				elif game.turn == 0:
					game.act(&"call")
				else:
					var move := CasinoPokerMind.choose(game, {"tight": 0.1, "push": 0.6, "bluff": 0.15, "nerve": 0.5}, dice, 12)
					moods[move.mood] = int(moods.get(move.mood, 0)) + 1
					check(game.act(move.what, move.to), "a chair made a move that isn't allowed: %s" % move)
			sum += game.gains[0]
			shown += 1 if not game.shown.is_empty() else 0
		print("      draw %s: calling everything made %d in %d hands, %d shown" % [is_draw, sum, hands, shown])
		check(sum < 0, "calling everything wins money")
	for mood: String in ["bluff", "strong", "hoping"]:
		check(moods.get(mood, 0) > 5, "chairs are never " + mood)


# --- At the tables

func _sit(table: Prop, z: float) -> PropStation:
	await stand(table, Vector3(0.62, 0, z))
	var station := table.get_node(^"Station") as PropStation
	await use(station, table.name)
	equal(game.player.station, station, "sitting at " + table.name)
	await wait_until(func() -> bool: return not Input.is_action_pressed(&"fire"), 1.0, "the key to be let go")
	return station


func _key(number: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + number) as Key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


## Plays hands by always checking or calling, until one is won or `most` were dealt.
func _play_until_won(table: CasinoPokerTable, most: int) -> void:
	for i: int in most:
		if table.won > 0:
			return
		await press(&"fire")
		check(table.game != null, "no hand was dealt")
		var deadline := Engine.get_physics_frames() + 180 * Engine.physics_ticks_per_second
		while not (table.is_waiting() and not table._playing):
			if table.game.phase == CasinoPokerGame.Phase.DRAW and table.game.turn == 0 and table.game.events.is_empty():
				await _key(1)
				await _key(3)
				equal(table.throwing, [0, 2] as Array[int], "cards marked to throw away")
				await press(&"fire")
			elif not table.choices.is_empty():
				var free := String(table.choices[0].label) == "Check"
				await _key(1 if free else 2)
			await get_tree().physics_frame
			if Engine.get_physics_frames() > deadline:
				check(false, "the hand got stuck")
				return


func test_casino_poker_draw_table_plays() -> void:
	seed(21)
	var table := await enter("PokerParlor") as CasinoPokerTable
	table._dice.seed = 21
	var before := Casino.chips(table)
	await _sit(table, 1.25)
	await _play_until_won(table, 60)
	check(table.won > 0, "sixty hands without a pot")
	check(casino().has_star(table, "poker"), "winning a pot lights no star")
	var owned := Casino.chips(table)
	check(owned != before, "nothing was won or lost")
	# Leaving in the middle keeps the hand and costs nothing.
	await press(&"fire")
	await wait_until(func() -> bool: return table.game.turn == 0 and not table.choices.is_empty(), 60.0, "the player's turn")
	var codes: Array = (table.game.cards[0] as Array).duplicate()
	await press(&"leave")
	equal(game.player.station, null, "standing up")
	equal(Casino.chips(table), owned, "chips after walking away")
	await get_tree().create_timer(1.0).timeout
	await _sit(table, 1.25)
	await wait_until(func() -> bool: return not table.choices.is_empty(), 5.0, "the hand to go on")
	equal(table.game.cards[0], codes, "the cards after coming back")
	await press(&"leave")
	await get_tree().create_timer(0.5).timeout
	var kept: Dictionary = JSON.parse_string(JSON.stringify(table.capture()))
	table.restore({})
	equal(table.won, 0, "pots won in an empty save")
	table.restore(kept)
	equal([table.stacks, table.won], [table.stacks, int(kept.won)], "the table after loading")
	equal(table.stacks[1], int(kept.stacks[1]), "a chair's chips after loading")
	check(table.is_waiting(), "a restored table is still in a hand")


func test_casino_poker_feature_table_and_bracelet() -> void:
	var table := await enter("PokerFeature") as CasinoPokerTable
	table._dice.seed = 5
	Casino.pay(table, 400)
	# Every chair but Dutch is gone, and Dutch has little left.
	table.restore({"stacks": [600, 6, 0, 0, 0, 0], "button": 1})
	var display := await enter("PokerCase") as CasinoPokerCase
	check(not display.is_open, "the case was open from the start")
	await _sit(table, 1.25)
	# Aces for the player and rags for Dutch. The button deals to the other seat first.
	var hands := _hand("7d Ac 2h Ad 3c Kc Kd 9s 4c 8h 5d Jh")
	for i: int in 30:
		if table.stacks[1] == 0:
			break
		var deck := hands.duplicate()
		for code: int in 52:
			if not deck.has(code):
				deck.append(code)
		deck.reverse()
		table.game = null
		table._last_button = 1 # So the player has the button and is dealt second.
		table.deal(deck)
		while table._playing:
			if not table.choices.is_empty():
				while table._sizes(table.game.legal()).size() > 1 and table._size < table._sizes(table.game.legal()).size() - 1:
					await press(&"right")
				await _key(table.choices.size())
			await get_tree().physics_frame
	equal(table.stacks[1], 0, "Dutch's chips")
	check(display.is_open, "an empty table does not open the case")
	check(not table.ivy.codes.is_empty(), "the reserved seat got no cards")
	check(CasinoPokerHand.score(table.ivy.codes + table.game.board) < table.game.worth(0), "the reserved seat would have won")
	equal(Casino.chips(table), 606, "chips after taking the last of Dutch's")
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout
	var looks := table.ivy.looks
	await stand(table, Vector3(0.0, 0, -1.75))
	await use(table.ivy._look, "the reserved seat's cards")
	equal(table.ivy.looks, looks + 1, "looking at the reserved seat's cards")
	await stand(display, Vector3(0, 0, 0.9))
	await use(display._use, "the bracelet")
	check(display.worn, "the bracelet stayed in the case")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(display.capture()))
	display.restore({})
	check(not display.is_open, "the case is open in an empty save")
	display.restore(kept)
	check(display.is_open and display.worn, "the bracelet was forgotten")
	# Every chair and its habit can be used without errors.
	for i: int in table.charms.size():
		table.charms[i].fidget(table._chairs[i])
	await get_tree().create_timer(2.0).timeout


func test_casino_poker_baccarat_rules() -> void:
	# Which third cards of the player make the banker draw, for the banker's 0 to 7.
	var draws: Array[String] = ["0123456789", "0123456789", "0123456789", "012345679", "234567", "4567", "67", ""]
	var with_points: Array[int] = [9, 0, 1, 2, 3, 4, 5, 6, 7, 8] # Codes worth 0 to 9.
	for mine: int in 8:
		for third: int in 10:
			var player: Array[int] = [with_points[0], with_points[5], with_points[third]]
			var banker: Array[int] = [with_points[0], with_points[mine]]
			equal(CasinoPokerBaccarat.banker_draws(player, banker), draws[mine].contains(str(third)), "banker's %d against a %d" % [mine, third])
	check(not CasinoPokerBaccarat.player_draws([8, 9] as Array[int], [9, 9] as Array[int]), "a natural drew a card")
	var won := {"player": 0, "banker": 0, "tie": 0}
	seed(8)
	for i: int in 300:
		var shoe := HotelPlayingCard.shuffled(8)
		for j: int in 60:
			won[CasinoPokerBaccarat.coup(shoe).winner] += 1
	# In the long run 44.6, 45.9 and 9.5 in a hundred.
	check(absf(won.player / 180.0 - 44.6) < 1.6 and absf(won.banker / 180.0 - 45.9) < 1.6 and absf(won.tie / 180.0 - 9.5) < 1.0, "odd odds: %s" % won)


func test_casino_poker_baccarat_table_plays() -> void:
	var rope := await enter("PokerRope") as CasinoPokerRope
	await stand(rope, Vector3(0, 0, 1.2))
	await use(rope._hook, "the rope")
	check(rope.open and rope._wall.disabled, "the rope still blocks the way")
	var table := await enter("PokerBaccarat") as CasinoPokerBaccaratTable
	await _sit(table, 1.2)
	var chips := Casino.chips(table)
	for i: int in 25: # The banker, until it has won once.
		await _key(2)
		check(table.phase != CasinoPokerBaccaratTable.Phase.BET, "nothing was dealt")
		while table.phase != CasinoPokerBaccaratTable.Phase.BET:
			if table._turning != null:
				Input.action_press(&"fire")
				await wait_until(func() -> bool: return table._turning == null, 5.0, "the card to turn")
				Input.action_release(&"fire")
			await get_tree().physics_frame
		equal(table.results.size(), i + 1, "beads on the board")
		if table.won > 0:
			break
	check(table.won > 0 and casino().has_star(table, "baccarat"), "winning lights no star")
	check(table.owed == 10, "no commission was written down")
	equal(Casino.chips(table), chips + 10 - 10 * table.results.slice(0, -1).count("player"), "chips at the end")
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout
	var kept: Dictionary = JSON.parse_string(JSON.stringify(table.capture()))
	table.restore({})
	table.restore(kept)
	equal(table.results.size(), (kept.results as Array).size(), "beads after loading")
	equal(table.owed, 10, "commission after loading")


func test_casino_poker_dealing_school() -> void:
	var desk := await enter("PokerDesk") as CasinoPokerRiffle
	await stand(desk, Vector3(0, 0, 0.95))
	await use(desk.get_node(^"Station") as PropStation, "the riffle desk")
	await press(&"fire")
	for i: int in CasinoPokerRiffle.DROPS:
		await press(&"left" if i % 2 == 0 else &"right")
		await get_tree().create_timer(0.16).timeout
	equal(desk.best, 100, "an even riffle")
	check(desk.passed, "a perfect riffle does not pass")
	await press(&"fire")
	for i: int in CasinoPokerRiffle.DROPS:
		desk.drop(-1)
	equal(desk.phase, CasinoPokerRiffle.Phase.DONE, "the end of a bad riffle")
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout
	var tower := await enter("PokerCardHouse") as CasinoPokerHouse
	await stand(tower, Vector3(0, 0, 0.9))
	await use(tower.get_node(^"Station") as PropStation, "the card house")
	for i: int in tower._plan.size():
		await wait_until(func() -> bool: return absf(tower._sway) < 0.1, 5.0, "a steady hand")
		await press(&"fire")
	equal([tower.pieces, tower.houses], [9, 1], "a finished house")
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout
	var kept: Dictionary = JSON.parse_string(JSON.stringify(tower.capture()))
	tower.restore({})
	equal(tower._built.size(), 0, "pieces in an empty save")
	tower.restore(kept)
	equal(tower._built.size(), 9, "pieces after loading")
	await use(tower._blow, "the house, to blow on it")
	equal(tower.pieces, 0, "pieces after blowing")
	await get_tree().create_timer(2.0).timeout
	var shuffler := await enter("PokerShuffler") as CasinoPokerShuffler
	shuffler.pull()
	await wait_until(func() -> bool: return not shuffler.running, 5.0, "the machine")
	equal(shuffler.deck.size(), 52, "cards in the machine")
	shuffler.turn_top()
	shuffler.turn_top()
	var tray := await enter("PokerTray") as CasinoPokerTray
	await stand(tray, Vector3(0, 0, 0.9))
	await use(tray._handle, "the chip tray")
	await wait_until(func() -> bool: return not tray._busy, 5.0, "the chips")
	check(tray.stacked, "the chips are still in a heap")
	var stud := await enter("PokerStud") as CasinoPokerStud
	for i: int in 4:
		stud.turn(i)
	check(not stud.open.has(false), "a hand stayed down")
	stud.restore(JSON.parse_string(JSON.stringify(stud.capture())) as Dictionary)
	await stud.deal()
	check(stud.open.count(true) == 0, "new hands were dealt face up")


func test_casino_poker_hat_can_be_hit() -> void:
	var hat := await enter("PokerHat") as CasinoPokerHat
	(hat.get(&"_dice") as RandomNumberGenerator).seed = 3
	await stand(hat, Vector3(0, 0, 0.75))
	await use(hat.get_node(^"Station") as PropStation, "the pack by the hat")
	await get_tree().create_timer(0.3).timeout # The station ignores a key that was down before it began.
	# Held through the real key once, then thrown well a whole pack.
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return hat.power > 0.3, 5.0, "the arm to draw back")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return hat.thrown == 1 and hat.flying == null, 5.0, "a card to land")
	check((hat.get(&"_last_pitch") as Node3D).visible, "nothing shows how hard the last card was thrown")
	for i: int in 12:
		hat.pitch(0.62)
		await wait_until(func() -> bool: return hat.flying == null, 5.0, "a card to land")
	check(hat.landed >= 8, "a straight throw of the right strength lands %d of 12" % hat.landed)
	equal(hat.best, hat.landed, "the best round")
	await press(&"leave")
	await get_tree().create_timer(0.6).timeout
