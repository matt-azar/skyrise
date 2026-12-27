extends CasinoSuite
## The pit: craps, roulette, blackjack, the birdcage, the pit boss's stand and the reserved table.


func _click(station: PropStation, what: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = what
		event.pressed = down
		station._station_input(event)


func _key(station: PropStation, number: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + number) as Key
	event.pressed = true
	station._station_input(event)


func test_casino_pit_craps_book_pays_the_true_amounts() -> void:
	var book := CasinoPitCrapsBook.new()
	book.add("pass", 5)
	equal(book.roll(3, 3).what, "point", "six on the come-out")
	check(not book.refusal("pass", 5).is_empty(), "a late line bet was taken")
	check(book.refusal("odds", 10).is_empty() and not book.refusal("odds", 15).is_empty(), "odds are not double at most")
	book.add("odds", 10)
	book.add("hard8", 5)
	book.add("place8", 6)
	book.add("place5", 5)
	var roll := book.roll(4, 4)
	equal(roll.change, 45 + 7, "hard eight and the place bet")
	book.add("come", 5)
	equal(book.roll(5, 4).change, 0, "the come bet moves to nine")
	equal(book.bets.get("come9"), 5, "come bet on nine")
	equal(book.roll(6, 3).change, 5, "nine again")
	check(not book.bets.has("come9"), "the come bet stayed up")
	roll = book.roll(4, 2)
	equal(roll.change, 5 + 12, "line and six to five on ten")
	check(roll.made, "the point was not made")
	book.bets.clear()
	book.add("dont_pass", 10)
	equal(book.roll(6, 6).change, 0, "twelve is barred")
	book.roll(2, 2)
	book.add("odds", 20)
	equal(book.roll(5, 2).change, 10 + 10, "seven out for the don't side, one to two on four")
	book.bets.clear()
	book.add("dont_pass", 10)
	book.roll(2, 2)
	book.add("odds", 20)
	equal(book.roll(3, 1).change, -30, "the four beats the don't side")
	book.bets.clear()
	for bet: Array in [["field", 2, 2, 5], ["field", 6, 6, 10], ["any7", 3, 4, 20], ["any_craps", 1, 2, 35], ["yo", 5, 6, 75], ["aces", 1, 1, 150], ["yo", 1, 1, -5], ["place4", 3, 4, 0]]:
		book.point = 0
		book.bets.clear()
		book.add(bet[0], 5)
		equal(book.roll(bet[1], bet[2]).change, bet[3], "%s on %d and %d" % bet.slice(0, 3))
	for number: int in range(1, 7):
		equal(CasinoPitDice.read(CasinoPitDice.showing(number, Basis.from_euler(Vector3(number, 2.0, 0.7)))), number, "a die turned to show")


func test_casino_pit_craps_throws_real_dice() -> void:
	var table := await enter("PitCraps") as CasinoPitCraps
	await stand(table, Vector3(-0.3, 0, 1.4))
	var station := table.get_node(^"Station") as PropStation
	await use(station, "the craps table")
	equal(game.player.station, station, "station in use")
	table._point_at("pass")
	_click(station, &"fire")
	equal(table.book.bets.get("pass"), 5, "chips on the line")
	equal(table.free_chips(), Casino.START - 5, "chips left")
	var seen: Dictionary[int, int] = {}
	for i: int in 14:
		await wait_until(func() -> bool: return table.state == CasinoPitCraps.State.BET, 20.0, "the dice to come back")
		if not table.book.bets.has("pass") and table.book.point == 0:
			table.bet("pass")
		_click(station, &"extra")
		equal(table.state, CasinoPitCraps.State.AIM, "dice in hand")
		if i < 2: # Once by the keys
			var hold := InputEventAction.new()
			hold.action = &"fire"
			hold.pressed = true
			station._station_input(hold)
			await get_tree().create_timer(0.75, false).timeout
			hold = hold.duplicate()
			hold.pressed = false
			station._station_input(hold)
		else:
			table.throw(randf_range(0.1, 1.0), randf_range(-1.0, 1.0))
		equal(table.state, CasinoPitCraps.State.ROLLING, "dice in the air")
		await wait_until(func() -> bool: return table.state != CasinoPitCraps.State.ROLLING, 12.0, "the dice to settle")
		if table.state == CasinoPitCraps.State.SHOWING and table.dice[0].visible:
			for shown: int in table.last:
				seen[shown] = seen.get(shown, 0) + 1
			for die: RigidBody3D in table.dice:
				check(absf(die.position.x) < 1.6 and absf(die.position.z) < 0.57 and die.position.y > CasinoPitCraps.TOP, "a die at %s" % die.position)
	print("craps: %d rolls counted of 14, faces %s" % [table.rolls, seen])
	check(table.rolls >= 11, "only %d of 14 throws counted" % table.rolls)
	check(seen.size() >= 4, "the dice only showed %s" % seen)
	await wait_until(func() -> bool: return table.state == CasinoPitCraps.State.BET, 20.0, "the dice to come back")
	# Make a point for the star.
	table.book.point = 0
	table.book.bets.clear()
	table.bet("pass")
	table.settle(2, 4)
	await wait_until(func() -> bool: return table.state == CasinoPitCraps.State.BET, 8.0, "the puck")
	equal(table._puck_words.text, "ON", "the puck")
	table._point_at("odds")
	_click(station, &"fire")
	var kept: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.restore({})
	equal(table.book.point, 0, "point in an empty game")
	table.restore(kept)
	equal([table.book.point, table.book.bets.get("pass"), table.book.bets.get("odds")], [6, 5, 5], "what was saved")
	(Casino.book(table, "stars") as Dictionary).clear() # The throws above may have won it.
	var chips := Casino.chips(table)
	table.settle(3, 3)
	equal(Casino.chips(table), chips + 11, "chips after making six")
	check(Casino.has_star(table, "craps"), "no star for a point made")
	await wait_until(func() -> bool: return table.state == CasinoPitCraps.State.BET, 8.0, "the end")
	station.leave()
	equal(Engine.physics_ticks_per_second, 60, "physics steps afterward")


func _wait_for(table: CasinoPitBlackjack, phase: CasinoPitBlackjack.Phase, what: String) -> void:
	await wait_until(func() -> bool: return table.phase == phase, 12.0, what)


func test_casino_pit_blackjack_deals_by_its_rules() -> void:
	equal(CasinoPitBlackjack.value([0, 13, 8] as Array[int]), 21, "two aces and a nine")
	check(CasinoPitBlackjack.is_soft([0, 5] as Array[int]) and not CasinoPitBlackjack.is_soft([0, 5, 9] as Array[int]), "soft hands")
	var table := await enter("PitBlackjackLong") as CasinoPitBlackjack
	var filler: Array[int] = []
	filler.assign(range(52) + range(52))
	await stand(table, Vector3(0, 0, 1.1))
	var station := table.get_node(^"Station") as PropStation
	await use(station, "the blackjack table")
	# Dealt from the back: 8, 10 down, 8, 7 up. Split, 3 and 10. Double the eleven with a 10.
	table.deck.assign(filler + [9, 9, 2, 6, 7, 9, 7])
	_click(station, &"right")
	_click(station, &"left")
	_click(station, &"fire")
	await _wait_for(table, CasinoPitBlackjack.Phase.PLAY, "the deal")
	equal(table.choices(), ["Hit", "Stand", "Double", "Split"] as Array[String], "choices with two eights")
	equal(table._mine[0].text, "16", "the hand's total on the table")
	_key(station, 4)
	await _wait_for(table, CasinoPitBlackjack.Phase.BUSY, "the split")
	await _wait_for(table, CasinoPitBlackjack.Phase.PLAY, "the split hands")
	# The next card is one of the filler's, a king.
	_key(station, 3)
	await wait_until(func() -> bool: return table.active == 1 and table.phase == CasinoPitBlackjack.Phase.PLAY, 6.0, "the second hand")
	equal([table._mine[0].text, table._mine[1].text], ["21", "18"], "both totals after a split")
	_key(station, 2)
	await _wait_for(table, CasinoPitBlackjack.Phase.BET, "the dealer")
	equal(table.last_change, 15, "twenty-one doubled and eighteen beat 17")
	check(Casino.has_star(table, "blackjack"), "no star")
	# A soft 17 is hit here: ace up, six under. Insurance refused by the price of it.
	table.deck.assign(filler + [3, 0, 9, 5, 9])
	table.deal()
	await _wait_for(table, CasinoPitBlackjack.Phase.INSURE, "insurance")
	_key(station, 1)
	await _wait_for(table, CasinoPitBlackjack.Phase.PLAY, "the peek")
	_key(station, 2)
	await _wait_for(table, CasinoPitBlackjack.Phase.BET, "the dealer to draw")
	equal(table.last_change, -5 - 2, "20 loses to 21 drawn to a soft 17, and the insurance")
	station.leave()
	await get_tree().create_timer(0.7, false).timeout
	var short := await enter("PitBlackjackShort") as CasinoPitBlackjack
	short.hands = []
	short.deck.assign(filler + [1, 6, 9, 6, 8])
	short.deal()
	await _wait_for(short, CasinoPitBlackjack.Phase.PLAY, "the short table")
	equal(short.hands[0].bet, 25, "smallest bet at the short table")
	check(not short.choices().has("Double"), "doubling on %d" % CasinoPitBlackjack.value(short._codes(0)))


func test_casino_pit_roulette_spins_and_pays() -> void:
	var table := await enter("PitRoulette") as CasinoPitRoulette
	equal(table.spots.size(), 38 + 1 + 57 + 4 + 12 + 1 + 2 + 22 + 11 + 12 - 1, "places for a chip")
	equal(table.spot_at(Vector2(1.5, 2.5)), "1", "the middle of one")
	equal(table.spot_at(Vector2(2.02, 2.48)), "1-4", "the line between")
	equal(table.spot_at(Vector2(2.03, 1.97)), "1-2-4-5", "the corner")
	equal(table.spot_at(Vector2(1.5, 3.02)), "1-2-3", "the street")
	equal(table.spot_at(Vector2(1.0, 3.05)), "0-00-1-2-3", "the top line")
	equal(table.spot_at(Vector2(6.0, 4.5)), "Red", "red")
	await stand(table, Vector3(0.1, 0, 1.2))
	var station := table.get_node(^"Station") as PropStation
	await use(station, "the roulette table")
	table._point_at("17")
	_click(station, &"fire")
	table._point_at("Red")
	_key(station, 2)
	_click(station, &"fire")
	equal([table.bets.get("17"), table.bets.get("Red")], [5, 25], "bets laid")
	var seen: Dictionary[int, bool] = {}
	for i: int in 5:
		var chips := Casino.chips(table)
		_click(station, &"extra")
		check(table.spinning, "the wheel stands still")
		await wait_until(func() -> bool: return not table.spinning, 40.0, "the ball")
		seen[table.result] = true
		equal(Casino.chips(table), chips + table.last_change, "chips after %d" % table.result)
		equal(table._order[table._pocket_under()], table.result, "the pocket the ball lies in")
		await wait_until(func() -> bool: return table._look <= 0.0, 6.0, "the view of the table")
	check(seen.size() >= 3, "the ball keeps falling in the same place: %s" % seen)
	table.bets.clear()
	table.place("17-20", 5)
	table.place("Black", 5)
	table.settle_on(17)
	equal(table.last_change, 90, "a split and black")
	check(Casino.has_star(table, "roulette"), "no star")
	table.place("0-00-1-2-3", 5)
	table.settle_on(37)
	equal(table.last_change, 30, "the top line pays 6 to 1")
	table.place("Even", 5)
	table.settle_on(0)
	equal(table.last_change, -5, "zero is not even")
	var kept: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.restore({})
	table.restore(kept)
	equal(table.history.slice(0, 3), [0, 37, 17] as Array[int], "the board after loading")
	equal(table._board[1].text, "00", "the board's words")


func test_casino_pit_stand_birdcage_and_ivy() -> void:
	var stand_ := await enter("PitBoss") as CasinoPitBoss
	var table := await enter("PitCraps") as CasinoPitCraps
	await stand(stand_, Vector3(0, 0, 0.95))
	await use(stand_._drawer.get_node(^"DrawerPull") as Interactable, "the drawer")
	check(stand_.is_open, "the drawer stuck")
	await get_tree().create_timer(0.6, false).timeout
	await use(stand_._loaded_handle, "the loaded dice")
	check(Hands.has(stand_, "casino_pit_dice:ivory"), "no dice in hand")
	Hands.of(game.player).item.on_use.call(game.player)
	(table.get_node(^"Station") as PropStation).use(game.player)
	equal(table.kind, "ivory", "dice in play")
	var sum := 0
	for i: int in CasinoPitCraps.PATIENCE:
		table.pick_up()
		table.throw(0.7, 0.0)
		await wait_until(func() -> bool: return table.state == CasinoPitCraps.State.SHOWING, 12.0, "the dice")
		sum += table.last[0] + table.last[1] if not table.last.is_empty() else 0
		await wait_until(func() -> bool: return table.state == CasinoPitCraps.State.BET, 12.0, "the dice to come back")
	print("craps: loaded dice average %.1f" % (sum / float(CasinoPitCraps.PATIENCE)))
	await wait_until(func() -> bool: return table.kind == "red" or table._warm < CasinoPitCraps.PATIENCE, 3.0, "Lena to want them back")
	table._station.leave()
	await get_tree().create_timer(0.7, false).timeout # The camera steps back.
	# Switches
	var talked := CasinoPitHouse.talks(stand_)
	var switches := stand_.get_children().filter(func(node: Node) -> bool: return node is Interactable and String((node as Interactable).prompt).begins_with("Switch Lena"))
	await stand(stand_, Vector3(-0.2, 0, 0.8))
	await use(switches[0] as Interactable, "Lena's switch")
	check(CasinoPitHouse.talks(stand_) != talked, "Lena's switch does nothing")
	for i: int in 6:
		stand_.play_extra()
	equal(stand_._next_extra, 1, "the tape after its last line")
	stand_.restore(JSON.parse_string(JSON.stringify(stand_.capture())))
	Casino.pay(stand_, 20 - Casino.chips(stand_))
	stand_.ask(0)
	equal(Casino.chips(stand_), 120, "chips from the cage")
	# The birdcage
	var cage := await enter("PitBirdcage") as CasinoPitBirdcage
	await stand(cage, Vector3(0, 0, 1.0))
	var station := cage.get_node(^"Station") as PropStation
	await use(station, "the birdcage")
	_key(station, 4)
	_click(station, &"fire")
	check(cage.turning, "the cage does not turn")
	await wait_until(func() -> bool: return not cage.turning, 5.0, "the cage")
	var chips := Casino.chips(cage)
	cage.settle([4, 4, 1] as Array[int])
	equal(Casino.chips(cage), chips + 10, "chips for a pair")
	station.leave()
	await get_tree().create_timer(0.7, false).timeout
	# Ivy
	var ivy := await enter("PitIvy") as CasinoPitIvy
	await stand(ivy, Vector3(-0.75, 0, 0.75))
	await look_at_point(ivy.to_global(CasinoPitIvy.HERS))
	var before := ivy.step
	await get_tree().create_timer(5.0, false).timeout
	equal(ivy.step, before, "it moved while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return ivy.step != before, 8.0, "the cards to turn unseen")
	ivy.advance()
	var step := ivy.step
	ivy.restore(JSON.parse_string(JSON.stringify(ivy.capture())))
	equal(ivy.step, step, "the reserved table after loading")
