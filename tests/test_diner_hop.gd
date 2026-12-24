extends TestSuite
## The carhop's work: skates, orders from the lot, trays, serving and tips.

const LEVEL := 57


func test_diner_hop_whole_shift() -> void:
	await _enter()
	var diner := Diner.of(self)
	var lot := _prop("HopLot") as DinerHopLot
	await wait_until(func() -> bool: return not lot.windows.is_empty(), 5.0, "the cars to be found")
	check(not lot.windows.has(3) or 3 not in DinerHopLot.TURNS, "the player's own car orders food")
	# A car asks by itself, once.
	await wait_until(func() -> bool: return lot.calling > 0, 40.0, "a car to ask for service")
	var space := lot.calling
	await physics_frames(60 * 20)
	equal(lot.calling, space, "still the same car waiting")
	check(diner.orders().is_empty(), "an order was placed that nobody took")
	# The order post.
	var post := _prop("HopPostA") as DinerHopPost
	equal(post._button.prompt, "Answer space %d" % space, "the post's button")
	_stand(post, Vector3(0, 0, 0.95))
	await use(post._button, "the post's button")
	var place := "car:%d" % space
	var order := diner.order_at(place)
	check(not order.is_empty(), "answering placed no order")
	check(Voice.text_of("diner_hop/" + String(lot._order_of(space).say)) != "", "the order has no words")
	equal(lot.calling, 0, "calling after the order was taken")
	# A tray from the rack, onto the stand by the door.
	var hands := Hands.of(game.player)
	var rack := _prop("HopRack") as DinerHopRack
	_stand(rack, Vector3(0, 0, 0.85))
	await use(rack._handle, "the tray rack")
	check(hands.item is DinerTray, "took no tray")
	var stand := _prop("HopStand") as DinerHopStand
	_stand(stand, Vector3(0, 0, 0.75))
	await physics_frames(20)
	await use(stand._place, "the tray stand")
	check(stand.tray != null and hands.item == null, "the tray is not on the stand")
	var bell := _prop("HopBell") as DinerHopBell
	for item: String in order.items:
		check(not bell._on.visible, "order up before everything is there")
		hands.take(DinerDish.new({"item": item, "quality": 1.0}))
		await physics_frames(20)
		await use(stand._place, "the stand with a dish")
	equal(stand.tray.dishes().size(), (order.items as Array).size(), "dishes on the tray")
	check(bell._on.visible, "the lamp is dark with a whole order ready")
	await physics_frames(20)
	await use(stand._place, "the loaded tray")
	check(hands.item is DinerTray and stand.tray == null, "did not lift the tray")
	# To the car's window.
	var window := lot.windows[space]
	_at_window(window)
	await physics_frames(20)
	await use(window._place, "the car's window")
	check(window.eating, "the car did not take its order")
	check(diner.order_at(place).is_empty(), "the order still waits")
	equal(DinerHop.count(self, "trays"), 1, "trays carried")
	check(not bell._on.visible, "the lamp stays lit")
	# Nobody eats while watched.
	await physics_frames(60 * 8)
	check(not window.tray.dishes().any(func(dish: Dictionary) -> bool: return int(dish.get("bites", 0)) > 0), "something was eaten in plain sight")
	await look_at_point(game.player.global_position + (game.player.global_position - window.global_position) + Vector3.UP * 1.5)
	await wait_until(func() -> bool: return not window.eating, 60.0, "the food to be eaten")
	check(window.tip > 0, "no tip")
	check(window.tray.dishes().all(func(dish: Dictionary) -> bool: return dish.eaten), "food is left over")
	var tip := window.tip
	var before := diner.tips()
	# The save keeps coins on a window.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(lot.capture()))
	lot.restore(kept)
	equal(window.tip, tip, "the tip after saving")
	check(window.tray != null, "the tray was lost in the save")
	await physics_frames(20)
	await use(window._place, "the tip")
	equal(DinerHop.count(self, "pocket"), tip, "coins in the pocket")
	equal(diner.tips(), before + tip, "the diner's count of tips")
	equal((DinerHop.shift(self).notes as Array).size(), 1, "notes kept")
	await physics_frames(20)
	await use(window._place, "the empty tray")
	check(hands.item is DinerTray, "did not get the tray back")
	var tub := _prop("HopTub") as DinerHopTub
	_stand(tub, Vector3(0, 0, 0.85))
	await physics_frames(20)
	await use(tub._handle, "the wash-up tub")
	check(hands.item == null, "the tray is still in the hands")
	# June's jar.
	var station := _prop("HopStation") as DinerHopStation
	_stand(station, Vector3(-0.2, 0, 0.8))
	await use(station._jar, "the tip jar")
	equal(DinerHop.count(self, "jar"), tip, "coins in the jar")
	equal(DinerHop.count(self, "pocket"), 0, "the pocket afterwards")
	check(station._numbers.text.contains("Dropped ....... 0"), "the card counts something dropped")
	# And all of it is remembered.
	var memory: Dictionary = JSON.parse_string(JSON.stringify(diner.capture()))
	diner.restore(memory)
	equal(DinerHop.count(self, "trays"), 1, "trays after loading")
	check(lot.next() != space, "the same car asks twice running")


func test_diner_hop_wrong_dish_waits() -> void:
	await _enter()
	var diner := Diner.of(self)
	var lot := _prop("HopLot") as DinerHopLot
	await wait_until(func() -> bool: return not lot.windows.is_empty(), 5.0, "the cars to be found")
	lot.call_from(4)
	var window := lot.windows[4]
	_at_window(window)
	await physics_frames(20)
	await use(window._place, "the window that is calling")
	var wants: Array = (diner.order_at("car:4").items as Array).duplicate()
	var hands := Hands.of(game.player)
	hands.take(DinerTray.new({"dishes": [{"item": wants[0], "quality": 1.0}, {"item": "doughnut"}]}))
	await physics_frames(20)
	await use(window._place, "the window")
	check(not window.eating and not diner.order_at("car:4").is_empty(), "half an order was enough")
	# What is missing can be handed up afterwards, one dish at a time.
	for i: int in range(1, wants.size()):
		hands.take(DinerDish.new({"item": wants[i]}))
		await physics_frames(20)
		window._use(game.player)
	check(window.eating, "the rest of the order did not count")


func test_diner_hop_skates_roll() -> void:
	await _enter()
	var player := game.player
	var skates := _prop("HopSkates") as DinerHopSkates
	var heard: Array[bool] = []
	Diner.of(self).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"skates":
			heard.append(bool(about.on)))
	_stand(skates, Vector3(0.3, 0, 1.1))
	await use(skates._rack, "the skates")
	check(is_instance_valid(skates.roll), "not on skates")
	# Down the lane beside the canopy, where it is clear.
	player.place(Vector3(3.6, player.global_position.y, 14.2), 0.0, 0.0)
	Input.action_press(&"forward")
	await physics_frames(20)
	var early := skates.roll.speed()
	await physics_frames(70)
	var fast := skates.roll.speed()
	check(fast > 3.5 and fast > early + 0.8, "skates do not gather speed: %.2f then %.2f" % [early, fast])
	Input.action_release(&"forward")
	await physics_frames(30)
	check(skates.roll.speed() > fast * 0.75, "no coasting")
	await wait_until(func() -> bool: return skates.roll.speed() < 0.01, 25.0, "coming to a stop")
	# Into a wall, and away again.
	player.place(Vector3(2.0, player.global_position.y, 14.95 - 1.6), PI, 0.0)
	player.place(Vector3(3.6, player.global_position.y, 12.5), PI, 0.0)
	Input.action_press(&"forward")
	await physics_frames(120)
	var wall := player.global_position
	check(skates.roll.speed() < 0.5, "rolling through a wall")
	player.yaw = 0.0
	await physics_frames(60)
	check(player.global_position.z < wall.z - 0.8, "stuck at a wall")
	Input.action_release(&"forward")
	# A clear key takes them off, and walking is as it was.
	await press(DinerHopRoll.KEY)
	await settle()
	check(skates.roll == null, "R did not take the skates off")
	equal(heard, [true, false] as Array[bool], "the news of skates")
	Input.action_press(&"forward")
	await physics_frames(40)
	check(absf(Vector2(player.velocity.x, player.velocity.z).length() - Player.WALK_SPEED) < 0.2, "walking has changed")
	Input.action_release(&"forward")


func test_diner_hop_skates_come_off() -> void:
	await _enter()
	var player := game.player
	var skates := _prop("HopSkates") as DinerHopSkates
	skates._use(player)
	(skates.get_node(^"Seat1") as Seat).use(player)
	await physics_frames(3)
	check(skates.roll == null, "skates stay on while seated")
	player.stand()
	skates._use(player)
	player.place(game.elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	await physics_frames(3)
	check(skates.roll == null, "skates stay on in the elevator")
	# Leaving with them on some other way.
	_stand(skates, Vector3(0.3, 0, 1.1))
	skates._use(player)
	await game.floors.load_floor(1)
	await settle()
	check(get_tree().get_first_node_in_group(DinerHopRoll.GROUP) == null, "still rolling on another floor")


func test_diner_hop_tray_on_skates() -> void:
	await _enter()
	var player := game.player
	var skates := _prop("HopSkates") as DinerHopSkates
	skates._use(player)
	var tray := DinerTray.new({"dishes": [{"item": "cola"}, {"item": "fries"}]})
	Hands.of(player).take(tray)
	# A calm curve keeps everything.
	player.place(Vector3(-4.0, player.global_position.y, 1.9), PI / 2.0, 0.0)
	Input.action_press(&"forward")
	for i: int in 150:
		player.yaw += 0.008
		await get_tree().physics_frame
	equal(tray.dishes().size(), 2, "dishes after a calm curve")
	# Throwing oneself about does not.
	player.place(Vector3(-10.0, player.global_position.y, 1.9), PI / 2.0, 0.0)
	Input.action_press(&"sprint")
	for i: int in 420:
		player.yaw += 0.11
		if i % 100 == 0:
			player.place(Vector3(-10.0, player.global_position.y, 1.9))
			player.velocity = Vector3(-5.5, 0, 0)
		await get_tree().physics_frame
	Input.action_release(&"sprint")
	Input.action_release(&"forward")
	check(tray.dishes().size() < 2, "dishes are glued to the tray")
	check(DinerHop.count(self, "dropped") >= 1, "the card missed it")


func test_diner_hop_bicycle() -> void:
	await _enter()
	var player := game.player
	var bicycle := _prop("HopBicycle") as DinerHopBicycle
	_stand(bicycle, Vector3(1.0, 0, 0))
	await use(bicycle._ride, "the bicycle")
	check(is_instance_valid(bicycle.roll), "not on the bicycle")
	player.place(Vector3(-8.0, player.global_position.y, 1.9), PI / 2.0, 0.0)
	Input.action_press(&"forward")
	await physics_frames(60)
	Input.action_release(&"forward")
	check(bicycle.roll.speed() > 2.0, "the bicycle does not go")
	await press(DinerHopRoll.KEY)
	await settle()
	var at := bicycle.global_position
	check(at.distance_to(player.global_position) < 1.5, "the bicycle is not where it was left")
	var state: Variant = JSON.parse_string(JSON.stringify(bicycle.capture()))
	bicycle.position = Vector3.ZERO
	bicycle.restore(state)
	check(bicycle.global_position.distance_to(at) < 0.01, "the bicycle forgot its place")


func test_diner_hop_street_things() -> void:
	await _enter()
	var player := game.player
	var locker := _prop("HopLocker") as DinerHopLocker
	_stand(locker, Vector3(0.1, 0, 1.0))
	await use(locker._handle, "June's locker")
	await get_tree().create_timer(0.6).timeout
	await use(locker._cap_handle, "June's cap")
	check(locker.worn, "the cap is not on")
	var state: Variant = JSON.parse_string(JSON.stringify(locker.capture()))
	locker.restore({})
	locker.restore(state)
	check(locker.worn and locker.is_open, "the locker forgot")
	var month := _prop("HopMonth") as DinerHopMonth
	equal(month._name.text, "June", "the carhop of the month")
	DinerHop.add(self, "trays", DinerHopMonth.TRAYS)
	_stand(month, Vector3(0, -1.6, 1.5))
	await look_at_point(player.global_position + Vector3(-3, 1.6, 0))
	await wait_until(func() -> bool: return month._name.text == "You", 5.0, "the board to change")
	var horse := _prop("HopHorse") as DinerHopHorse
	_stand(horse, Vector3(0.9, 0, 0.2))
	await use(horse._mount, "the horse")
	check(player.seat != null, "not on the horse")
	await wait_until(func() -> bool: return horse._force > 0.9, 5.0, "the horse to gallop")
	player.stand()
	await wait_until(func() -> bool: return not horse.is_processing(), 8.0, "the horse to stop")
	var scale := _prop("HopScale") as DinerHopScale
	_stand(scale, Vector3(0, 0, 0.8))
	DinerHop.add(self, "pocket", 5)
	await use(scale.find_children("*", "Interactable", true, false)[0] as Interactable, "the scale")
	equal(DinerHop.count(self, "pocket"), 4, "a penny was paid")
	await wait_until(func() -> bool: return Captions.showing(self).contains("Just right"), 8.0, "a fortune")


func test_diner_hop_snack_bar() -> void:
	await _enter()
	var player := game.player
	var hands := Hands.of(player)
	var cooler := _prop("HopCooler") as DinerHopCooler
	_stand(cooler, Vector3(0, 0, 0.85))
	await use(cooler._lid_handle, "the cooler's lid")
	await get_tree().create_timer(0.5).timeout
	await use(cooler._rows[1], "a bottle")
	equal(String(hands.item.id), "soda:orange", "the bottle")
	await press(Hands.USE)
	equal(int(hands.item.data.left), DinerHopCooler.SIPS, "drank through the cap")
	await use(cooler._opener, "the opener")
	for i: int in DinerHopCooler.SIPS:
		await press(Hands.USE)
	equal(String(hands.item.id), "empty:bottle", "the bottle afterwards")
	await use(cooler._lid_handle, "the lid again")
	hands.discard()
	var candy := _prop("HopCandy") as DinerHopCandy
	_stand(candy, Vector3(0, 0, 0.9))
	await use(candy.find_children("*", "Interactable", true, false)[0] as Interactable, "the candy")
	for i: int in DinerHopCandy.PIECES:
		await press(Hands.USE)
	equal(String(hands.item.id), "empty:box", "the candy afterwards")
	hands.discard()
	# A hot dog goes out of the hatch and is paid for.
	var roller := _prop("HopRoller") as DinerHopRoller
	_stand(roller, Vector3(0, -1.045, 0.75))
	await use(roller.find_children("*", "Interactable", true, false)[0] as Interactable, "the hot dogs")
	check(hands.item is DinerDish, "no hot dog")
	var hatch := _prop("HopHatch") as DinerHopHatch
	_stand(hatch, Vector3(0, -1.046, 0.8))
	await physics_frames(20)
	await use(hatch._place, "the hatch")
	check(hands.item == null, "the hot dog was not served")
	await look_at_point(player.global_position + Vector3(0, 1.4, 3))
	await wait_until(func() -> bool: return hatch.money > 0, 10.0, "somebody to buy it")
	await physics_frames(20)
	await use(hatch._place, "the money")
	equal(DinerHop.count(self, "pocket"), DinerHopHatch.PAID["diner_dish"], "money for the hot dog")


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await settle()


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Node3D


## Stands the player at a place seen from a prop's origin.
func _stand(prop: Node3D, at: Vector3) -> void:
	var there := prop.to_global(at)
	there.y = Building.elevation(LEVEL) + 0.02
	game.player.place(there)


func _at_window(window: DinerHopWindow) -> void:
	var there := window.to_global(Vector3(0, 0, 0.75))
	there.y = Building.elevation(LEVEL) + 0.02
	game.player.place(there)
