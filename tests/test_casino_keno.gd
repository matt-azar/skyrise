extends CasinoSuite
## The keno lounge and the race book.


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _reload(prop: Node) -> void:
	var kept: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
	prop.call(&"restore", kept)


func test_casino_keno_odds_are_honest() -> void:
	for marked: int in CasinoKenoPaper.PAYS:
		var back := 0.0
		for caught: int in marked + 1:
			var chance := 1.0
			for i: int in marked: # Caught ones first, then the misses.
				chance *= float(20 - i if i < caught else 60 - (i - caught)) / (80 - i)
			for i: int in caught:
				chance *= float(marked - i) / (i + 1)
			back += chance * CasinoKenoPaper.pays(marked, caught, 1)
		check(back > 0.66 and back < 0.8, "%d marked gives back %.2f of a bet" % [marked, back])
	var weights: Array[float] = [2.4, 1.6, 1.2, 1.0, 0.8, 0.5, 0.4]
	var chances := CasinoKenoRace.chances(weights)
	for kind: int in 3:
		var sum: float = (chances[kind] as Array).reduce(func(total: float, chance: float) -> float: return total + chance, 0.0)
		check(absf(sum - (kind + 1)) < 0.001, "the chances to %s add up to %f" % [CasinoKenoRace.KINDS[kind], sum])
	# The races must run as the book says.
	seed(1962)
	var counts: Array[Array] = [[0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]]
	const TIMES := 6000
	for i: int in TIMES:
		var order := CasinoKenoRace.order(CasinoKenoRace.run(weights))
		for kind: int in 3:
			for place: int in kind + 1:
				counts[kind][order[place]] += 1
	for kind: int in 3:
		for horse: int in 7:
			check(absf(float(counts[kind][horse]) / TIMES - float(chances[kind][horse])) < 0.03, "horse %d: %s in %d of %d races, expected %.3f" % [horse + 1, CasinoKenoRace.KINDS[kind], counts[kind][horse], TIMES, chances[kind][horse]])
	# Reading the notes pays. Betting blind does not.
	var base: Array[float] = [0.9, 0.45, 0.2, 0.0, -0.25, -0.55, -0.9]
	var blind := 0.0
	var reader := 0.0
	var bets := 0
	for i: int in TIMES:
		var real: Array[float] = []
		var book: Array[float] = []
		var feelings: Array[int] = []
		for value: float in base:
			feelings.append(CasinoKenoRace.feeling())
			book.append(exp(value))
			real.append(exp(value + feelings[-1] * CasinoKenoRace.TODAY))
		var board: Array = CasinoKenoRace.chances(book)[0]
		var winner := CasinoKenoRace.order(CasinoKenoRace.run(real))[0]
		var guess := i % 7
		var price := CasinoKenoRace.odds(board[guess])
		blind += 1.0 + float(price.x) / price.y if guess == winner else 0.0
		var pick := feelings.find(1)
		if pick >= 0 and pick < 4:
			bets += 1
			price = CasinoKenoRace.odds(board[pick])
			reader += 1.0 + float(price.x) / price.y if pick == winner else 0.0
	check(blind / TIMES < 0.98 and blind / TIMES > 0.6, "blind bets give back %.2f" % (blind / TIMES))
	check(reader / bets > 1.02, "a careful reader gets back only %.2f" % (reader / bets))


func test_casino_keno_a_game_at_the_counter() -> void:
	var parlor := await enter("KenoParlor") as CasinoKenoParlor
	var desk := await enter("KenoDesk1") as CasinoKenoDesk
	if parlor == null or desk == null:
		return
	await stand(desk, Vector3(0, 0, 0.75))
	await use(desk.get_node(^"Station") as Interactable, "the ticket desk")
	check(desk.paper != null, "no ticket to write on")
	await create_wait(0.6)
	desk.cursor = 1
	var wanted: Array[int] = [2, 3, 4, 5]
	for number: int in wanted:
		await press(&"right")
		await press(&"fire")
	equal(desk.paper.marks(), wanted, "numbers marked with the keys")
	await press(&"fire")
	equal(desk.paper.marks().size(), 3, "marking 5 again takes it back")
	# By hand, with the mouse: a scribble over 5.
	var from := CasinoKenoPaper.corner(5)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	desk.draw_at(from + Vector2(12, 14), click)
	for i: int in 6:
		desk.draw_at(from + Vector2(14 + i * 7, 14 + i * 8), InputEventMouseMotion.new())
	click = click.duplicate()
	click.pressed = false
	desk.draw_at(from + Vector2(50, 54), click)
	equal(desk.paper.marks(), wanted, "numbers after drawing on the paper")
	# The real mouse finds the paper too.
	var middle: Vector3 = desk.global_transform * desk._home * CasinoKenoPaper.place(44)
	var motion := InputEventMouseMotion.new()
	motion.position = get_viewport().get_camera_3d().unproject_position(middle)
	desk._mouse(motion)
	equal(desk.cursor, 44, "the number under the mouse")
	var before := Casino.chips(parlor)
	await _key(KEY_1)
	equal(parlor.tickets.size(), 1, "tickets handed in")
	equal(Casino.chips(parlor), before, "a bet was taken before the game")
	_reload(parlor)
	equal(parlor.tickets.size(), 1, "tickets after loading")
	parlor.rigged = [2, 3, 4, 5, 60]
	check(desk._choices()[-1].begins_with("Start"), "no way to start the game from the desk")
	await _key((KEY_1 + desk._choices().size() - 1) as Key)
	check(parlor.is_drawing(), "the game did not start")
	await press(&"fire") # Hurry.
	check(parlor._speed > 2.0, "Space does not hurry the balls")
	await wait_until(func() -> bool: return not parlor.is_drawing(), 40.0, "twenty balls")
	equal(parlor.called.size(), 20, "balls drawn")
	var once: Dictionary = {}
	for number: int in parlor.called:
		once[number] = true
	equal(once.size(), 20, "different balls drawn")
	equal(Casino.chips(parlor), before + 112 * 5 - 5, "chips after catching four of four")
	check(Casino.has_star(parlor, "keno"), "catching four did not light the star")
	check(CasinoKenoParlor.GROUP != &"" and parlor._in_tube(parlor.called[0] - 1)[1] > 0.5, "the first ball is not in its tube")
	await wait_until(func() -> bool: return desk.paper != null and not desk._watching, 10.0, "the desk to go on")
	check(desk._choices().has("Last ticket again"), "the last ticket is not offered")
	await press(&"leave")
	check(desk.paper == null, "a ticket was left behind")
	check(not Captions.is_asking(desk), "the choices are still on screen")
	var game_number := parlor.game
	_reload(parlor)
	equal(parlor.game, game_number, "the game's number after loading")
	equal(parlor.called.size(), 20, "the board after loading")


func test_casino_keno_a_ticket_from_a_chair() -> void:
	var parlor := await enter("KenoParlor") as CasinoKenoParlor
	var chair := await enter("KenoChair3") as CasinoKenoDesk
	if parlor == null or chair == null:
		return
	await stand(chair, Vector3(0.1, 0, 0.95))
	await use(chair.get_node(^"Station") as Interactable, "the writing arm")
	await _key(KEY_2)
	equal(chair.paper.marks().size(), 10, "numbers picked by the house")
	await _key(KEY_3)
	equal(chair.paper.price, 10, "a dearer ticket")
	await _key(KEY_1)
	check(Hands.has(parlor, "casino_keno_ticket"), "no ticket in hand")
	await stand(parlor, Vector3(0, 0, 3.0))
	await use(parlor._hand, "the counter")
	equal(parlor.tickets.size(), 1, "tickets at the counter")
	check(Hands.carried(parlor) == null, "the ticket is still in hand")
	for i: int in 4:
		parlor.hand_in({"marks": [7], "price": 5})
	equal(parlor.tickets.size(), 4, "the most tickets for a game")
	parlor.rigged = [80]
	var before := Casino.chips(parlor)
	parlor.call_game()
	parlor.hurry()
	await wait_until(func() -> bool: return not parlor.is_drawing(), 40.0, "the game")
	check(Casino.chips(parlor) != before, "nothing was won or lost")
	equal(parlor.tickets.size(), 0, "tickets left after the game")


func test_casino_keno_derby_runs_as_drawn() -> void:
	var derby := await enter("KenoDerby") as CasinoKenoDerby
	if derby == null:
		return
	await stand(derby, Vector3(0, 0, 1.95))
	await use(derby.get_node(^"Station") as Interactable, "the betting cloth")
	await create_wait(0.6)
	await press(&"right") # From Sunday Hat to Tall Story.
	await press(&"fire")
	await press(&"fire")
	await press(&"back")
	await press(&"fire")
	equal(derby.bets, {"3:0": 10, "3:1": 5} as Dictionary[String, int], "bets on the cloth")
	var before := Casino.chips(derby)
	var win := CasinoKenoRace.winnings(10, derby.prices[0][3]) + CasinoKenoRace.winnings(5, derby.prices[1][3])
	derby.rigged = [1.0, 1.0, 1.0, 1e9, 1.0, 1.0, 1.0]
	await _key(KEY_1)
	equal(derby.phase, CasinoKenoDerby.Phase.CALL, "after starting the race")
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.RACE, 6.0, "the gate")
	var least := 0.0
	for i: int in 60:
		await get_tree().physics_frame
		check(derby._at[2] >= least - 0.0001, "a horse went backward")
		least = derby._at[2]
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.AFTER, 40.0, "the finish")
	equal(derby._done[0], 3, "first past the post")
	equal(derby.form[3][0], 1, "the winner's form")
	equal(Casino.chips(derby), before + win, "chips after the race")
	check(Casino.has_star(derby, "races"), "backing the winner did not light the star")
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.BETS, 8.0, "the next race")
	equal(derby.race, 2, "the next race")
	await press(&"leave")
	await physics_frames(5)
	_reload(derby)
	equal(derby.race, 2, "the race after loading")
	equal(derby.form[3][0], 1, "the form after loading")


func test_casino_keno_photographs_and_the_gray_horse() -> void:
	var derby := await enter("KenoDerby") as CasinoKenoDerby
	if derby == null:
		return
	derby.start_race()
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.AFTER, 40.0, "a race")
	await stand(derby, Vector3(1.5, 0, 1.95))
	await use(derby._tray, "the photograph")
	check(Hands.has(derby, "casino_keno_photo"), "no photograph in hand")
	Hands.carried(derby).on_use.call(game.player)
	check(Captions.showing(derby).begins_with("Seven"), "the first photograph shows too much")
	for i: int in 4:
		derby.photo = {"race": i, "names": CasinoKenoDerby.NAMES, "behind": [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0], "has_guest": true, "guest": 0.0}
		derby._show_photo()
		derby._take_photo(game.player)
	Hands.of(game.player).discard()
	game.player.place(game.elevator.global_position + Vector3(0, 0.02, 0), PI, 0.0) # Where it can't be seen.
	await wait_until(func() -> bool: return derby.is_gray_here, 6.0, "the eighth horse")
	equal(derby._horses.size(), 8, "horses on the table")
	_reload(derby)
	equal(derby._horses.size(), 8, "horses after loading")
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.BETS, 8.0, "the gate")
	derby.start_race()
	equal(derby._late.max(), derby._late[7], "the gray horse is not last")
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.AFTER, 40.0, "a race of eight")


func test_casino_keno_oil_crank_and_paint() -> void:
	var derby := await enter("KenoDerby") as CasinoKenoDerby
	var bench := await enter("KenoPaddock") as CasinoKenoPaddock
	if derby == null or bench == null:
		return
	await stand(bench, Vector3(-0.3, 0, 0.8))
	await use(bench._taking, "the oil can")
	check(Hands.has(bench, "casino_keno_oil"), "no oil can in hand")
	derby.feeling[2] = -1
	await stand(derby, Vector3(-0.35, 0, -1.5))
	await use(derby._cups[2], "an oil cup")
	equal(derby.feeling[2], 0, "how the horse feels after oiling")
	Hands.of(game.player).discard()
	await stand(derby, Vector3(2.75, 0, 0.1))
	await use(derby.get_node(^"Crank") as Interactable, "the crank")
	await create_wait(0.3)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return derby.phase == CasinoKenoDerby.Phase.RACE and derby._clock > 1.0, 12.0, "the crank to turn the race")
	Input.action_release(&"fire")
	await create_wait(1.2)
	var stopped := derby._clock
	await create_wait(0.5)
	check(derby._clock - stopped < 0.05, "the horses go on without the crank")
	await press(&"leave")
	await create_wait(0.5)
	check(derby._clock > stopped + 0.2, "the motor did not take over")
	await stand(bench, Vector3(0.1, 0, 0.8))
	await use(bench.get_node(^"Station") as Interactable, "the paint bench")
	var coat := int(derby.looks[2].coat)
	await _key(KEY_1)
	equal(int(derby.looks[2].coat), (coat + 1) % CasinoKenoHorse.COATS.size(), "the coat after painting")
	await press(&"right")
	equal(bench.horse, 3, "the next horse")
	await press(&"leave")
	_reload(derby)
	equal(int(derby.looks[2].coat), (coat + 1) % CasinoKenoHorse.COATS.size(), "the coat after loading")


func test_casino_keno_races_by_wire() -> void:
	var wire := await enter("KenoWire") as CasinoKenoWire
	var window := await enter("KenoWindow") as CasinoKenoWindow
	if wire == null or window == null:
		return
	await stand(window, Vector3(0, 0, 1.4))
	await use(window.get_node(^"Station") as Interactable, "the betting window")
	await press(&"right")
	await press(&"back")
	equal(Vector2i(window.track, window.horse), Vector2i(1, 1), "track and horse chosen")
	var before := Casino.chips(wire)
	await press(&"fire")
	equal(Casino.chips(wire), before - 10, "chips after buying a ticket")
	check(Hands.has(wire, "casino_keno_tote"), "no ticket in hand")
	for i: int in CasinoKenoWire.HORSES: # Make sure of it.
		wire.cards[1]["class"][i] = 40.0 if i == 1 else 0.0
	_reload(wire)
	await wait_until(func() -> bool: return not (wire.cards[1].result as Array).is_empty(), 30.0, "the result")
	equal(String(wire.tickets[0].state), "won", "the ticket")
	check(wire.tape[-1].contains("OFFICIAL"), "nothing on the tape")
	var gain := CasinoKenoRace.winnings(10, wire.price(1, 1))
	await stand(window, Vector3(1.4, 0, 1.4))
	window._cash(game.player)
	equal(Casino.chips(wire), before + gain, "chips after cashing")
	check(Casino.has_star(wire, "races"), "the star for the races is dark")
	equal(wire.tickets.size(), 0, "tickets kept after cashing")
	await wait_until(func() -> bool: return wire.is_open(1), 40.0, "the next card")
	var form := (await enter("KenoForm2")).get_node(NodePath("FormKenoForm2")) as CasinoKenoReading
	check(form != null and (form.data.pages as Array).size() == 3, "the racing form has not three pages")


func test_casino_keno_small_things() -> void:
	for id: String in ["KenoSpike", "KenoRadio", "KenoPencils1", "KenoLitter1"]:
		var thing := await enter(id) as Prop
		if thing == null:
			continue
		var handle: Interactable
		for child: Node in thing.get_children():
			if child is Interactable:
				handle = child
		handle.use(game.player)
		await physics_frames(3)
	check(Hands.has(game.player, "casino_keno_pencil"), "no pencil in hand")
	Hands.carried(game.player).on_use.call(game.player)
	check(Captions.showing(game.player).contains("cuff"), "the pencil works nothing out")
	(await enter("KenoRadio")).call(&"_switch")
	var glasses := await enter("KenoBinoculars") as Prop
	await stand(glasses, Vector3(0, 0, 0.7))
	await use(glasses.get_node(^"Station") as Interactable, "the binoculars")
	await press(&"fire")
	equal(glasses.get(&"zoom"), 1, "the binoculars' zoom")
	await press(&"leave")


func create_wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
