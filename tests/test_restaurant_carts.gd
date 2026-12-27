extends RestaurantSuite
## The trolleys of the restaurant's dining room: duck press, crêpes, cheese and desserts.

const FRONT := Vector3(0, 0, 0.95)


func _hands() -> Hands:
	return Hands.of(game.player)


## Uses a trolley's station from in front, as a player does.
func _work_at(cart: RestCartsTrolley) -> void:
	await reach(cart, FRONT, cart.get_node(^"Station") as Interactable, "the station")
	check(game.player.station != null, "the station did not start")


func test_restaurant_carts_duck_is_pressed_and_served() -> void:
	var duck := await enter("CartsDuck") as RestCartsDuck
	var number := RestCartsDuck.next_number(duck)
	await _work_at(duck)
	duck.press("boat")
	equal(duck.step, RestCartsDuck.COVERED, "the boat came before the duck")
	for id: String in ["cloche", "bird", "carcass"]:
		duck.press(id)
	equal(duck.step, RestCartsDuck.LOADED, "step after loading")
	duck.work("wheel", 2.0)
	var early := duck.pressed
	check(early > 0.1 and early < 0.7, "two seconds of turning gave %f" % early)
	duck.work("wheel", 2.0)
	check(duck.pressed - early < early, "the wheel does not get harder to turn")
	duck.work("wheel", 14.0)
	equal(duck.pressed, 1.0, "the press at the bottom")
	check(duck.juice > 0.95, "the juice did not run")
	duck.press("boat")
	equal(duck.step, RestCartsDuck.SAUCE, "step after pouring")
	duck.press("dish")
	equal(duck.step, RestCartsDuck.SAUCE, "raw juice was served")
	duck.press("burner")
	duck.work("spoon", 5.0)
	check(duck.sauce > 0.2, "the sauce does not thicken")
	duck.press("cognac")
	while duck.sauce < 0.98:
		duck.work("spoon", 0.5)
	check(duck.quality() > 0.9, "a careful duck is only %f" % duck.quality())
	duck.press("dish")
	equal(duck.step, RestCartsDuck.NAPPED, "step after the sauce")
	equal(RestCartsDuck.next_number(duck), number + 1, "the book did not count the duck")
	duck.press("dish")
	await settle()
	check(game.player.station == null, "still at the press")
	check(Hands.has(duck, "dish:duck"), "no plate of duck in hand")
	equal(int(_hands().item.data.number), number, "the number on the card")
	equal(duck.step, RestCartsDuck.COVERED, "there is another duck")
	for i: int in 3:
		_hands().item.on_use.call(game.player)
	check(restaurant().has_served("duck"), "eating it did not count")
	check(Hands.has(duck, "dirty_plate"), "the plate vanished")
	_hands().discard()


func test_restaurant_carts_duck_wheel_turns_by_key_and_mouse() -> void:
	var duck := await enter("CartsDuck") as RestCartsDuck
	await _work_at(duck)
	for id: String in ["cloche", "bird", "carcass"]:
		duck.press(id)
	await wait_until(func() -> bool: return duck._pause <= 0.0, 3.0, "the carcass to land")
	Input.action_press(&"fire")
	var event := InputEventAction.new()
	event.action = &"fire"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_until(func() -> bool: return duck.pressed > 0.05, 5.0, "the wheel to turn")
	Input.action_release(&"fire")
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await wait_until(func() -> bool: return duck._busy == null, 2.0, "letting go")
	var before := duck.pressed
	duck.press("wheel")
	duck._mouse_down = true
	var middle := game.player.camera.unproject_position(duck._wheel.global_position)
	for i: int in 12:
		var motion := InputEventMouseMotion.new()
		motion.position = middle + Vector2(cos(i * 0.4) * 90.0, sin(i * 0.4) * 45.0)
		duck._drag(motion)
	check(duck.pressed > before + 0.05, "circling the mouse does nothing")
	duck._mouse_down = false
	game.player.station.leave()
	equal(game.player.rumble, 0.0, "the floor still shakes")


func test_restaurant_carts_duck_remembers_the_sauce() -> void:
	var duck := await enter("CartsDuck") as RestCartsDuck
	duck.restore({"rolled": 0.16, "state": {"step": RestCartsDuck.SAUCE, "juice": 1.0, "sauce": 0.7, "cognac": 1.0, "smooth": 0.5}})
	var state := saved(duck)
	duck.restore({})
	equal(duck.step, RestCartsDuck.COVERED, "an old save starts afresh")
	duck.restore(state)
	equal(duck.step, RestCartsDuck.SAUCE, "the step")
	check(is_equal_approx(duck.sauce, 0.7) and duck.cognac == 1, "the sauce was forgotten")
	check(is_equal_approx(duck.rolled, 0.16), "the trolley's place was forgotten")
	check(not duck.lit, "a flame was left burning")
	duck.restore({})


func test_restaurant_carts_book_is_one_duck_ahead() -> void:
	var book := await enter("CartsBook") as RestCartsBook
	var had := int(restaurant().memory.get("carts_ducks", 0))
	restaurant().memory["carts_ducks"] = 2
	await reach(book, Vector3(0, 0, 0.8), book.get_node(^"Station") as Interactable, "the book")
	var last: Array = book.pages().back()
	equal(last.size(), 2, "the second duck, and the next")
	equal(last[1][2], "", "the next guest")
	await press(&"left")
	equal(book.spread, 1, "after turning back")
	check(book._sheets[0].get_child_count() > 5, "the page is empty")
	book.turn_page(1)
	equal(book.spread, -1, "the last page again")
	game.player.station.leave()
	restaurant().memory["carts_ducks"] = had


func test_restaurant_carts_suzette_burns_only_when_warm() -> void:
	var cart := await enter("CartsSuzette") as RestCartsSuzette
	await _work_at(cart)
	cart.press("butter")
	check(not cart.butter, "butter before sugar")
	cart.press("burner")
	cart.press("sugar")
	cart.work("dish", 8.5)
	check(cart.caramel > 0.8 and cart.caramel < 1.1, "caramel after nine seconds: %f" % cart.caramel)
	cart.press("butter")
	cart.work("orange", 3.5)
	equal(cart.zest, 1.0, "the orange")
	for i: int in 5:
		cart.press("crepes")
	equal(cart.crepes, 4, "crêpes in the pan")
	cart.press("bottle")
	equal(cart.spirit, 1, "liqueur in the little pan")
	cart.work("ladle", 1.0)
	check(cart.spirit == 1 and cart.warm < 0.5, "one second is not warm")
	cart.work("ladle", 2.5)
	cart.press("ladle")
	equal(cart.spirit, 2, "liqueur over the crêpes")
	cart.work("pan", 1.0)
	check(cart.is_burning(), "it did not catch")
	check(cart._light.visible, "fire without light")
	cart.work("pan", 9.0)
	check(cart.flamed and not cart.is_burning(), "it did not burn out")
	check(not cart._light.visible, "the light stayed on")
	check(cart.quality() > 0.9, "a careful pan is only %f" % cart.quality())
	cart.press("dish")
	await settle()
	check(Hands.has(cart, "crepes_suzette"), "no crêpes in hand")
	for i: int in 3:
		_hands().item.on_use.call(game.player)
	check(Hands.has(cart, "dirty_plate"), "the plate vanished")
	_hands().discard()
	equal(cart.crepes, 0, "crêpes left in the pan")


func test_restaurant_carts_suzette_remembers_and_goes_out() -> void:
	var cart := await enter("CartsSuzette") as RestCartsSuzette
	await _work_at(cart)
	for id: String in ["burner", "sugar"]:
		cart.press(id)
	cart.work("dish", 7.0)
	cart.press("butter")
	cart.press("crepes")
	game.player.station.leave()
	check(not cart.lit and not cart._simmer.playing, "it still cooks with nobody there")
	check(not cart.is_processing(), "it still works with nobody there")
	var state := saved(cart)
	cart.restore({})
	check(not cart.sugar, "an old save starts afresh")
	cart.restore(state)
	check(cart.butter and cart.crepes == 1 and cart.caramel > 0.6, "the pan was forgotten")
	cart.restore({})


func test_restaurant_carts_cheese_wants_order_and_the_right_knife() -> void:
	var cart := await enter("CartsCheese") as RestCartsCheese
	await _work_at(cart)
	check(cart.is_open, "the glass stayed shut")
	cart.press("brie")
	equal(cart.picks.size(), 0, "cut without a knife")
	for step: Array in [["open", "brillat"], ["long", "comte"]]:
		cart.press(step[0])
		cart.press(step[1])
	cart.press("dish")
	check(game.player.station != null, "two pieces were served")
	cart.press("wire")
	cart.press("roquefort")
	cart.press("spoon")
	cart.press("epoisses")
	equal(cart.clean, [true, true, true, true] as Array[bool], "the right knives")
	var state := saved(cart)
	cart.restore(state)
	equal(cart.picks, ["brillat", "comte", "roquefort", "epoisses"] as Array[String], "the plate was forgotten")
	equal(cart.gone["comte"], 1, "the cut was forgotten")
	cart.press("dish")
	await settle()
	check(Hands.has(cart, "dish:cheese"), "no cheese in hand")
	check(float(_hands().item.data.quality) > 0.9, "a perfect plate is only %f" % float(_hands().item.data.quality))
	check(not cart.is_open, "the glass stayed open")
	_hands().discard()
	var bad := RestCartsDishCheese.judge(["epoisses", "roquefort", "brillat"], [false, false, false])
	check(bad < 0.4, "strong to mild with the wrong knives is %f" % bad)
	for one: Array in [[["epoisses", "brillat", "comte"], "before a milder"], [["comte", "mimolette", "morbier"], "too much alike"], [["brillat", "comte", "roquefort"], "wrong knife"]]:
		var said := RestCartsDishCheese.taste({"picks": one[0], "quality": 0.6})
		check(said.contains(one[1]), "%s: %s" % [one[0], said])


func test_restaurant_carts_sweets_one_slice_is_always_missing() -> void:
	var cart := await enter("CartsSweets") as RestCartsSweets
	equal(cart._cake.get_child_count(), RestCartsSweets.SLICES - 1, "slices of an untouched cake")
	await reach(cart, Vector3(-0.45, 0, 0.9), cart._lid_handles[0], "the cake's glass")
	check(cart.domes[0], "the glass did not lift")
	await get_tree().create_timer(0.8).timeout
	await reach(cart, Vector3(-0.45, 0, 0.9), cart._cake_handle, "the cake")
	check(Hands.has(cart, "dessert:cake"), "no cake in hand")
	var state := saved(cart)
	cart.restore({})
	equal(cart.taken.size(), 0, "an old save starts afresh")
	cart.restore(state)
	equal(cart.taken.size(), 1, "the slice was forgotten")
	for i: int in 3:
		_hands().item.on_use.call(game.player)
	check(Hands.has(cart, "dirty_plate"), "the plate vanished")
	_hands().discard()
	cart.restock()
	await settle()
	equal(cart._cake.get_child_count(), RestCartsSweets.SLICES - 1, "slices of a new cake")
	cart.lift(1, true)
	cart._take_eclair(game.player)
	equal(cart.eclairs, 5, "éclairs left")
	cart._take_tart(game.player)
	check(Hands.has(cart, "dessert:tart"), "no tart in hand")
	_hands().discard()
	await reach(cart, Vector3(0, 0, 0.9), find(cart, "Taste the floating"), "the island")
	equal(cart.spoonfuls, 1, "spoonfuls")
	cart.restock()
	cart.lift(0, false)
	cart.lift(1, false)


func test_restaurant_carts_roll_away_from_whoever_pushes() -> void:
	for id: String in ["CartsDuck", "CartsSuzette", "CartsCheese", "CartsSweets"]:
		var cart := await enter(id) as RestCartsTrolley
		var half: float = cart.get("LONG") / 2.0
		var before := cart.position.x
		await stand(cart, Vector3(half + 0.35, 0, 0.75))
		var grip: Interactable
		for node: Node in cart.get_children():
			if node is Interactable and (node as Interactable).prompt == "Push the trolley" and (node as Node3D).position.x > 0.0:
				grip = node as Interactable
		await use(grip, "the bar of " + id)
		await wait_until(func() -> bool: return cart.rolled < -0.15, 3.0, "%s to roll" % id)
		check(cart.position.x < before - 0.1, "%s came toward the player" % id)
		await get_tree().create_timer(0.5).timeout
		cart._roll_to(0.0)


func test_restaurant_carts_tube_knows_about_the_duck() -> void:
	var pipe := await enter("CartsTube") as RestCartsTube
	var duck := await enter("CartsDuck") as RestCartsDuck
	duck.restore({"state": {"step": RestCartsDuck.LOADED}})
	equal(pipe.answer(), "press", "advice at the press")
	duck.restore({"state": {"step": RestCartsDuck.SAUCE, "sauce": 1.8}})
	equal(pipe.answer(), "burning", "advice about smoke")
	duck.restore({})
	await reach(pipe, Vector3(0, -1.4, 0.9), find(pipe, "Speak"), "the tube")
	await wait_until(func() -> bool: return pipe._voice.is_speaking(), 4.0, "an answer")
