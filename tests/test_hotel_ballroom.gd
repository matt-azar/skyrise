extends TestSuite
## The hotel's ballroom, card room and cloakroom.


func _find(kind: String) -> Node:
	for node: Node in game.floors.floor_root.find_children("*", "Prop", true, false):
		if node.is_class("StaticBody3D") and (node.get_script() as Script).get_global_name() == kind:
			return node
	check(false, "no " + kind)
	return null


func _go_there() -> void:
	await start_on(23)


func test_blackjack_pays_and_never_ends() -> void:
	equal(HotelBlackjack.value([0, 9] as Array[int]), 21, "ace and ten")
	equal(HotelBlackjack.value([0, 13, 8] as Array[int]), 21, "two aces and a nine")
	equal(HotelBlackjack.value([11, 12, 4] as Array[int]), 25, "queen, king and five")
	await _go_there()
	var table := _find("HotelBlackjack") as HotelBlackjack
	(table.get_node(^"Station") as PropStation).use(game.player)
	# Dealt from the back: player 8, dealer 10, player 8, dealer 7. Split, then 10 and 10.
	table.deck.assign(range(30, 52) + [9, 9, 6, 7, 9, 7])
	table.deal()
	await wait_until(func() -> bool: return table.phase == HotelBlackjack.Phase.PLAY, 8.0, "the deal")
	check(table.choices().has("Split"), "two eights do not split")
	table.split()
	await wait_until(func() -> bool: return table.phase == HotelBlackjack.Phase.PLAY, 4.0, "the split")
	table.stand()
	await wait_until(func() -> bool: return table.phase == HotelBlackjack.Phase.PLAY, 4.0, "the second hand")
	table.stand()
	await wait_until(func() -> bool: return table.phase == HotelBlackjack.Phase.BET, 8.0, "the dealer")
	equal(HotelChipStack.owned(table), HotelChipStack.START + 20, "chips after two hands of 18 beat 17")
	HotelChipStack.add(table, -1000)
	HotelChipStack.stake(table)
	equal(HotelChipStack.owned(table), HotelChipStack.START, "chips after going broke")
	game.player.station.leave()


func test_roulette_and_patience() -> void:
	await _go_there()
	var wheel := _find("HotelRoulette") as HotelRoulette
	(wheel.get_node(^"Station") as PropStation).use(game.player)
	check(wheel.place("red") and wheel.place("black") and wheel.place("17"), "bets refused")
	wheel.spin()
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return wheel.result >= 0, 20.0, "the ball")
	Engine.time_scale = 1.0
	var wanted := HotelChipStack.START - 5
	if wheel.result == 0:
		wanted -= 10
	elif wheel.result == 17:
		wanted += 180
	equal(HotelChipStack.owned(wheel), wanted, "chips after %d" % wheel.result)
	game.player.station.leave()
	var game_ := _find("HotelPatience") as HotelPatience
	var card: HotelPlayingCard = game_.columns[0].back()
	check(game_.move(card), "a card would not move")
	check(game_.waiting.has(card) or game_.piles.has(10), "the card went nowhere")


func test_ticket_brings_a_coat_with_a_key() -> void:
	await _go_there()
	var counter := _find("HotelCloakCounter") as HotelCloakCounter
	Hands.of(game.player).take(HotelCoat.make_ticket(17))
	counter.ring()
	equal(Hands.of(game.player).item, null, "in hand after handing over the ticket")
	await wait_until(func() -> bool: return not counter.get(&"_busy"), 6.0, "the coat")
	equal(counter.out, 17, "coat on the rail")
	counter.search()
	counter.search()
	check(game.player.station is Document, "no note in the pocket")
	game.player.station.leave()
	counter.search()
	check(Hands.has(counter, "room_key:2508"), "no key in the pocket")


func test_ballroom_music_lights_and_lesson() -> void:
	await _go_there()
	var music := _find("HotelBallGramophone") as HotelBallGramophone
	var heard: Array[Dictionary] = []
	Hotel.of(music).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"gramophone":
			heard.append(about))
	var lesson := _find("HotelBallLesson") as HotelBallLesson
	lesson.begin()
	check(music.playing and heard.size() > 0 and heard[0].playing, "the lesson has no music")
	music.spring = 0.5
	await wait_until(func() -> bool: return not music.playing, 4.0, "the spring to run down")
	music.start()
	check(not music.playing, "it plays unwound")
	lesson.end()
	lesson.set(&"_judged", "#8fd49a g1.4")
	lesson.call(&"_show", 1)
	var soles: Array[MeshInstance3D] = lesson.get(&"_soles")
	check(soles[0].material_override != soles[3].material_override, "a danced print looks like any other")
	lesson.end()
	lesson.begin() # Dancing the first two prints, then walking off.
	for step: int in 2:
		await wait_until(func() -> bool: return lesson._step >= step, 6.0, "step %d" % step)
		game.player.global_position = lesson.to_global(Vector3(HotelBallLesson.STEPS[step].x, 0.05, HotelBallLesson.STEPS[step].y))
		await wait_until(func() -> bool: return lesson._step > step, 4.0, "the next beat")
	equal(lesson.score, 2, "steps danced")
	game.player.global_position += Vector3(7.0, 0, 0)
	await wait_until(func() -> bool: return not lesson.dancing, 4.0, "the lesson to end after walking off")
	var board := _find("HotelBallLightBoard") as HotelBallLightBoard
	board.set_level(0, 0.0)
	board.set_level(2, 1.0)
	for light: Node in game.get_tree().get_nodes_in_group(HotelBallDimmed.GROUP):
		equal(light.get(&"level"), {"chandeliers": 0.0, "footlights": 0.6, "mirror ball": 1.0}[light.get(&"channel")], "level of the " + str(light.get(&"channel")))
	var balloons := _find("HotelBallBalloons") as HotelBallBalloons
	var before := balloons.left()
	balloons.pop(0)
	equal(balloons.left(), before - 1, "balloons")
