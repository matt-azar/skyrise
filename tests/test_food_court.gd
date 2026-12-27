extends TestSuite
## Everything on level 14 that can be used.


func test_ordering_brings_food_to_the_shelf() -> void:
	await _arrive()
	for stall: Dictionary in FoodCourt.data().stalls:
		var shelf := _prop(String(stall.id).capitalize() + "Shelf")
		check(shelf != null and shelf.get(&"stall") == stall.id, "no shelf for " + String(stall.id))
		for dish: Dictionary in stall.dishes:
			shelf.call(&"order", dish.id, 61, 0.1)
		await wait_until(func() -> bool: return shelf.has_node(^"Tray2"), 10.0, "the food from " + String(stall.id))
		(shelf.get_node(^"Tray0/Pick") as Interactable).use(game.player)
		var held := Hands.of(game.player).item
		check(held != null and String(held.id).begins_with("tray:"), "no tray in hand")
		for bite: int in 4:
			held.on_use.call(game.player)
		equal(held.title, "Empty tray", "after eating")
		Hands.of(game.player).discard()


func test_stations_work() -> void:
	await _arrive()
	var soda := await _enter("Soda")
	Input.action_press(&"fire")
	await get_tree().create_timer(1.0).timeout
	Input.action_release(&"fire")
	soda.leave()
	_carries(&"drink")
	var ice_cream := await _enter("SoftServe")
	Input.action_press(&"fire")
	await get_tree().create_timer(2.0).timeout
	Input.action_release(&"fire")
	ice_cream.leave()
	_carries(&"cone")
	check(Captions.showing(self).contains(" turns."), "the cone's height was not told")
	var burgers := await _enter("BurgerLine")
	await _number(1)
	burgers.leave()
	var pizza := await _enter("PizzaOven")
	for key: int in [1, 2, 3, 4, 5, 6]:
		await _number(key)
	pizza.leave()
	_carries(&"pizza")
	var ride := await _enter("Rocket")
	await get_tree().create_timer(0.5).timeout
	ride.leave()
	var microphone := await _enter("Intercom")
	await _number(2)
	await get_tree().process_frame
	microphone.leave()
	var booth := await _enter("PhotoBooth")
	await press(&"fire")
	await wait_until(func() -> bool: return Hands.has(self, "photo_strip"), 20.0, "the photo strip")
	check(not booth.in_use(), "still in the booth")


## Uses every handle on the floor twice, in case one of them has a mistake.
func test_every_handle_can_be_used() -> void:
	await _arrive()
	var uses := 0
	for round_number: int in 2:
		for node: Node in game.floors.floor_root.find_children("*", "Interactable", true, false):
			if not is_instance_valid(node) or node is ActivityStation or node is Seat:
				continue
			(node as Interactable).use(game.player)
			uses += 1
		await get_tree().create_timer(1.0).timeout
	check(uses > 120, "only %d handles" % uses)


func test_table_57_eats() -> void:
	await _arrive()
	var table := _prop("Table57")
	Hands.of(game.player).take(FoodCourt.tray("soup", 60))
	table.call(&"_pressed", game.player)
	equal(Hands.of(game.player).item, null, "in hand")
	table.set(&"_wait", 1.0)
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return table.get(&"_item") == null, 9.0, "the tray to go")
	(_prop("CakeBox").find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	_carries(&"birthday_cake")
	var party := _prop("PartyTable")
	party.call(&"_pressed", game.player)
	check(not party.get(&"_lit"), "the candles lit themselves")
	party.call(&"_pressed", game.player)
	check(party.get(&"_lit"), "the candles are not lit")
	party.call(&"_pressed", game.player)
	check(not party.get(&"_lit"), "the candles are still lit")
	check(Facts.has("food_court.birthday"), "the birthday was not noted")


func _arrive() -> void:
	await start_on(14)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _enter(id: String) -> PropStation:
	var station := _prop(id).get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await physics_frames(3)
	return station


func _carries(id: StringName) -> void:
	var held := Hands.of(game.player).item
	check(held != null and held.id == id, "not carrying %s" % id)


func _number(key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + key) as Key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
